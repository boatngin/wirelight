import XCTest
@testable import WGCore

final class TunnelTopTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_700_000_000)

    func peer(hs: Date? = nil, rx: UInt64 = 0, tx: UInt64 = 0, key: String = "k") -> PeerStatus {
        PeerStatus(publicKey: key, endpoint: nil, latestHandshake: hs, rxBytes: rx, txBytes: tx, allowedIPs: [])
    }

    func tunnel(_ name: String, iface: String = "utun4", peers: [PeerStatus]) -> TunnelStatus {
        TunnelStatus(name: name, interface: iface, peers: peers)
    }

    func testNoTunnels() {
        let lines = TunnelTop.lines(previous: nil, current: [], interval: 2, width: 80, now: now)
        XCTAssertTrue(lines.contains { $0.contains("0 tunnels up") || $0.contains("no tunnels up") })
        XCTAssertFalse(lines.contains { $0.contains("utun") })
        XCTAssertTrue(lines.contains { $0.contains("q to quit") })
    }

    func testTunnelAppearingBetweenPolls() {
        let previous = [tunnel("home", peers: [peer(hs: now.addingTimeInterval(-8), rx: 1_000, tx: 200)])]
        let current = previous + [tunnel("office", iface: "utun6", peers: [peer(rx: 50, tx: 10)])]
        let lines = TunnelTop.lines(previous: previous, current: current, interval: 2, width: 80, now: now)
        XCTAssertTrue(lines.contains { $0.contains("home") && $0.contains("utun4") })
        XCTAssertTrue(lines.contains { $0.contains("office") && $0.contains("utun6") })
        let office = lines.first { $0.contains("office") }!
        XCTAssertTrue(office.contains("0 B/s") || office.contains("↓"))
        XCTAssertTrue(lines.contains { $0.contains("2 tunnels up") })
    }

    func testReconnectResetsRatesInsteadOfGoingNegative() {
        let previous = [tunnel("home", peers: [peer(hs: now.addingTimeInterval(-30), rx: 5_000_000, tx: 800_000)])]
        let current = [tunnel("home", peers: [peer(hs: now.addingTimeInterval(-1), rx: 120, tx: 40)])]
        let rates = TunnelTop.rates(previous: previous[0], current: current[0], interval: 2)
        XCTAssertEqual(rates.rx, 0)
        XCTAssertEqual(rates.tx, 0)
        let lines = TunnelTop.lines(previous: previous, current: current, interval: 2, width: 80, now: now)
        let row = lines.first { $0.contains("home") }!
        XCTAssertTrue(row.contains("0 B/s"))
        XCTAssertFalse(row.contains("-"))
    }

    func testRatesFromIncreasingCounters() {
        let previous = tunnel("home", peers: [peer(rx: 1_000, tx: 200)])
        let current = tunnel("home", peers: [peer(rx: 3_000, tx: 600)])
        let rates = TunnelTop.rates(previous: previous, current: current, interval: 2)
        XCTAssertEqual(rates.rx, 1_000)
        XCTAssertEqual(rates.tx, 200)
    }

    func testSeveralPeersAddBytes() {
        let previous = tunnel("home", peers: [
            peer(rx: 100, tx: 10, key: "a"),
            peer(rx: 200, tx: 20, key: "b"),
        ])
        let current = tunnel("home", peers: [
            peer(rx: 300, tx: 30, key: "a"),
            peer(rx: 500, tx: 50, key: "b"),
        ])
        let rates = TunnelTop.rates(previous: previous, current: current, interval: 2)
        XCTAssertEqual(rates.rx, 250)
        XCTAssertEqual(rates.tx, 25)
    }

    func testNarrowWindowKeepsLinesWithinWidth() {
        let current = [
            tunnel("home", peers: [peer(hs: now.addingTimeInterval(-12), rx: 1_400_000, tx: 220_000)]),
            tunnel("office", iface: "utun6", peers: [peer(hs: now.addingTimeInterval(-48), rx: 35_000, tx: 16_000)]),
        ]
        let width = 40
        let lines = TunnelTop.lines(previous: current, current: current, interval: 2, width: width, now: now)
        XCTAssertFalse(lines.isEmpty)
        for line in lines {
            XCTAssertLessThanOrEqual(line.count, width, line)
        }
        XCTAssertTrue(lines.contains { $0.contains("home") })
        XCTAssertTrue(lines.contains { $0.contains("office") })
    }
}
