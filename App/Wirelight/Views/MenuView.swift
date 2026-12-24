import AppKit
import Charts
import SwiftUI
import WGCore

/// The menu bar dropdown: a compact live dashboard.
struct MenuView: View {
    @EnvironmentObject var store: TunnelStore
    @Environment(\.openWindow) private var openWindow
    @State private var copied = false

    /// The tunnel the hero, stats and chart describe.
    private var focus: String? { store.currentProfile?.name }
    private var connected: Bool { focus.map(store.isActive) ?? false }
    private var busy: Bool { focus.map(store.isBusy) ?? false }
    private var stale: Bool { focus.map(store.isStale) ?? false }
    private var samples: [TrafficSample] { focus.map(store.samples) ?? [] }
    private var peer: PeerStatus? { focus.flatMap(store.status)?.peers.first }
    /// Connected tunnels other than the focused one.
    private var othersUp: Int { store.activeNames.filter { $0 != focus }.count }

    var body: some View {
        VStack(spacing: 8) {
            if !store.helperReachable { helperBanner }
            hero
            HealthStrip(names: store.profiles.map(\.name), compact: true)
            if let err = store.lastError {
                Label(err, systemImage: "exclamationmark.circle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if connected {
                statsGrid
                trafficCard
                addressRow
            }
            if let p = store.currentProfile {
                SplitCard(profile: p)
                    .padding(10)
                    .background(card())
            }
            tunnelsCard
            footer
        }
        .padding(10)
        .frame(width: 310)
        .fitsMenuBarWindow()
        .onAppear { store.menuOpen = true }
        .onDisappear { store.menuOpen = false }
    }

    // MARK: Hero

    private var accent: Color {
        if !connected { return .secondary }
        return focus.map { StatusStyle.color(store, $0) } ?? .green
    }

    private var hero: some View {
        HStack(spacing: 10) {
            PingBadge(color: accent, animating: connected || busy, fast: busy)
                .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(focus ?? "Wirelight")
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                    if othersUp > 0 {
                        Text("+\(othersUp) on")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 5).padding(.vertical, 1)
                            .background(Capsule().fill(Color.green.opacity(0.18)))
                            .foregroundStyle(.green)
                            .help("\(othersUp) more tunnel\(othersUp == 1 ? "" : "s") connected")
                    }
                }
                HStack(spacing: 5) {
                    Circle().fill(accent).frame(width: 7, height: 7)
                    Text(statusText).foregroundStyle(connected ? accent : .secondary)
                }
                .font(.system(size: 11, weight: .medium))
                if let ep = store.currentProfile?.endpoint {
                    Text(ep).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer()
            Toggle("", isOn: connectedBinding)
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
                .disabled(busy || !store.helperReachable || store.profiles.isEmpty)
        }
        .padding(10)
        .background(card(tint: connected ? accent : nil))
    }

    private var statusText: String {
        if busy { return connected ? "Disconnecting…" : "Connecting…" }
        if connected { return stale ? "Connected · no recent handshake" : "Connected" }
        return "Disconnected"
    }

    private var connectedBinding: Binding<Bool> {
        Binding(get: { connected }, set: { on in
            guard let name = focus else { return }
            Task { on ? await store.connect(name) : await store.disconnect(name) }
        })
    }

    // MARK: Stats

