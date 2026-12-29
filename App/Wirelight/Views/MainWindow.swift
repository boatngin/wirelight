import AppKit
import SwiftUI
import WGCore

/// Everything the dashboard window can show.
enum SidebarItem: Hashable {
    case overview, tunnel(String), places, chains, shared, doctor, toolbox, log, settings, create, importConfig

    static let network: [SidebarItem] = [.places, .chains, .shared]
    static let tools: [SidebarItem] = [.doctor, .toolbox, .log, .settings]
    static let pages: [SidebarItem] = [.overview, .create, .importConfig] + network + tools

    var title: String {
        switch self {
        case .overview: return "Overview"
        case let .tunnel(name): return name
        case .places: return "Places"
        case .chains: return "Multi-hop"
        case .shared: return "Shared"
        case .doctor: return "Network Doctor"
        case .toolbox: return "Toolbox"
        case .log: return "Log"
        case .settings: return "Settings"
        case .create: return "New tunnel"
        case .importConfig: return "Import"
        }
    }

    var icon: String {
        switch self {
        case .overview: return "square.grid.2x2"
        case .tunnel: return "circle.fill"
        case .places: return "mappin.and.ellipse"
        case .chains: return "point.3.filled.connected.trianglepath.dotted"
        case .shared: return "person.2"
        case .doctor: return "stethoscope"
        case .toolbox: return "wrench.and.screwdriver"
        case .log: return "doc.text"
        case .settings: return "gearshape"
        case .create: return "square.and.pencil"
        case .importConfig: return "square.and.arrow.down"
        }
    }
}

struct MainWindow: View {
    @EnvironmentObject var store: TunnelStore
    @State private var searchText = ""

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 190, ideal: 220, max: 320)
        } detail: {
            detail
        }
        .toolbar {
            ToolbarItem {
                Menu {
                    Button("New tunnel…") { store.openBuilder() }
                    Button("Import config…") { store.mainSection = .importConfig }
                } label: { Label("Add tunnel", systemImage: "plus") }
                    .help("New or import")
            }
        }
        .frame(minWidth: 760, minHeight: 520)
        .onAppear {
            store.windowOpen = true
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
        }
        .onDisappear {
            store.windowOpen = false
            NSApp.setActivationPolicy(.accessory)
        }
    }

    // MARK: Sidebar

    private var query: String { searchText.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var found: [TunnelProfile] {
        query.isEmpty ? store.favoritesFirst
            : store.favoritesFirst.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    private var sidebar: some View {
        // Clicking empty space clears a List's selection; the window always shows a page, so ignore that.
        List(selection: Binding<SidebarItem?>(get: { store.mainSection }, set: { if let item = $0 { store.mainSection = item } })) {
            // The tag goes last: a badge outside it keeps the row from showing as selected.
            Label(SidebarItem.overview.title, systemImage: SidebarItem.overview.icon)
                .badge(store.profiles.reduce(0) { $0 + store.notices(for: $1.name).count })
                .tag(SidebarItem.overview)
            Section("Tunnels") {
                ForEach(found) { p in
                    TunnelSidebarRow(profile: p).tag(SidebarItem.tunnel(p.name))
                }
                if found.isEmpty {
                    Text(query.isEmpty ? "No tunnels yet" : "No tunnels match").foregroundStyle(.secondary)
                }
            }
            Section("Network") { ForEach(SidebarItem.network, id: \.self, content: row) }
            Section("Tools") { ForEach(SidebarItem.tools, id: \.self, content: row) }
        }
        .listStyle(.sidebar)
        .searchable(text: $searchText, placement: .sidebar, prompt: "Search tunnels")
    }

    private func row(_ item: SidebarItem) -> some View {
        Label(item.title, systemImage: item.icon).tag(item)
    }

    // MARK: Detail

    @ViewBuilder
    private var detail: some View {
        switch store.mainSection {
        case .settings:
            ScrollView { SettingsView().frame(maxWidth: .infinity, alignment: .leading) }
        case .log:
            LogView()
        case .shared:
            SharedView()
        case .chains:
            ChainsView()
        case .places:
            PlacesView()
        case .doctor:
            DoctorView()
        case .toolbox:
            ToolboxView()
        case .create:
            TunnelBuilderView(editing: store.builderTarget)
                .id(store.builderSession)
        case .importConfig:
            ImportView()
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 24)
        case let .tunnel(name):
            if let profile = store.profile(name) {
                // A new identity per tunnel, so one tunnel's test result never shows on another.
                TunnelDetailView(profile: profile).id(name)
            } else {
                OverviewView()
            }
        case .overview:
            OverviewView()
        }
    }
}

/// One tunnel in the sidebar: status dot, name, favorite star.
private struct TunnelSidebarRow: View {
    @EnvironmentObject var store: TunnelStore
    let profile: TunnelProfile

    var body: some View {
        Label {
            HStack(spacing: 4) {
                Text(profile.name).lineLimit(1)
                if profile.favorite { Image(systemName: "star.fill").font(.system(size: 8)).foregroundStyle(.yellow) }
            }
        } icon: {
            Image(systemName: store.failures[profile.name] != nil ? "exclamationmark.circle.fill"
                  : store.isActive(profile.name) ? "circle.fill" : "circle")
                .font(.system(size: 9))
                .foregroundStyle(StatusStyle.color(store, profile.name))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(profile.name), \(StatusStyle.text(store, profile.name))")
        .contextMenu { TunnelMenu(profile: profile) }
    }
}

/// Right-click actions for a tunnel, shared by the sidebar and the Overview cards.
struct TunnelMenu: View {
    @EnvironmentObject var store: TunnelStore
    let profile: TunnelProfile

    var body: some View {
        let isActive = store.isActive(profile.name)
        Button(isActive ? "Disconnect" : "Connect") {
            Task { isActive ? await store.disconnect(profile.name) : await store.connect(profile.name) }
        }
        .disabled(store.isBusy(profile.name) || !store.helperReachable)
        Divider()
        Button(profile.favorite ? "Unfavorite" : "Favorite") { store.toggleFavorite(profile.name) }
        Button("Edit…") { store.openBuilder(edit: profile.name) }
        Button("Duplicate") { store.duplicate(profile.name) }
    }
}

/// The on/off switch for one tunnel. The title is hidden but read by VoiceOver.
struct TunnelSwitch: View {
    @EnvironmentObject var store: TunnelStore
    let name: String

    var body: some View {
        Toggle(name, isOn: Binding(
            get: { store.isActive(name) },
            set: { on in Task { on ? await store.connect(name) : await store.disconnect(name) } }))
            .toggleStyle(.switch)
            .labelsHidden()
            .disabled(store.isBusy(name) || !store.helperReachable)
    }
}

/// "Favorites on" and "All off": the two bulk actions, shown only when they would do something.
struct BulkActions: View {
    @EnvironmentObject var store: TunnelStore
    var compact = false

    private var favoritesOff: Bool { store.profiles.contains { $0.favorite && !store.isActive($0.name) } }

    var body: some View {
        HStack(spacing: 6) {
            if favoritesOff {
                PillButton(icon: "star.circle", title: compact ? "Favorites" : "Favorites on", tint: .yellow) {
                    Task { await store.connectFavorites() }
                }
                .help("Connect every favorite tunnel")
            }
            if store.isConnected {
                PillButton(icon: "power", title: "All off", tint: .red) {
                    Task { await store.disconnectAll() }
                }
                .help("Disconnect every tunnel")
            }
        }
        .disabled(store.busy || !store.helperReachable)
    }
}
