import AppKit

private extension CGFloat {
    func clamped(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
        let lo = Swift.min(a, b), hi = Swift.max(a, b)
        return Swift.max(lo, Swift.min(self, hi))
    }
}

public enum WindowSizing {
    // Design target we prefer when it fits
    public static let designSize = NSSize(width: 1100, height: 700)

    // Hard rails
    public static let absoluteMin = NSSize(width: 880,  height: 560)
    public static let absoluteMax = NSSize(width: 1680, height: 1200)

    // Keep away from menu bar / dock edges
    public static let screenMargin: CGFloat = 56

    public struct Spec {
        public let minSize: NSSize
        public let preferredSize: NSSize
        public let maxSize: NSSize
    }

    public static func spec(for screen: NSScreen) -> Spec {
        let vf = screen.visibleFrame.insetBy(dx: screenMargin, dy: screenMargin)
        let w  = vf.width

        // Fractions by display width
        let frac: (w: CGFloat, h: CGFloat)
        let minFrac: (w: CGFloat, h: CGFloat)
        switch w {
        case ..<1280:              frac = (0.80, 0.88); minFrac = (0.64, 0.72)   // tiny laptops
        case 1280..<1440:          frac = (0.72, 0.84); minFrac = (0.60, 0.70)
        case 1440..<1920:          frac = (0.64, 0.78); minFrac = (0.56, 0.66)
        case 1920..<2560:          frac = (0.58, 0.74); minFrac = (0.52, 0.64)   // 1080p–WQHD
        default:                   frac = (0.52, 0.70); minFrac = (0.48, 0.62)   // 4K/5K/UW
        }

        let maxSize = NSSize(
            width:  min(vf.width,  absoluteMax.width),
            height: min(vf.height, absoluteMax.height)
        )

        let preferredRaw = NSSize(width: vf.width * frac.w, height: vf.height * frac.h)
        let preferred = NSSize(
            width:  min(max(designSize.width,  preferredRaw.width),  maxSize.width).clamped(absoluteMin.width,  maxSize.width),
            height: min(max(designSize.height, preferredRaw.height), maxSize.height).clamped(absoluteMin.height, maxSize.height)
        )

        let minSize = NSSize(
            width:  max(absoluteMin.width,  vf.width  * minFrac.w),
            height: max(absoluteMin.height, vf.height * minFrac.h)
        )

        return Spec(minSize: minSize, preferredSize: preferred, maxSize: maxSize)
    }

    private static func centeredFrame(on screen: NSScreen, size: NSSize) -> NSRect {
        let vf = screen.visibleFrame.insetBy(dx: screenMargin, dy: screenMargin)
        let x = vf.origin.x + (vf.width  - size.width)  / 2
        let y = vf.origin.y + (vf.height - size.height) / 2
        return NSRect(x: x, y: y, width: size.width, height: size.height)
    }

    private static func isSavedFrameInvalid(_ frame: NSRect, on screen: NSScreen) -> Bool {
        let vf = screen.visibleFrame.insetBy(dx: screenMargin, dy: screenMargin)
        if frame.width  > vf.width || frame.height > vf.height { return true }
        let inter = frame.intersection(vf)
        guard inter.width > 0, inter.height > 0 else { return true }
        let visibleRatio = (inter.width * inter.height) / (frame.width * frame.height)
        return visibleRatio < 0.6
    }

    /// Apply min/max and pick a centered preferred frame on first launch
    /// (or when a saved frame is invalid for the current screen).
    public static func apply(to window: NSWindow, firstLaunch: Bool) {
        guard let screen = window.screen ?? NSScreen.main ?? NSScreen.screens.first else { return }
        let spec = spec(for: screen)

        window.minSize = spec.minSize
        window.contentMinSize = spec.minSize
        window.maxSize = spec.maxSize

        // UITest override (e.g. "1280x800")
        if let raw = ProcessInfo.processInfo.environment["UITEST_WINDOW_SIZE"] {
            let parts = raw.split(separator: "x").compactMap { Double($0) }
            if parts.count == 2 {
                let size = NSSize(width: parts[0], height: parts[1])
                window.setFrame(centeredFrame(on: screen, size: size), display: true, animate: false)
                return
            }
        }

        if firstLaunch || isSavedFrameInvalid(window.frame, on: screen) {
            let target = NSSize(
                width:  min(max(spec.preferredSize.width,  spec.minSize.width),  spec.maxSize.width),
                height: min(max(spec.preferredSize.height, spec.minSize.height), spec.maxSize.height)
            )
            window.setFrame(centeredFrame(on: screen, size: target), display: true, animate: false)
        } else {
            // Clamp saved frame to current screen constraints
            var f = window.frame
            f.size.width  = max(spec.minSize.width,  min(f.size.width,  spec.maxSize.width))
            f.size.height = max(spec.minSize.height, min(f.size.height, spec.maxSize.height))

            let vf = screen.visibleFrame.insetBy(dx: screenMargin, dy: screenMargin)
            if f.maxX > vf.maxX { f.origin.x -= (f.maxX - vf.maxX) }
            if f.maxY > vf.maxY { f.origin.y -= (f.maxY - vf.maxY) }
            if f.minX < vf.minX { f.origin.x  = vf.minX }
            if f.minY < vf.minY { f.origin.y  = vf.minY }

            window.setFrame(f, display: true, animate: false)
        }
    }
}
