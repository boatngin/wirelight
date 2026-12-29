import Charts
import SwiftUI
import WGCore

/// Download and upload over the last minute (live) or the last hour (30-second averages).
struct TrafficCard: View {
    let title: String
    let live: [TrafficSample]
    let history: TrafficHistory
    @State private var hour = false

    var body: some View {
        let now = Date()
        let samples = hour ? history.points(now: now).map { TrafficSample(date: $0.date, rx: $0.rx, tx: $0.tx) } : live
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Text(title).font(.system(size: 12, weight: .semibold))
                Spacer()
                legend(.green, "Down")
                legend(.blue, "Up")
                Picker("Time range", selection: $hour) {
                    Text("1 min").tag(false)
                    Text("1 hour").tag(true)
                }
                .pickerStyle(.segmented).controlSize(.small).labelsHidden().fixedSize()
            }
            Chart {
                ForEach(samples) { s in
                    AreaMark(x: .value("t", s.date), y: .value("down", s.rx), series: .value("s", "down"))
                        .foregroundStyle(Color.green.opacity(0.15))
                        .interpolationMethod(.monotone)
                    LineMark(x: .value("t", s.date), y: .value("down", s.rx), series: .value("s", "down"))
                        .foregroundStyle(Color.green)
                        .interpolationMethod(.monotone)
                    LineMark(x: .value("t", s.date), y: .value("up", s.tx), series: .value("s", "up"))
                        .foregroundStyle(Color.blue)
                        .interpolationMethod(.monotone)
                }
            }
            .chartXScale(domain: now.addingTimeInterval(hour ? -TrafficHistory.span : -60)...now)
            .chartXAxis {
                if hour {
                    AxisMarks(values: .stride(by: .minute, count: 15)) { v in
                        AxisGridLine().foregroundStyle(Color.secondary.opacity(0.12))
                        // No room for a label right at the trailing edge.
                        if let d = v.as(Date.self), now.timeIntervalSince(d) > 240 {
                            AxisValueLabel(format: .dateTime.hour().minute()).font(.system(size: 9))
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { v in
                    AxisGridLine().foregroundStyle(Color.secondary.opacity(0.12))
                    AxisValueLabel { if let d = v.as(Double.self) { Text(Format.rate(d)).font(.system(size: 9, design: .monospaced)) } }
                }
            }
            .chartPlotStyle { $0.clipped() }
            .frame(height: 120)
            .overlay {
                if samples.count < 2 { Text("Collecting…").font(.system(size: 11)).foregroundStyle(.secondary) }
            }
        }
        .padding(12)
        .card()
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text).font(.system(size: 10)).foregroundStyle(.secondary)
        }
    }
}
