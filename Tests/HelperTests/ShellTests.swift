import Foundation
import XCTest
@testable import wgbar_helper

final class ShellTests: XCTestCase {
    private func openFDCount() -> Int {
        (try? FileManager.default.contentsOfDirectory(atPath: "/dev/fd").count) ?? -1
    }

    /// The helper serves requests on its main thread, where nothing drains an
    /// autorelease pool. Shell.run must not leave pipe fds behind there, or the
    /// helper eventually runs out and rejects every caller ("cannot
    /// identify the calling process").
    func testRunDoesNotLeakFileDescriptors() throws {
        _ = try Shell.run(.route, ["-n", "get", "default"], check: false) // warm up
        let before = openFDCount()
        for _ in 0..<50 {
            _ = try Shell.run(.route, ["-n", "get", "default"], check: false)
        }
        XCTAssertLessThanOrEqual(openFDCount() - before, 2, "Shell.run leaks file descriptors")
    }
}
