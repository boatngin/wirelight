import SwiftUI
import WGCore

/// The dashboard's first page: what's on, what needs attention, and a switch for every tunnel.
struct OverviewView: View {
    @EnvironmentObject var store: TunnelStore
    @State private var network: (icon: String, text: String)?
    /// Tunnel → number of errors and warnings in its config.
    @State private var configIssues: [String: Int] = [:]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                if !store.helperReachable { HelperBanner() }
                if store.profiles.isEmpty {
                    empty
                } else {
                    attention
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 10)], spacing: 10) {
                        ForEach(store.favoritesFirst) { TunnelCard(profile: $0) }
                    }
                }
                if store.isConnected {
                    TrafficCard(title: "Traffic, all tunnels", live: store.totalTraffic, history: store.totalHistory)
                }
            }
            .padding(20)
            .frame(maxWidth: 860)
            .frame(maxWidth: .infinity)
        }
        .task(id: [store.lastPathSignature ?? "", store.activePlace?.name ?? ""] + store.activeNames) {
            network = await store.networkSummary()
        }
        .task(id: store.profiles.map(\.name)) {
            // Read here, not in `body`: configs come from the Keychain.
            for p in store.profiles {
                configIssues[p.name] = store.configText(p.name).map(ConfigLint.check)?.filter { $0.severity != .tip }.count
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text(headline).font(.title2.weight(.semibold))
                if let network {
                    Label(network.text + (store.activePlace.map { " · Place: \($0.name)" } ?? ""), systemImage: network.icon)
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
            Spacer()
            BulkActions()
        }
    }

    private var headline: String {
        let (up, all) = (store.activeNames.count, store.profiles.count)
        if all == 0 { return "Welcome to Wirelight" }
        return up == 0 ? "Not connected" : "\(up) of \(all) connected"
    }

    /// Live problems with their fix, then configs worth a look.
    @ViewBuilder
    private var attention: some View {
        ForEach([store.lastError, store.placeProblem].compactMap { $0 }, id: \.self) { problem in
            Label(problem, systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 12)).foregroundStyle(.orange)
                .padding(10).frame(maxWidth: .infinity, alignment: .leading).card(tint: .orange)
        }
        HealthStrip(names: store.profiles.map(\.name))
        ForEach(store.profiles.filter { configIssues[$0.name] ?? 0 > 0 }) { p in
            let n = configIssues[p.name] ?? 0
            HStack(spacing: 10) {
                Image(systemName: "checklist").foregroundStyle(.secondary)
                Text("\(p.name): \(n) thing\(n == 1 ? "" : "s") to check in the config").font(.system(size: 12))
                Spacer()
                Button("Open in editor") { store.openBuilder(edit: p.name) }.controlSize(.small)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .card()
        }
    }

    private var empty: some View {
        VStack(spacing: 12) {
            Image(systemName: "dot.radiowaves.left.and.right").font(.system(size: 30)).foregroundStyle(.secondary)
            Text("Add your first tunnel from a .conf file or a QR code, or build one here.").foregroundStyle(.secondary)
            HStack {
                Button("Import config") { store.mainSection = .importConfig }.buttonStyle(.borderedProminent)
                Button("New tunnel") { store.openBuilder() }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .card()
    }
}

/// One tunnel on the Overview: click for details, or flip its switch.
private struct TunnelCard: View {
    @EnvironmentObject var store: TunnelStore
    let profile: TunnelProfile
    @State private var hovering = false

    private var isActive: Bool { store.isActive(profile.name) }
    private var busy: Bool { store.isBusy(profile.name) }
    private var accent: Color { StatusStyle.color(store, profile.name) }

    var body: some View {
        HStack(spacing: 8) {
            Button { store.mainSection = .tunnel(profile.name) } label: {
                HStack(spacing: 10) {
                    PingBadge(color: accent, animating: isActive || busy, fast: busy)
                        .frame(width: 30, height: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Text(profile.name).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                            if profile.favorite { Image(systemName: "star.fill").font(.system(size: 9)).foregroundStyle(.yellow) }
                            if let q = store.qualitySummary(profile.name), q.grade != .unknown {
                                Text(q.grade.rawValue)
                                    .font(.system(size: 9, weight: .bold))
                                    .padding(.horizontal, 5).padding(.vertical, 1)
                                    .background(Capsule().fill(q.grade.color.opacity(0.18)))
                                    .foregroundStyle(q.grade.color)
                                    .help("Link quality")
                            }
                        }
                        Text(StatusStyle.text(store, profile.name))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(accent)
                        Text(rates ?? profile.endpoint ?? "no endpoint")
                            .font(.system(size: 11).monospacedDigit())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Show details")
            TunnelSwitch(name: profile.name).controlSize(.small)
        }
        .padding(12)
        .card(tint: hovering ? .accentColor : nil)
        .onHover { hovering = $0 }
        .contextMenu { TunnelMenu(profile: profile) }
    }

    private var rates: String? {
        guard isActive else { return nil }
        let s = store.samples(profile.name).last
        return "↓ \(Format.rate(s?.rx ?? 0))  ↑ \(Format.rate(s?.tx ?? 0))"
    }
}
