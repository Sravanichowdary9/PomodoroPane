// UI/Effects/VisualEffectView.swift
import SwiftUI
import AppKit

struct VisualEffectView: NSViewRepresentable {
    enum Blending { case withinWindow, behindWindow }
    var material: NSVisualEffectView.Material
    var blending: Blending
    var state: NSVisualEffectView.State = .active

    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = material
        v.state = state
        v.blendingMode = (blending == .withinWindow) ? .withinWindow : .behindWindow
        v.isEmphasized = true
        v.wantsLayer = true
        v.layer?.cornerRadius = 0
        v.layer?.masksToBounds = true
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {
        v.material = material
        v.state = state
        v.blendingMode = (blending == .withinWindow) ? .withinWindow : .behindWindow
    }
}
