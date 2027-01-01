import Foundation
import WGCore
#if canImport(Darwin)
import Darwin
#endif

func fail(_ msg: String) -> Never {
    FileHandle.standardError.write(Data("wgbarctl: \(msg)\n".utf8))
    exit(1)
}

/// Bumped by release-please together with the app version.
let version = "0.7.0" // x-release-please-version

let usage = """
usage: wgbarctl ping
       wgbarctl status
       wgbarctl top
       wgbarctl up <name> <file.conf>
       wgbarctl down <name>
       wgbarctl refresh
       wgbarctl doctor
       wgbarctl lint <file.conf>
       wgbarctl help
       wgbarctl --version
"""

/// Client-side checks that need no helper, then the helper's own report.
func doctor() -> Never {
    var failed = false
    func report(_ ok: Bool, _ msg: String, warnOnly: Bool = false) {
        print("\(ok ? "ok  " : (warnOnly ? "warn" : "FAIL"))  \(msg)")
        if !ok && !warnOnly { failed = true }
    }
    let fm = FileManager.default
    report(fm.fileExists(atPath: "/Library/LaunchDaemons/io.github.boatngin.wirelight.helper.plist"),
           "LaunchDaemon plist installed")
    report(fm.isExecutableFile(atPath: "/Library/PrivilegedHelperTools/wgbar-helper"), "helper binary installed")

    if let attrs = try? fm.attributesOfItem(atPath: wgbarSocketPath) {
        let perms = (attrs[.posixPermissions] as? NSNumber)?.intValue ?? 0
        let owner = (attrs[.ownerAccountName] as? String) ?? "?"
        let group = (attrs[.groupOwnerAccountName] as? String) ?? "?"
        report(perms == 0o660 && owner == "root" && group == "staff",
               "socket \(wgbarSocketPath) \(owner):\(group) \(String(perms, radix: 8))")
    } else {
        report(false, "socket \(wgbarSocketPath) missing (helper not running?)")
    }

    let isAdmin = (getgrnam("admin")?.pointee.gr_gid).map { gid -> Bool in
        var groups = [gid_t](repeating: 0, count: 64)
        let n = getgroups(Int32(groups.count), &groups)
        return n > 0 && groups.prefix(Int(n)).contains(gid)
    } ?? false
    report(isAdmin, "current user is in group admin")

    do {
        let r = try UnixSocket.request(.doctor, timeout: 10)
        report(r.ok, "helper responds")
        for line in r.messages ?? [] {
            print(line)
            if line.hasPrefix("FAIL") { failed = true }
        }
    } catch {
        report(false, "helper responds: \(error)")
    }
    exit(failed ? 1 : 0)
}

struct HelperStatusError: Error, CustomStringConvertible {
    var description: String
}

func fetchTunnelStatus() throws -> [TunnelStatus] {
    let r = try UnixSocket.request(.status, timeout: 10)
    guard r.ok else { throw HelperStatusError(description: r.error ?? "unknown error") }
    return r.status ?? []
}

func terminalWidth() -> Int {
    var ws = winsize()
    if ioctl(STDOUT_FILENO, TIOCGWINSZ, &ws) == 0, ws.ws_col > 0 { return Int(ws.ws_col) }
    return 80
}

var topStopFlag: Int32 = 0

func topHandleSignal(_: Int32) { topStopFlag = 1 }

func leaveTopScreen(original: termios?, raw: Bool) {
    FileHandle.standardOutput.write(Data("\u{1B}[?25h\u{1B}[?1049l".utf8))
    if raw, var original { tcsetattr(STDIN_FILENO, TCSANOW, &original) }
}