    private var statsGrid: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                StatTile(icon: "arrow.down", tint: .green, title: "Download",
                         value: rate(samples.last?.rx ?? 0), sub: "Total \(Format.bytes(peer?.rxBytes ?? 0))")
                StatTile(icon: "arrow.up", tint: .blue, title: "Upload",
                         value: rate(samples.last?.tx ?? 0), sub: "Total \(Format.bytes(peer?.txBytes ?? 0))")
                StatTile(icon: "hand.wave", tint: stale ? .orange : .purple, title: "Handshake",
                         value: peer?.latestHandshake.map { Format.relative($0, now: ctx.date) } ?? "never",
                         sub: stale ? "Stale" : "Healthy")
                StatTile(icon: "clock", tint: .teal, title: "Uptime",
                         value: focus.flatMap(store.connectedSince).map { duration(ctx.date.timeIntervalSince($0)) } ?? "-",
                         sub: focus.flatMap(store.status)?.interface ?? "")
            }
        }
    }

    private var trafficCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Traffic").font(.system(size: 12, weight: .semibold))
                Spacer()
                legend(.green, "Down")
                legend(.blue, "Up")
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
            .chartXScale(domain: Date().addingTimeInterval(-60)...Date())
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 44)
            .overlay {
                if samples.count < 2 {
                    Text("Collecting…").font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
        }
        .padding(9)
        .background(card())
    }

    private var addressRow: some View {
        HStack(spacing: 10) {
            if let addr = focus.flatMap(store.profile)?.addresses.first.map(Format.ip) {
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(addr, forType: .string)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "desktopcomputer").foregroundStyle(.secondary)
                        Text(addr).font(.system(size: 11, design: .monospaced))
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 10)).foregroundStyle(copied ? Color.green : .secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Copy IP address")
            }
            Spacer()
            if let p = focus.flatMap(store.profile) {
                Text("Route all").font(.system(size: 12)).foregroundStyle(.secondary)
                Toggle("", isOn: Binding(get: { p.routeAll },
                                         set: { on in Task { await store.setRouteAll(on, for: p.name) } }))
                    .toggleStyle(.switch).controlSize(.mini).labelsHidden()
                    .disabled(busy)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(card())
    }

    // MARK: Tunnels

    private var tunnelsCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Tunnels").font(.system(size: 12, weight: .semibold))
                Spacer()
                BulkActions(compact: true).controlSize(.small)
            }
            .padding(.horizontal, 4).padding(.bottom, 2)
            if store.profiles.isEmpty {
                Button { openMain(.importConfig) } label: {
                    Label("Import your first config", systemImage: "plus.circle")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
                .padding(8)
            }
            ForEach(store.profiles) { p in
                TunnelRow(profile: p, focused: p.name == focus)
            }
        }
        .padding(6)
        .background(card())
    }

    // MARK: Footer

    private var footer: some View {
        HStack(spacing: 4) {
            FooterButton(icon: "rectangle.grid.2x2", title: "Dashboard") { openMain(.all) }
            FooterButton(icon: "plus", title: "Import") { openMain(.importConfig) }
            FooterButton(icon: "gearshape", title: "Settings") { openMain(.settings) }
            FooterButton(icon: "power", title: "Quit") { NSApp.terminate(nil) }
        }
    }

    private var helperBanner: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
            VStack(alignment: .leading, spacing: 2) {
                Text("Helper not running").font(.system(size: 12, weight: .semibold))
                Text("Run ./scripts/install-helper.sh in the project folder, then reopen this menu.")
                    .font(.system(size: 11))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.black)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.yellow))
    }

    // MARK: Helpers

    private func card(tint: Color? = nil) -> some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(tint.map { $0.opacity(0.10) } ?? Color.primary.opacity(0.05))
            .overlay(RoundedRectangle(cornerRadius: 10)
                .strokeBorder((tint ?? Color.primary).opacity(tint == nil ? 0.06 : 0.25), lineWidth: 0.5))
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text).font(.system(size: 10)).foregroundStyle(.secondary)
        }
    }

    private func rate(_ bps: Double) -> String { Format.rate(bps) }

    private func duration(_ t: TimeInterval) -> String {
        let s = max(0, Int(t))
        if s < 60 { return "\(s)s" }
        if s < 3600 { return "\(s / 60)m \(s % 60)s" }
        return "\(s / 3600)h \((s % 3600) / 60)m"
    }

    /// Opens the dashboard window on a given page (Settings lives there too).
    private func openMain(_ section: SidebarItem) {
        store.mainSection = section
        if section == .all, store.mainSelection == nil { store.mainSelection = store.currentProfile?.name }
        open("main")
    }

    private func open(_ id: String) {
        openWindow(id: id)
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - Components

/// Large animated version of the menu bar "ping" mark.
struct PingBadge: View {
    let color: Color
    let animating: Bool
    var fast = false

    var body: some View {
        TimelineView(.animation(paused: !animating)) { ctx in
            let period = fast ? 1.0 : 2.4
            let t = ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
            ZStack {
                Circle().fill(color.opacity(0.12))
                if animating {
                    ForEach(0..<2, id: \.self) { i in
                        let p = (t + Double(i) * 0.5).truncatingRemainder(dividingBy: 1)
                        Circle()
                            .stroke(color.opacity(1 - p), lineWidth: 1.5)
                            .scaleEffect(0.35 + p * 0.6)
                    }
                } else {
                    Circle().strokeBorder(color.opacity(0.4), style: StrokeStyle(lineWidth: 1.2, dash: [3, 3]))
                        .padding(6)
                }
                Circle()
                    .fill(animating ? color : Color.clear)
                    .overlay(Circle().stroke(color, lineWidth: animating ? 0 : 1.5))
                    .frame(width: 14, height: 14)
            }
        }
    }
}

struct StatTile: View {
    let icon: String
    let tint: Color
    let title: String
    let value: String
    let sub: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 15, height: 15)
                    .background(Circle().fill(tint.opacity(0.15)))
                Text(title).font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(sub).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(7)
        .background(
            RoundedRectangle(cornerRadius: 9)
                .fill(Color.primary.opacity(0.05))
                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)))
    }
}

private struct FooterButton: View {
    let icon: String
    let title: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 11))
                Text(title).font(.system(size: 9))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(hovering ? 0.10 : 0.04)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}
