// PomodoroOverlayApp.swift
import SwiftUI
import AppKit

@main
struct PomodoroOverlayApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    // DI container
    private let container = CompositionRoot.makeContainer()

    var body: some Scene {
        Window("Pomodoro", id: "main") {
            TimerView(viewModel: container.timerVM)
                .environmentObject(container.store)
                .background(
                    WindowConfigurator { win in
                        configureFixedWindow(win)
                    }
                )
        }
        .commands {
            // Prevent extra windows
            CommandGroup(replacing: .newItem) { }

            // Handy menu commands
            CommandGroup(after: .appInfo) {
                Button("Show Main Window") { showMainWindow() }
                    .keyboardShortcut("0", modifiers: [.command])

                Button("Reveal Data Folder in Finder") {
                    container.store.revealDataFolder()
                }
                .keyboardShortcut("R", modifiers: [.command, .shift])
            }
        }
    }

    // MARK: - Fixed size & centering (one size for all, but safe on smaller screens)
    // PomodoroOverlayApp.swift

    private func configureFixedWindow(_ win: NSWindow) {
        // Look & behavior
        win.identifier = NSUserInterfaceItemIdentifier("main")
        win.title = "Pomodoro"
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.isMovableByWindowBackground = true
        win.isReleasedWhenClosed = false

        // ---- single default size, slightly larger to avoid scrolling ----
        let BASE_DEFAULT = NSSize(width: 1200, height: 760)   // was 1100×700
        let MIN_SIZE     = NSSize(width:  950, height: 620)   // keep UI usable
        let margin: CGFloat = 24                              // keep off screen edges

        // Parse "WxH" (used by tests)
        let parseWH: (String) -> NSSize? = { s in
            let p = s.split(separator: "x").compactMap { Double($0) }
            guard p.count == 2 else { return nil }
            return NSSize(width: p[0], height: p[1])
        }

        // Test-only hard override
        if let spec = ProcessInfo.processInfo.environment["UITEST_WINDOW_SIZE"],
           let sz = parseWH(spec) {
            win.minSize = MIN_SIZE
            win.setContentSize(sz)
            win.center()
            return
        }

        // Real visible frame for the current display
        let vfReal = win.screen?.visibleFrame
            ?? NSScreen.main?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        // Optional: fake screen for layout-sweep UI tests
        let vfSize: NSSize = {
            if let fake = ProcessInfo.processInfo.environment["UITEST_FAKE_SCREEN"],
               let sz = parseWH(fake) { return sz }
            return NSSize(width: vfReal.width, height: vfReal.height)
        }()

        // Clamp the larger default to whatever screen we’re on
        let clampedW = min(BASE_DEFAULT.width,  max(MIN_SIZE.width,  vfSize.width  - margin))
        let clampedH = min(BASE_DEFAULT.height, max(MIN_SIZE.height, vfSize.height - margin))
        let launch   = NSSize(width: clampedW, height: clampedH)

        win.minSize = MIN_SIZE
        win.setContentSize(launch)

        // Center inside the real visible frame
        let centered = NSRect(
            x: vfReal.midX - launch.width / 2,
            y: vfReal.midY - launch.height / 2,
            width:  launch.width,
            height: launch.height
        )
        win.setFrame(centered, display: true, animate: false)

        // Ensure fully on-screen after monitor changes
        var f = win.frame
        if f.width  > vfReal.width  { f.size.width  = vfReal.width  - margin }
        if f.height > vfReal.height { f.size.height = vfReal.height - margin }
        if f.minX < vfReal.minX { f.origin.x = vfReal.minX }
        if f.minY < vfReal.minY { f.origin.y = vfReal.minY }
        if f.maxX > vfReal.maxX { f.origin.x = vfReal.maxX - f.width }
        if f.maxY > vfReal.maxY { f.origin.y = vfReal.maxY - f.height }
        win.setFrame(f, display: true, animate: false)

        // No autosave: we want the same default every launch.
    }



    private func showMainWindow() {
        if let win = NSApp.windows.first(where: { $0.identifier?.rawValue == "main" }) {
            win.alphaValue = 1
            win.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
