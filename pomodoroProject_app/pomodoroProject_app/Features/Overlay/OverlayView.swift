// Features/Overlay/OverlayView.swift
import SwiftUI

struct OverlayView: View {
    @ObservedObject var viewModel: TimerViewModel

    private let TIMER_SCALE: CGFloat = 0.09
    private let TIMER_MIN:   CGFloat = 42
    private let TIMER_MAX:   CGFloat = 88
    private let NOTE_RATIO:  CGFloat = 0.24
    private let GAP_RATIO:   CGFloat = 0.01

    var body: some View {
        GeometryReader { geo in
            let base      = min(geo.size.width, geo.size.height)
            let timerSize = max(TIMER_MIN, min(TIMER_MAX, base * TIMER_SCALE))
            let noteSize  = timerSize * NOTE_RATIO
            let gap       = timerSize * GAP_RATIO
            let glowColor = Color.black.opacity(0.35)

            VStack(spacing: gap) {
                // TIMER — brightness is applied to the digits only
                Text(viewModel.mmss)
                    .font(.system(size: timerSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.white.opacity(viewModel.overlayBrightness))
                    .shadow(color: glowColor, radius: 8, x: 0, y: 3)
                    .lineLimit(1)

                if !viewModel.overlayNote.isEmpty {
                    Text(String(viewModel.overlayNote.prefix(20)))
                        .font(.system(size: noteSize, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(viewModel.overlayBrightness))
                        .shadow(color: glowColor, radius: 8, x: 0, y: 3)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.clear) // ✅ no veil
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .colorScheme(.dark)
        }
    }
}
