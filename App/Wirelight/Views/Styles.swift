import SwiftUI

/// Shared card look used by the menu dropdown and the dashboard window.
struct CardBackground: ViewModifier {
    var tint: Color?
    var radius: CGFloat = 12

    func body(content: Content) -> some View {
        content.background(
            RoundedRectangle(cornerRadius: radius)
                .fill(tint.map { $0.opacity(0.10) } ?? Color.primary.opacity(0.05))
                .overlay(RoundedRectangle(cornerRadius: radius)
                    .strokeBorder((tint ?? Color.primary).opacity(tint == nil ? 0.07 : 0.30), lineWidth: 0.5)))
    }
}

extension View {
    func card(tint: Color? = nil, radius: CGFloat = 12) -> some View {
        modifier(CardBackground(tint: tint, radius: radius))
    }
}

/// Small rounded action button used in the dashboard.
struct PillButton: View {
    let icon: String
    let title: String
    var tint: Color = .primary
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 11))
                Text(title).font(.system(size: 12))
            }
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.primary.opacity(hovering ? 0.12 : 0.06)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

enum StatusStyle {
    /// Color for a tunnel, folding in silence and stale handshakes.
    @MainActor static func color(_ store: TunnelStore, _ name: String) -> Color {
        guard store.isActive(name) else { return store.failures[name] != nil ? .red : .secondary }
        if store.isSilent(name) { return .red }
        return store.isStale(name) ? .orange : .green
    }

    /// The same states in words.
    @MainActor static func text(_ store: TunnelStore, _ name: String) -> String {
        let isActive = store.isActive(name)
        if !store.helperReachable { return "Helper not running" }
        if store.isBusy(name) { return isActive ? "Disconnecting…" : "Connecting…" }
        if isActive {
            return store.isSilent(name) ? "No answer from server" : store.isStale(name) ? "No recent handshake" : "Connected"
        }
        if store.failures[name] != nil { return "Couldn't connect" }
        return store.lost.contains(name) ? "Connection lost, reconnecting" : "Disconnected"
    }

    static func color(connected: Bool, stale: Bool) -> Color {
        guard connected else { return .secondary }
        return stale ? .orange : .green
    }
}
