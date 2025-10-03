// ViewModels/TimerViewModel.swift
import Foundation
import Combine
import SwiftUI
import AppKit
import UserNotifications

final class TimerViewModel: ObservableObject {

    // MARK: - Published state (UI)
    @Published var remaining: TimeInterval = 25 * 60
    @Published var isRunning = false
    @Published var mode: TimerMode = .work
    @Published var overlayNote: String = ""   // note shown in ghost overlay

    var mmss: String {
        let s = max(0, Int(remaining))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
    
    @Published var overlayBrightness: Double = 1.0 {
        didSet {
            let clamped = overlayBrightness.clamped(0.20, 1.0)
            if clamped != overlayBrightness {
                overlayBrightness = clamped   // one corrective write, then stable
            }
        }
    }

    

    // MARK: - Settings (persisted)
    @AppStorage("workMinutes")      var workMinutes: Int = 25
    @AppStorage("breakMinutes")     var breakMinutes: Int = 5
    @AppStorage("longBreakMinutes") var longBreakMinutes: Int = 15
    @AppStorage("longBreakEvery")   var longBreakEvery: Int = 4
    @AppStorage("endBeepVolume")    var endBeepVolume: Double = 0.8

    // MARK: - Internals
    private let timer: TimerService
    private let store: FocusStore

    private var completedWorkSessions: Int = 0
    private var startDate: Date?
    private var plannedMinutesAtStart: Int = 25
    // TimerViewModel.swift

    // Brightness of the overlay (20%…100%), persisted
    @Published var overlayOpacity: Double = 1.0 {
        didSet { UserDefaults.standard.set(overlayOpacity, forKey: "ghostOpacity") }
    }
    // MARK: - Init
    init(timer: TimerService, store: FocusStore) {
        self.timer = timer
        self.store = store

        let savedOpacity = UserDefaults.standard.object(forKey: "ghostOpacity") as? Double
        let initOpacity = (savedOpacity ?? 1.0).clamped(0.20, 1.0)
        self.overlayOpacity = initOpacity
        self.overlayBrightness = initOpacity

        applyDefaultDuration(for: mode)
    }
    
        
   

    // MARK: - Length setters (only when idle)
    func setWorkLength(_ m: Int) {
        guard !isRunning else { return }
        workMinutes = m
        if mode == .work {
            remaining = TimeInterval(m * 60)   // keep countdown in sync
        }
    }

    func setBreakLength(_ m: Int) {
        guard !isRunning else { return }
        breakMinutes = m
        if mode == .breakTime {
            remaining = TimeInterval(m * 60)
        }
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        startDate = Date()

        if mode == .work {
            plannedMinutesAtStart = workMinutes
            if remaining <= 0 { remaining = TimeInterval(workMinutes * 60) }
        } else {
            plannedMinutesAtStart = max(1, Int(remaining.rounded(.down)) / 60)
            if remaining <= 0 { remaining = TimeInterval(breakMinutes * 60) }
        }

        timer.start(
            duration: remaining,
            tick: { [weak self] left in
                DispatchQueue.main.async { self?.remaining = max(0, left) }
            },
            completion: { [weak self] in
                DispatchQueue.main.async { self?.finishInterval() }
            }
        )
    }


    func pause() {
        guard isRunning else { return }
        isRunning = false
        timer.pause()
        logRun(outcome: .paused)     // partial log needs a non-nil startDate → now it has one
    }

    func reset() {
        let wasRunning = isRunning
        isRunning = false
        timer.pause()
        if wasRunning { logRun(outcome: .reset) }
        startDate = nil
        applyDefaultDuration(for: mode)
    }


    func toggleMode() {
        // switch and clear to default length; no auto-start
        mode = (mode == .work ? .breakTime : .work)
        isRunning = false
        timer.pause()
        startDate = nil
        applyDefaultDuration(for: mode)
    }

    /// Convenience used by some tests/tools.
    func setDuration(minutes: Int) {
        guard !isRunning else { return }
        remaining = TimeInterval(minutes * 60)
        if mode == .work { workMinutes = minutes } else { breakMinutes = minutes }
    }

    // MARK: - Completion (no auto-start)
    private func finish() {
        isRunning = false
        timer.pause()
        logRun(outcome: .completed)

        // feedback
        playEndBeep()
        postEndNotification()

        // Prepare next state, but do NOT start it automatically.
        if mode == .work {
            completedWorkSessions += 1
            mode = .breakTime
            let useLong = (longBreakEvery > 0) && (completedWorkSessions % longBreakEvery == 0)
            remaining = TimeInterval((useLong ? longBreakMinutes : breakMinutes) * 60)
        } else {
            mode = .work
            remaining = TimeInterval(workMinutes * 60)
        }
        startDate = nil
    }
    
    // MARK: - Finish interval (NO auto-start)
    private func finishInterval() {
        guard isRunning else { return }      // ignore double-calls
        isRunning = false
        timer.pause()

        // log the run that started at `startDate`
        logRun(outcome: .completed)

        // feedback
        playEndBeep()
        postEndNotification()

        // prepare next state, do NOT autostart
        if mode == .work {
            completedWorkSessions += 1
            mode = .breakTime
            let useLong = (longBreakEvery > 0) && (completedWorkSessions % longBreakEvery == 0)
            remaining = TimeInterval((useLong ? longBreakMinutes : breakMinutes) * 60)
        } else {
            mode = .work
            remaining = TimeInterval(workMinutes * 60)
        }

        startDate = nil
    }


    // MARK: - Helpers
    private func applyDefaultDuration(for mode: TimerMode) {
        switch mode {
        case .work:      remaining = TimeInterval(workMinutes * 60)
        case .breakTime: remaining = TimeInterval(breakMinutes * 60)
        }
    }

    // MARK: - Logging
    private func logRun(outcome: FocusSession.Outcome) {
        guard let start = startDate else { return }
        let now = Date()

        let measured = max(0, Int(now.timeIntervalSince(start)))
        let plannedSecs = max(0, plannedMinutesAtStart * 60)

        // Cap completed actuals to the planned time; partials are real time.
        let actual = (outcome == .completed) ? min(measured, plannedSecs) : measured
        let effectiveEnd: Date = (outcome == .completed)
            ? min(now, start.addingTimeInterval(TimeInterval(plannedSecs)))
            : now

        let s = FocusSession(
            id: UUID(),
            start: start,
            end: effectiveEnd,
            mode: mode,                       // mode that just finished
            plannedMinutes: plannedMinutesAtStart,
            actualSeconds: actual,
            outcome: outcome,
            project: nil,
            note: nil
        )
        store.add(s)
        startDate = nil
    }

    // MARK: - Feedback
    private func playEndBeep() {
        if let sound = NSSound(named: NSSound.Name("Glass")) {
            sound.volume = Float(max(0.0, min(1.0, endBeepVolume)))
            sound.play()
        } else {
            NSSound.beep()
        }
    }

    private func postEndNotification() {
        // Fire-and-forget; if auth is denied, this is a no-op.
        let content = UNMutableNotificationContent()
        if mode == .work {
            content.title = "Work complete"
            content.subtitle = "Time for a break"
        } else {
            content.title = "Break complete"
            content.subtitle = "Back to focus"
        }
        content.sound = .default

        let req = UNNotificationRequest(
            identifier: UUID().string,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }
}

private extension UUID { var string: String { uuidString } }

private extension Comparable {
    func clamped(_ lo: Self, _ hi: Self) -> Self {
        precondition(lo <= hi)
        return min(max(self, lo), hi)
    }
}
