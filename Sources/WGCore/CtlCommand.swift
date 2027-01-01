/// Parsed `wgbarctl` invocation. The CLI keeps file reads, printing and helper I/O.
public enum CtlCommand: Equatable, Sendable {
    /// A helper request that needs no local file (`ping`, `status`, `refresh`, `down`).
    case request(Request)
    /// Bring a tunnel up. The CLI reads `path`; the helper never accepts file paths.
    case up(name: String, path: String)
    case doctor
    case lint(path: String)
    case help
    case version
    /// Missing, unknown or extra arguments. The CLI prints usage and exits 2.
    case usageError

    /// Parse arguments after the program name. Matching is exact, including argument counts.
    public static func parse(_ args: [String]) -> CtlCommand {
        switch (args.first, args.count) {
        case ("help", 1), ("-h", 1), ("--help", 1):
            return .help
        case ("--version", 1), ("-V", 1):
            return .version
        case ("ping", 1):
            return .request(.ping)
        case ("status", 1):
            return .request(.status)
        case ("refresh", 1):
            return .request(.refresh)
        case ("doctor", 1):
            return .doctor
        case ("lint", 2):
            return .lint(path: args[1])
        case ("down", 2):
            return .request(.down(name: args[1]))
        case ("up", 3):
            return .up(name: args[1], path: args[2])
        default:
            return .usageError
        }
    }
}
