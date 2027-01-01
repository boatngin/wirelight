import Foundation

/// Human-readable `wgbarctl list` lines. Pure so tests can pin the clock.
public enum TunnelList {
    public static func lines(_ tunnels: [TunnelStatus], now: Date) -> [String] {
        guard !tunnels.isEmpty else { return ["no tunnels up"] }

        let rows = tunnels.sorted { $0.name < $1.name }.map { Row($0, now: now) }
        let nameW = rows.map(\.name.count).max() ?? 0
        let ifaceW = rows.map(\.interface.count).max() ?? 0
        let hsW = rows.map(\.handshake.count).max() ?? 0
        let rxW = rows.map(\.rx.count).max() ?? 0

        return rows.map { row in
            [
                pad(row.name, nameW),
                pad(row.interface, ifaceW),
                pad(row.handshake, hsW),
                pad(row.rx, rxW),
                row.tx,
            ].joined(separator: "   ")
        }
    }

    private struct Row {
        let name: String
        let interface: String
        let handshake: String
        let rx: String
        let tx: String

        init(_ tunnel: TunnelStatus, now: Date) {
            name = tunnel.name
            interface = tunnel.interface
            let latest = tunnel.peers.compactMap(\.latestHandshake).max()
            handshake = latest.map { "handshake \(relative($0, now: now))" } ?? "no handshake yet"
            let rxBytes = tunnel.peers.reduce(UInt64(0)) { $0 + $1.rxBytes }
            let txBytes = tunnel.peers.reduce(UInt64(0)) { $0 + $1.txBytes }
            rx = "↓ \(bytes(rxBytes))"
            tx = "↑ \(bytes(txBytes))"
        }
    }

    private static func pad(_ s: String, _ width: Int) -> String {
        s + String(repeating: " ", count: max(0, width - s.count))
    }

    static func relative(_ date: Date, now: Date) -> String {
        let s = max(0, Int(now.timeIntervalSince(date)))
        if s < 60 { return "\(s)s ago" }
        if s < 3600 { return "\(s / 60)m ago" }
        if s < 86400 { return "\(s / 3600)h ago" }
        return "\(s / 86400)d ago"
    }

    static func bytes(_ n: UInt64) -> String {
        if n == 0 { return "0 B" }
        return byteFormatter.string(fromByteCount: Int64(clamping: n))
    }

    private static let byteFormatter: ByteCountFormatter = {
        let f = ByteCountFormatter()
        f.countStyle = .binary
        f.allowsNonnumericFormatting = false
        return f
    }()
}
