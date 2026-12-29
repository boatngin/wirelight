import XCTest
@testable import WGCore

final class TrafficHistoryTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 900_000)

    func testAveragesByTimeNotBySampleCount() {
        var h = TrafficHistory()
        h.add(rx: 200, tx: 20, seconds: 2, at: t0)                              // 100 B/s for 2 s
        h.add(rx: 0, tx: 0, seconds: 8, at: t0.addingTimeInterval(10))          // idle for 8 s
        let p = h.points(now: t0.addingTimeInterval(10))
        XCTAssertEqual(p.count, 1)
        XCTAssertEqual(p[0].rx, 20)
        XCTAssertEqual(p[0].tx, 2)
    }

    func testGapsAreZeroNotInterpolated() {
        var h = TrafficHistory()
        h.add(rx: 300, tx: 0, seconds: 10, at: t0)
        h.add(rx: 300, tx: 0, seconds: 10, at: t0.addingTimeInterval(90))
        XCTAssertEqual(h.points(now: t0.addingTimeInterval(90)).map(\.rx), [30, 0, 0, 30])
        // After a disconnect the line drops to zero, but not in the first moments of a new step.
        XCTAssertEqual(h.points(now: t0.addingTimeInterval(121)).map(\.rx), [30, 0, 0, 30])
        XCTAssertEqual(h.points(now: t0.addingTimeInterval(151)).map(\.rx), [30, 0, 0, 30, 0, 0])
    }

    func testForgetsAfterAnHour() {
        var h = TrafficHistory()
        h.add(rx: 300, tx: 0, seconds: 10, at: t0)
        XCTAssertTrue(h.points(now: t0.addingTimeInterval(3700)).isEmpty)
        h.add(rx: 600, tx: 0, seconds: 10, at: t0.addingTimeInterval(7200))
        XCTAssertEqual(h.points(now: t0.addingTimeInterval(7200)).map(\.rx), [60])
    }

    func testClockMovedBack() {
        var h = TrafficHistory()
        h.add(rx: 300, tx: 0, seconds: 10, at: t0.addingTimeInterval(600))
        XCTAssertTrue(h.points(now: t0).isEmpty)
        h.add(rx: 100, tx: 0, seconds: 10, at: t0)
        XCTAssertEqual(h.points(now: t0).map(\.rx), [10])
    }
}
