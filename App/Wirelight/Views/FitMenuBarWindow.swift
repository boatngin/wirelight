import AppKit
import SwiftUI

/// `MenuBarExtra(.window)` grows its window when the content gets taller but never
/// shrinks it again. After a tunnel disconnects (stats, chart and address rows
/// disappear) or an error banner goes away, the content sits centered in a window
/// that is too tall, and whatever lies behind it shows through the empty, transparent
/// band above and below. This modifier keeps the window exactly as tall as the
/// content, with its top edge pinned under the menu bar.
struct FitMenuBarWindow: ViewModifier {
    @State private var window: NSWindow?
    @State private var height: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .fixedSize(horizontal: false, vertical: true)
            .background(GeometryReader { proxy in
                Color.clear.preference(key: ContentHeightKey.self, value: proxy.size.height)
            })
            .background(WindowFinder { window = $0 })
            .onPreferenceChange(ContentHeightKey.self) { newHeight in
                height = newHeight
                fit()
            }
            .onChange(of: window) { _ in fit() }
    }

    private func fit() {
        guard let window, height > 0 else { return }
        var frame = window.frame
        let delta = height - window.contentRect(forFrameRect: frame).height
        guard abs(delta) > 0.5 else { return }
        frame.origin.y -= delta  // keep the top edge where it is
        frame.size.height += delta
        window.setFrame(frame, display: true)
    }
}

extension View {
    /// Keeps a `MenuBarExtra(.window)` window as tall as this view.
    func fitsMenuBarWindow() -> some View { modifier(FitMenuBarWindow()) }
}

private struct ContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// Reports the NSWindow hosting the view once it is attached to one.
private struct WindowFinder: NSViewRepresentable {
    let onWindow: (NSWindow) -> Void

    func makeNSView(context: Context) -> FinderView {
        let view = FinderView()
        view.onWindow = onWindow
        return view
    }

    func updateNSView(_ view: FinderView, context: Context) { view.onWindow = onWindow }

    final class FinderView: NSView {
        var onWindow: ((NSWindow) -> Void)?
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            // Not during the view update that attached us.
            DispatchQueue.main.async { [weak self] in self?.onWindow?(window) }
        }
    }
}
