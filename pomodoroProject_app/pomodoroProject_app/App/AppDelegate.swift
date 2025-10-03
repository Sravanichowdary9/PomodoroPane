// AppDelegate.swift
import SwiftUI
import AppKit
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {

    // If you have a status bar item, keep it here (otherwise you can remove it)
    private var statusBar: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Style + size the first SwiftUI window the app creates on launch
        configureFirstWindow()

        // If you use a menu bar controller, initialize it here
        statusBar = StatusBarController()

        // Ask for user notification permission and show banners while foreground
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, err in
            if let err { print("Notification auth error:", err) }
            print("Notifications granted:", granted)
        }
    }

    // Reopen behavior when the Dock icon is clicked
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        NSApp.activate(ignoringOtherApps: true)
        if let win = NSApp.windows.first(where: { $0.canBecomeKey && $0.level != .screenSaver }) {
            win.alphaValue = 1.0
            win.ignoresMouseEvents = false
            win.makeKeyAndOrderFront(nil)
        }
        // Tell any overlay to exit
        NotificationCenter.default.post(name: .exitGhostRequested, object: nil)
        return true
    }

    // Show a banner/list + sound even while the app is frontmost
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completion: @escaping (UNNotificationPresentationOptions) -> Void) {
        if #available(macOS 12.0, *) {
            completion([.banner, .list, .sound])
        } else {
            completion([.alert, .sound])
        }
    }

    // Optional helper to open Notifications settings for this Mac
    func openNotificationsPane() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") {
            NSWorkspace.shared.open(url)
        }
    }
}

// MARK: - Window setup / UITest sizing
private extension AppDelegate {
    func configureFirstWindow() {
        guard let win = NSApp.windows.first else { return }

        // Visual style
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.isOpaque = false
        win.backgroundColor = .clear
        win.hasShadow = false
        win.level = .normal

        // Apply UITEST_WINDOW_SIZE="1280x800" if present (used by UI tests)
        if let size = envWindowSize() {
            if let screen = win.screen ?? NSScreen.main {
                let frame = centeredFrame(size: size, on: screen)
                win.setFrame(frame, display: true)
            } else {
                win.setContentSize(size)
                win.center()
            }
        } else {
            win.center()
        }
    }

    func envWindowSize() -> NSSize? {
        let env = ProcessInfo.processInfo.environment["UITEST_WINDOW_SIZE"] ?? ""
        // Accept formats like "1280x800" or "1280×800"
        let sepSet = CharacterSet(charactersIn: "x×X")
        let parts = env.components(separatedBy: sepSet).compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
        guard parts.count == 2, parts[0] > 0, parts[1] > 0 else { return nil }
        return NSSize(width: parts[0], height: parts[1])
    }

    func centeredFrame(size: NSSize, on screen: NSScreen) -> NSRect {
        let screenFrame = screen.visibleFrame
        let x = screenFrame.origin.x + (screenFrame.width  - size.width)  / 2
        let y = screenFrame.origin.y + (screenFrame.height - size.height) / 2
        return NSRect(x: x.rounded(), y: y.rounded(), width: size.width.rounded(), height: size.height.rounded())
    }
}

// MARK: - App-wide notifications used by your views
extension Notification.Name {
    static let exitGhostRequested  = Notification.Name("ExitGhostRequested")
    static let enterGhostRequested = Notification.Name("EnterGhostRequested")
}
