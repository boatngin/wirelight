import Foundation

/// Average traffic per 30 seconds over the last hour, built from successive byte counts.
public struct TrafficHistory: Sendable {
    public struct Point: Equatable, Sendable {
        public let date: Date
        /// Bytes per second.
        public let rx: Double
        public let tx: Double
    }

    private struct Bucket: Sendable { var rx: UInt64 = 0, tx: UInt64 = 0, seconds: Double = 0 }

    public static let span: TimeInterval = 3600
    private static let step: TimeInterval = 30
    /// Keyed by step number since the reference date, so every history shares the same steps.
    private var buckets: [Int: Bucket] = [:]

    public init() {}

    /// Bytes moved during the `seconds` that ended at `date`.
    public mutating func add(rx: UInt64, tx: UInt64, seconds: Double, at date: Date) {
        let kept = Self.steps(until: date)
        buckets = buckets.filter { kept.contains($0.key) }
        var b = buckets[kept.upperBound] ?? Bucket()
        b.rx += rx; b.tx += tx; b.seconds += seconds
        buckets[kept.upperBound] = b
    }

    /// One point per step from the first traffic seen; steps with no data are zero.
    public func points(now: Date) -> [Point] {
        let kept = Self.steps(until: now)
        let keys = buckets.keys.filter(kept.contains)
        guard let first = keys.min(), let last = keys.max() else { return [] }
        // A step that just began has no data yet; that isn't a drop to zero.
        let end = last < kept.upperBound - 1 ? kept.upperBound : last
        return (first...end).map { i in
            let b = buckets[i] ?? Bucket()
            let s = max(b.seconds, 1)
            return Point(date: Date(timeIntervalSinceReferenceDate: Double(i) * Self.step),
                         rx: Double(b.rx) / s, tx: Double(b.tx) / s)
        }
    }

    private static func steps(until date: Date) -> ClosedRange<Int> {
        let now = Int(date.timeIntervalSinceReferenceDate / step)
        return (now - Int(span / step))...now
    }
}
