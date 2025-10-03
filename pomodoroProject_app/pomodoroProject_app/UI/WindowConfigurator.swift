import SwiftUI
import AppKit

/// Tiny bridge that hands you the host NSWindow once the SwiftUI view is inside one.
public struct WindowConfigurator: NSViewRepresentable {
    public let configure: (NSWindow) -> Void
    public init(_ configure: @escaping (NSWindow) -> Void) { self.configure = configure }

    public func makeNSView(context: Context) -> NSView {
        let v = NSView()
        // The NSView receives its window on the next runloop tick.
        DispatchQueue.main.async {
            if let win = v.window { configure(win) }
        }
        return v
    }

    public func updateNSView(_ nsView: NSView, context: Context) { /* no-op */ }
}
