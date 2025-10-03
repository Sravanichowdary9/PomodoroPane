// Features/Timer/TimerView.swift
import SwiftUI
import AppKit

struct TimerView: View {
    @ObservedObject var viewModel: TimerViewModel
    @EnvironmentObject var store: FocusStore

    // Tabs: only Timer & Insights
    enum Tab: Hashable { case timer, insights }
    @State private var activeTab: Tab = .timer

    // Small UI state
    @State private var note: String = ""
    @FocusState private var noteFocused: Bool

    // Ghost overlay state
    @State private var isGhost = false
    
    // At the top of TimerView
    @State private var startButtonX: CGFloat = 0

    // Helper to capture the Start button leading X within the header
    private struct StartLeadingKey: PreferenceKey {
        static var defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
            value = nextValue()
        }
    }
    
    // Place this inside: private extension TimerView { ... }
    private var brightnessCluster: some View {
        HStack(spacing: 10) {
            Image(systemName: "sun.max.fill")
                .foregroundStyle(.white.opacity(0.9))

            Slider(value: $viewModel.overlayBrightness, in: 0.20...1.0, step: 0.05)
                .frame(minWidth: 140, idealWidth: 220, maxWidth: 320)
                .accessibilityIdentifier("brightness_slider")
                .help("Adjust ghost brightness (digits only)")

            Text("\(Int(viewModel.overlayBrightness * 100))%")
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.95))
                .frame(width: 48, alignment: .trailing)
                .accessibilityIdentifier("brightness_percent")
        }
        .layoutPriority(0) // lets the slider give up space first
    }



    private let noteLimit = 20
    private let dimOpacity: Double = 0.60

    var body: some View {
        ZStack {
            // Restore dimmed app background
            Color.black.opacity(dimOpacity).ignoresSafeArea()

            VStack(spacing: 14) {
                segmentedTabs

                if activeTab == .insights {
                    InsightsView()
                        .environmentObject(store)
                        .padding(12)
                        .background(cardBG)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else {
                    contentCompact
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .colorScheme(.dark)
        }

        // keep your existing ghost enter/exit hooks:
        .onChange(of: viewModel.isRunning) { running in
            if !running, isGhost { exitGhost() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .exitGhostRequested)) { _ in
            if isGhost { exitGhost() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
            if viewModel.isRunning && !isGhost { enterGhost() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            if isGhost { exitGhost() }
        }
    }

}

// MARK: - Tabs (segmented)
private extension TimerView {
    var segmentedTabs: some View {
        Picker("", selection: $activeTab) {
            Text("Timer")
                .tag(Tab.timer)
                .accessibilityIdentifier("tab_timer")
            Text("Insights")
                .tag(Tab.insights)
                .accessibilityIdentifier("tab_insights")
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .padding(.horizontal, 2)
        .padding(.vertical, 6)
        .background(cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

// MARK: - Compact/wide content (no scroll)
private extension TimerView {
    var contentCompact: some View {
        ViewThatFits(in: .horizontal) {
            // Wide layout
            HStack(spacing: 16) {
                CountdownCard(
                    mmss: viewModel.mmss,
                    isRunning: viewModel.isRunning,
                    color: viewModel.mode == .work ? .green : .blue,
                    maxFont: 160
                )
                .frame(minWidth: 300, idealWidth: 420, maxWidth: 560, maxHeight: .infinity)
                .layoutPriority(1)

                VStack(spacing: 12) {
                    headerControls           // buttons + brightness slider (trailing)
                    presetsRow               // work/break presets
                    messageField             // overlays note into ghost
                    todayTinyStats           // tiny TODAY stats
                    Spacer(minLength: 0)
                }
                .frame(minWidth: 280, maxWidth: .infinity, maxHeight: .infinity)
            }

            // Narrow fallback
            VStack(spacing: 16) {
                CountdownCard(
                    mmss: viewModel.mmss,
                    isRunning: viewModel.isRunning,
                    color: viewModel.mode == .work ? .green : .blue,
                    maxFont: 120
                )
                VStack(spacing: 12) {
                    headerControls
                    presetsRow
                    messageField
                    todayTinyStats
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(12)
        .background(cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Controls row (buttons first, brightness last with fallback)
private extension TimerView {
    var headerControls: some View {
        VStack(spacing: 8) {
            // Row 1: chip left, buttons right
            HStack(spacing: 12) {
                workBreakChip
                Spacer(minLength: 8)
                controlButtons   // <-- Start button inside reports its leading X
            }
            
            // Row 2: brightness starts aligned under the Start button
            HStack(spacing: 12) {
                // Create an empty spacer whose width equals the Start button's leading X
                // within this controls area.
                Spacer()
                    .frame(width: startButtonX)
                brightnessCluster
            }
        }
        .padding(12)
        .background(cardInner)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .coordinateSpace(name: "controlsArea")
        .onPreferenceChange(StartLeadingKey.self) { x in
            startButtonX = x
        }
    }
    
    private var workBreakChip: some View {
        Button {
            viewModel.toggleMode()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: viewModel.mode == .work ? "briefcase.fill" : "cup.and.saucer.fill")
                Text(viewModel.mode == .work ? "Work" : "Break")
            }
            .font(.callout.weight(.semibold))
            .lineLimit(1)
            .frame(minWidth: 92, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                Capsule().fill((viewModel.mode == .work ? Color.green : Color.blue).opacity(0.18))
            )
        }
        .buttonStyle(.plain)
        .layoutPriority(1)
    }
    
    // Buttons sit inside a single capsule "pod". No visible gaps.
    // Width grows (same height), using minWidth only.
    // Wider buttons (same height), same HStack spacing.
    // We widen by giving the labels horizontal padding and a larger minWidth.
    // Slightly wider buttons (same height) + rounded corners.
    // Keeps your HStack spacing exactly as-is.
    // Slightly taller, square-corner buttons with normal-weight text.
    // Square-corner buttons, tiny vertical bump, normal-weight text.
    // Keeps your existing spacing + Start-X measurement.
    // Tall (kept), narrower width, square corners, normal-weight text
    private var controlButtons: some View {
        HStack(spacing: 12) {
            
            // START / PAUSE
            Button {
                if viewModel.isRunning {
                    viewModel.pause()
                    if isGhost { exitGhost() }
                } else {
                    viewModel.start()
                }
            } label: {
                Text(viewModel.isRunning ? "Pause" : "Start")
                    .font(.callout)                // normal (not bold)
                    .padding(.vertical, 3)         // keep the taller feel
                    .padding(.horizontal, 4)       // narrower than before
                    .frame(minWidth: 104)          // trimmed width
                    .lineLimit(1)
            }
            .buttonStyle(.borderedProminent)
            .tint(viewModel.isRunning ? .orange : .green)
            .clipShape(Rectangle())                // no rounded corners
            .background(
                // keep reporting Start's leading X for brightness alignment
                GeometryReader { geo in
                    Color.clear.preference(
                        key: StartLeadingKey.self,
                        value: geo.frame(in: .named("controlsArea")).minX
                    )
                }
            )
            .accessibilityIdentifier("startButton")
            
            // RESET
            Button {
                viewModel.reset()
                if isGhost { exitGhost() }
            } label: {
                Text("Reset")
                    .font(.callout)
                    .padding(.vertical, 3)
                    .padding(.horizontal, 4)
                    .frame(minWidth: 96)           // trimmed width
                    .lineLimit(1)
            }
            .buttonStyle(.bordered)
            .clipShape(Rectangle())
            
            // GHOST
            Button {
                isGhost ? exitGhost() : enterGhost()
            } label: {
                Text(isGhost ? "Exit Ghost" : "Ghost")
                    .font(.callout)
                    .padding(.vertical, 3)
                    .padding(.horizontal, 4)
                    .frame(minWidth: 96)           // trimmed width
                    .lineLimit(1)
            }
            .buttonStyle(.bordered)
            .clipShape(Rectangle())
        }
        .layoutPriority(1)
    }
}


// MARK: - Presets
private extension TimerView {
    var presetsRow: some View {
        HStack(spacing: 12) {
            if viewModel.mode == .work {
                presetChip(
                    title: "25m", subtitle: "Classic",
                    active: viewModel.workMinutes == 25,
                    color: .green
                ) { viewModel.setWorkLength(25) }

                presetChip(
                    title: "50m", subtitle: "Deep Focus",
                    active: viewModel.workMinutes == 50,
                    color: .green
                ) { viewModel.setWorkLength(50) }
            } else {
                presetChip(
                    title: "5m", subtitle: "Short Break",
                    active: viewModel.breakMinutes == 5,
                    color: .blue
                ) { viewModel.setBreakLength(5) }

                presetChip(
                    title: "10m", subtitle: "Long Break",
                    active: viewModel.breakMinutes == 10,
                    color: .blue
                ) { viewModel.setBreakLength(10) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    func presetChip(
        title: String,
        subtitle: String,
        active: Bool,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline.weight(.bold))
                Text(subtitle).font(.caption).foregroundStyle(.white.opacity(0.7))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(cardInner)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(active ? color.opacity(0.9) : .white.opacity(0.12),
                            lineWidth: active ? 2 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Message & tiny stats
private extension TimerView {
    var messageField: some View {
        HStack(spacing: 8) {
            Image(systemName: "text.bubble").foregroundStyle(.white.opacity(0.6))
            TextField("Message for yourself…",
                      text: Binding(
                        get: { String(note.prefix(noteLimit)) },
                        set: { new in
                            let trimmed = String(new.prefix(noteLimit))
                            note = trimmed
                            viewModel.overlayNote = trimmed   // sync to overlay
                        })
            )
            .textFieldStyle(.plain)
            .foregroundColor(.white)
            .focused($noteFocused)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(cardInner)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var todayTinyStats: some View {
        let workSessions  = store.sessionsToday(mode: .work,      outcome: .completed).count
        let breakSessions = store.sessionsToday(mode: .breakTime, outcome: .completed).count
        let totalWorkMins = store.minutesToday(filter: .work, outcome: .completed)

        return HStack {
            tinyStat("Work Sessions", "\(workSessions)")
            Divider().background(.white.opacity(0.12))
            tinyStat("Break Sessions", "\(breakSessions)")
            Divider().background(.white.opacity(0.12))
            tinyStat("Total Hours", hhmm(totalWorkMins))
        }
        .padding(10)
        .background(cardInner)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    func tinyStat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.65))
            Text(value).font(.headline.weight(.semibold)).foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    func hhmm(_ m: Int) -> String {
        let h = m / 60, mm = m % 60
        return h > 0 ? String(format: "%dh %02dm", h, mm) : String(format: "%02dm", mm)
    }
}

// MARK: - Subviews
private struct CountdownCard: View {
    let mmss: String
    let isRunning: Bool
    let color: Color
    let maxFont: CGFloat

    var body: some View {
        ZStack {

            RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.16), lineWidth: 1))

            VStack(spacing: 8) {
                Text(mmss)
                    .font(.system(size: maxFont, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.3)
                    .lineLimit(1)
                    .accessibilityIdentifier("countdown")
                    .accessibilityLabel("Countdown")
                    .accessibilityValue(mmss)

                Text(isRunning ? "In progress" : "Ready")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.75))
            }
            .padding(20)
        }
        .frame(minWidth: 300, maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topLeading) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 10, height: 10)
                Text(isRunning ? "Running" : "Idle")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            }
            .padding(12)
        }
    }
}

// MARK: - Styling helpers
private var cardBG: some ShapeStyle {
    if #available(macOS 14, *) {
        return .white.opacity(0.06)
            .shadow(.inner(color: .black.opacity(0.12), radius: 2, x: 0, y: 1))
    } else {
        return .white.opacity(0.06)
    }
}
private var cardInner: some ShapeStyle { .white.opacity(0.05) }

// MARK: - Ghost helpers
private extension TimerView {
    func enterGhost() {
        guard !isGhost else { return }
        isGhost = true
        GhostOverlayWindow.show(viewModel: viewModel, interactive: false)
    }

    func exitGhost() {
        guard isGhost else { return }
        isGhost = false
        GhostOverlayWindow.hide()
    }
}
