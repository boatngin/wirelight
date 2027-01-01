import XCTest
@testable import WGCore

final class TunnelListTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_700_000_000)

    func peer(hs: Date? = nil, rx: UInt64 = 0, tx: UInt64 = 0, key: String = "k") -> PeerStatus {
        PeerStatus(publicKey: key, endpoint: nil, latestHandshake: hs, rxBytes: rx, txBytes: tx, allowedIPs: [])
    }

    func tunnel(_ name: String, iface: String = "utun4", peers: [PeerStatus]) -> TunnelStatus {
        TunnelStatus(name: name, interface: iface, peers: peers)
    }

    func columnIndex(_ line: String, of token: String) -> Int {
        line.distance(from: line.startIndex, to: line.range(of: token)!.lowerBound)
    }

    func testNoTunnels() {
        XCTAssertEqual(TunnelList.lines([], now: now), ["no tunnels up"])
    }

    func testNoHandshake() {
        let lines = TunnelList.lines([tunnel("office", iface: "utun6", peers: [peer()])], now: now)
        XCTAssertEqual(lines.count, 1)
        XCTAssertTrue(lines[0].hasPrefix("office"))
        XCTAssertTrue(lines[0].contains("utun6"))
        XCTAssertTrue(lines[0].contains("no handshake yet"))
        XCTAssertTrue(lines[0].contains("↓"))
        XCTAssertTrue(lines[0].contains("↑"))
    }

    func testHandshakeAge() {
        let hs = now.addingTimeInterval(-12)
        let lines = TunnelList.lines(
            [tunnel("home", peers: [peer(hs: hs, rx: 1_288_490_188, tx: 88_080_384)])],
            now: now)
        XCTAssertEqual(lines.count, 1)
        XCTAssertTrue(lines[0].contains("handshake 12s ago"))
        XCTAssertFalse(lines[0].contains("no handshake yet"))
    }

    func testSeveralPeersAddBytesAndUseLatestHandshake() {
        let older = peer(hs: now.addingTimeInterval(-40), rx: 1_000, tx: 200, key: "a")
        let newer = peer(hs: now.addingTimeInterval(-5), rx: 3_000, tx: 400, key: "b")
        let combined = TunnelList.lines([tunnel("home", peers: [older, newer])], now: now)
        let summed = TunnelList.lines(
            [tunnel("home", peers: [peer(hs: now.addingTimeInterval(-5), rx: 4_000, tx: 600)])],
            now: now)
        XCTAssertEqual(combined, summed)
        XCTAssertTrue(combined[0].contains("handshake 5s ago"))
    }

    func testLongNameKeepsColumnsAligned() {
        let short = tunnel("home", iface: "utun4", peers: [peer(hs: now.addingTimeInterval(-12), rx: 10, tx: 20)])
        let longName = String(repeating: "n", count: 32)
        let long = tunnel(longName, iface: "utun6", peers: [peer(rx: 0, tx: 1_100)])
        let lines = TunnelList.lines([short, long], now: now)
        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(columnIndex(lines[0], of: "utun4"), columnIndex(lines[1], of: "utun6"))
        XCTAssertEqual(columnIndex(lines[0], of: "handshake"), columnIndex(lines[1], of: "no handshake"))
        XCTAssertTrue(lines.contains { $0.contains(longName) })
        XCTAssertTrue(lines.contains { $0.contains("no handshake yet") })
    }
}