/// Live tunnel monitor. Restores the terminal on `q`, Ctrl-C and errors.
func top() -> Never {
    if isatty(STDOUT_FILENO) == 0 {
        do {
            let previous = try fetchTunnelStatus()
            Thread.sleep(forTimeInterval: TunnelTop.pollInterval)
            let current = try fetchTunnelStatus()
            let history = TunnelTop.updatedHistory([:], previous: previous, current: current,
                                                   interval: TunnelTop.pollInterval)
            for line in TunnelTop.lines(previous: previous, current: current, interval: TunnelTop.pollInterval,
                                        width: 80, now: Date(), history: history) {
                print(line)
            }
            exit(0)
        } catch let error as HelperStatusError {
            fail(error.description)
        } catch {
            fail("cannot reach helper at \(wgbarSocketPath): \(error)")
        }
    }

    var original = termios()
    let raw = tcgetattr(STDIN_FILENO, &original) == 0
    if raw {
        var mode = original
        cfmakeraw(&mode)
        tcsetattr(STDIN_FILENO, TCSANOW, &mode)
    }
    signal(SIGINT, topHandleSignal)
    signal(SIGTERM, topHandleSignal)
    FileHandle.standardOutput.write(Data("\u{1B}[?1049h\u{1B}[?25l".utf8))

    var previous: [TunnelStatus]?
    var history: [String: [Double]] = [:]
    var lastPoll = Date.distantPast

    while topStopFlag == 0 {
        let now = Date()
        if previous == nil || now.timeIntervalSince(lastPoll) >= TunnelTop.pollInterval {
            do {
                let current = try fetchTunnelStatus()
                let interval = previous == nil ? TunnelTop.pollInterval : max(now.timeIntervalSince(lastPoll), 0.001)
                history = TunnelTop.updatedHistory(history, previous: previous, current: current, interval: interval)
                let frame = TunnelTop.lines(previous: previous, current: current, interval: interval,
                                            width: terminalWidth(), now: Date(), history: history)
                let screen = "\u{1B}[H\u{1B}[2J" + frame.joined(separator: "\n") + "\n"
                FileHandle.standardOutput.write(Data(screen.utf8))
                previous = current
                lastPoll = Date()
            } catch let error as HelperStatusError {
                leaveTopScreen(original: original, raw: raw)
                fail(error.description)
            } catch {
                leaveTopScreen(original: original, raw: raw)
                fail("cannot reach helper at \(wgbarSocketPath): \(error)")
            }
        }

        var pfd = pollfd(fd: STDIN_FILENO, events: Int16(POLLIN), revents: 0)
        if poll(&pfd, 1, 200) > 0, (pfd.revents & Int16(POLLIN)) != 0 {
            var buf: UInt8 = 0
            if read(STDIN_FILENO, &buf, 1) > 0, buf == UInt8(ascii: "q") || buf == UInt8(ascii: "Q") || buf == 3 {
                break
            }
        }
    }

    leaveTopScreen(original: original, raw: raw)
    exit(0)
}

let args = Array(CommandLine.arguments.dropFirst())
let request: Request
switch (args.first, args.count) {
 case ("help", 1), ("-h", 1), ("--help", 1):
    print(usage)
    exit(0)
    case ("--version", 1), ("-V", 1):
        print("wgbarctl \(version)")
    exit(0)

case ("ping", 1): request = .ping
case ("status", 1): request = .status
case ("top", 1): top()
case ("refresh", 1): request = .refresh
case ("doctor", 1): doctor()
case ("lint", 2):
    let path = (args[1] as NSString).expandingTildeInPath
    guard let text = try? String(contentsOfFile: path, encoding: .utf8) else { fail("cannot read \(path)") }
    let issues = ConfigLint.check(text)
    for issue in issues { print(issue.cliDescription) }
    exit(issues.contains { $0.severity == .error } ? 1 : 0)
case ("down", 2): request = .down(name: args[1])
case ("up", 3):
    // The file is read here, by the user; the helper never accepts paths.
    let path = (args[2] as NSString).expandingTildeInPath
    guard let text = try? String(contentsOfFile: path, encoding: .utf8) else { fail("cannot read \(path)") }
    request = .up(name: args[1], config: text)
default:
    print(usage)
    exit(2)
}

let response: Response
do {
    response = try UnixSocket.request(request, timeout: 30)
} catch {
    fail("cannot reach helper at \(wgbarSocketPath): \(error)")
}

guard response.ok else { fail(response.error ?? "unknown error") }
if let status = response.status, request != .ping {
    let enc = JSONEncoder()
    enc.outputFormatting = [.prettyPrinted, .sortedKeys]
    enc.dateEncodingStrategy = .iso8601
    print(String(decoding: (try? enc.encode(status)) ?? Data(), as: UTF8.self))
} else {
    print("ok")
}
