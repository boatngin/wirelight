import Foundation

/// Live `wgbarctl top` frames. Pure so tests can pin counters, time and width.
public enum TunnelTop {
    public static let pollInterval: TimeInterval = 2
    public static let historyLimit = 30

    public static func lines(
        previous: [TunnelStatus]?,
        current: [TunnelStatus],
        interval: TimeInterval,
        width: Int,
        now: Date,
        history: [String: [Double]] = [:]
    ) -> [String] {
        let cols = max(20, width)
        let count = current.count
        let title = count == 1 ? "1 tunnel up" : "\(count) tunnels up"
        var header = "wirelight · \(title)"
        let clock = clockFormatter.string(from: now)
        if header.count + 1 + clock.count <= cols {
            header += String(repeating: " ", count: cols - header.count - clock.count) + clock
        }

        var out = [clip(header, cols), ""]
        if current.isEmpty {
            out.append(clip("no tunnels up", cols))
        } else {
            let rows = current.sorted { $0.name < $1.name }.map {
                Row($0, previous: previous, interval: interval, now: now, history: history[$0.name] ?? [])
            }
            let showSpark = cols >= 64
            let nameW = max(4, rows.map(\.name.count).max() ?? 4)
            let ifaceW = max(5, rows.map(\.interface.count).max() ?? 5)
            let hsW = max(9, rows.map(\.handshake.count).max() ?? 9)
            let downW = max(4, rows.map(\.down.count).max() ?? 4)
            let upW = max(2, rows.map(\.up.count).max() ?? 2)

            var headings = [pad("NAME", nameW), pad("IFACE", ifaceW), pad("HANDSHAKE", hsW), pad("DOWN", downW), pad("UP", upW)]
            if showSpark { headings.append("LAST MINUTE") }
            out.append(clip(headings.joined(separator: "   "), cols))

            for row in rows {
                var colsText = [pad(row.name, nameW), pad(row.interface, ifaceW), pad(row.handshake, hsW), pad(row.down, downW), pad(row.up, upW)]
                if showSpark { colsText.append(row.spark) }
                out.append(clip(colsText.joined(separator: "   "), cols))
            }
        }
        out.append("")
        out.append(clip("q to quit", cols))
        return out
    }

    /// Bytes per second since the previous poll. A drop in either counter is treated as a reconnect.
    public static func rates(previous: TunnelStatus?, current: TunnelStatus, interval: TimeInterval) -> (rx: Double, tx: Double) {
        guard let previous, interval > 0 else { return (0, 0) }
        let prev = totals(previous)
        let cur = totals(current)
        guard cur.rx >= prev.rx, cur.tx >= prev.tx else { return (0, 0) }
        return (Double(cur.rx - prev.rx) / interval, Double(cur.tx - prev.tx) / interval)
    }

    public static func updatedHistory(
        _ history: [String: [Double]],
        previous: [TunnelStatus]?,
        current: [TunnelStatus],
        interval: TimeInterval
    ) -> [String: [Double]] {
        let prevByName = Dictionary((previous ?? []).map { ($0.name, $0) }, uniquingKeysWith: { a, _ in a })
        var next: [String: [Double]] = [:]
        for tunnel in current {
            let rate = rates(previous: prevByName[tunnel.name], current: tunnel, interval: interval)
            var samples = history[tunnel.name] ?? []
            samples.append(rate.rx + rate.tx)
            if samples.count > historyLimit { samples.removeFirst(samples.count - historyLimit) }
            next[tunnel.name] = samples
        }
        return next
    }

    private struct Row {
        let name: String
        let interface: String
        let handshake: String
        let down: String
        let up: String
        let spark: String

        init(_ tunnel: TunnelStatus, previous: [TunnelStatus]?, interval: TimeInterval, now: Date, history: [Double]) {
            name = tunnel.name
            interface = tunnel.interface
            let latest = tunnel.peers.compactMap(\.latestHandshake).max()
            handshake = latest.map { relative($0, now: now) } ?? "none"
            let prev = previous?.first { $0.name == tunnel.name }
            let rate = TunnelTop.rates(previous: prev, current: tunnel, interval: interval)
            down = "\(bytes(rate.rx))/s"
            up = "\(bytes(rate.tx))/s"
            spark = sparkline(history)
        }
    }

    private static func totals(_ tunnel: TunnelStatus) -> (rx: UInt64, tx: UInt64) {
        tunnel.peers.reduce(into: (UInt64(0), UInt64(0))) { sum, peer in
            sum.0 += peer.rxBytes
            sum.1 += peer.txBytes
        }
    }

    private static func pad(_ s: String, _ width: Int) -> String {
        s + String(repeating: " ", count: max(0, width - s.count))
    }

    private static func clip(_ s: String, _ width: Int) -> String {
        s.count <= width ? s : String(s.prefix(width))
    }

    static func relative(_ date: Date, now: Date) -> String {
        let s = max(0, Int(now.timeIntervalSince(date)))
        if s < 60 { return "\(s)s ago" }
        if s < 3600 { return "\(s / 60)m ago" }
        if s < 86400 { return "\(s / 3600)h ago" }
        return "\(s / 86400)d ago"
    }

    static func bytes(_ n: Double) -> String {
        if n < 1 { return "0 B" }
        return byteFormatter.string(fromByteCount: Int64(n.rounded()))
    }

    static func sparkline(_ samples: [Double]) -> String {
        let blocks = Array("▁▂▃▄▅▆▇█")
        let window = samples.suffix(12)
        guard let peak = window.max(), peak > 0 else {
            return String(repeating: "▁", count: max(window.count, 1))
        }
        return String(window.map { sample in
            let idx = min(blocks.count - 1, Int((sample / peak) * Double(blocks.count - 1) + 0.0001))
            return blocks[idx]
        })
    }

    private static let byteFormatter: ByteCountFormatter = {
        let f = ByteCountFormatter()
        f.countStyle = .binary
        f.allowsNonnumericFormatting = false
        return f
    }()

    private static let clockFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "HH:mm:ss"
        return f
    }()
}
