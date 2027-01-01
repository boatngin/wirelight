import XCTest
@testable import WGCore

final class CtlCommandTests: XCTestCase {
    func testParseEachCommand() {
        let cases: [(args: [String], expected: CtlCommand)] = [
            (["ping"], .request(.ping)),
            (["status"], .request(.status)),
            (["up", "home", "home.conf"], .up(name: "home", path: "home.conf")),
            (["down", "home"], .request(.down(name: "home"))),
            (["refresh"], .request(.refresh)),
            (["doctor"], .doctor),
            (["lint", "home.conf"], .lint(path: "home.conf")),
            (["help"], .help),
            (["--version"], .version),
        ]
        for row in cases {
            XCTAssertEqual(CtlCommand.parse(row.args), row.expected, "\(row.args)")
        }
    }

    func testParseNoArguments() {
        XCTAssertEqual(CtlCommand.parse([]), .usageError)
    }

    func testParseUnknownCommand() {
        XCTAssertEqual(CtlCommand.parse(["stauts"]), .usageError)
        XCTAssertEqual(CtlCommand.parse(["unknown"]), .usageError)
    }

    func testParseTooManyArguments() {
        let cases: [[String]] = [
            ["ping", "extra"],
            ["status", "extra"],
            ["up", "home", "home.conf", "extra"],
            ["down", "home", "extra"],
            ["refresh", "extra"],
            ["doctor", "extra"],
            ["lint", "home.conf", "extra"],
            ["help", "extra"],
            ["--version", "extra"],
            ["-h", "extra"],
            ["--help", "extra"],
            ["-V", "extra"],
        ]
        for args in cases {
            XCTAssertEqual(CtlCommand.parse(args), .usageError, "\(args)")
        }
    }

    func testParseHelpAliases() {
        XCTAssertEqual(CtlCommand.parse(["-h"]), .help)
        XCTAssertEqual(CtlCommand.parse(["--help"]), .help)
        XCTAssertEqual(CtlCommand.parse(["help"]), .help)
    }

    func testParseVersionAliases() {
        XCTAssertEqual(CtlCommand.parse(["-V"]), .version)
        XCTAssertEqual(CtlCommand.parse(["--version"]), .version)
    }

    func testParseMissingRequiredArguments() {
        XCTAssertEqual(CtlCommand.parse(["up"]), .usageError)
        XCTAssertEqual(CtlCommand.parse(["up", "home"]), .usageError)
        XCTAssertEqual(CtlCommand.parse(["down"]), .usageError)
        XCTAssertEqual(CtlCommand.parse(["lint"]), .usageError)
    }
}
