// Features/Common/Theme.swift
import SwiftUI

// Global spacing/sizing tokens so the whole app is consistent.
enum UI {
    static let gap: CGFloat = 12
    static let cornerLarge: CGFloat = 16
    static let cornerMedium: CGFloat = 14
    static let cornerSmall: CGFloat = 12

    static let dimOpacity: Double = 0.60
    static let noteLimit: Int = 20
}

// Erased shape-styles so we can safely #available-guard inner shadows.
enum Styles {
    static var cardBG: AnyShapeStyle {
        if #available(macOS 14, *) {
            return AnyShapeStyle(
                Color.white.opacity(0.06)
                    .shadow(.inner(color: .black.opacity(0.12), radius: 2, x: 0, y: 1))
            )
        } else {
            return AnyShapeStyle(Color.white.opacity(0.06))
        }
    }

    static var cardInner: AnyShapeStyle {
        AnyShapeStyle(Color.white.opacity(0.05))
    }
}
