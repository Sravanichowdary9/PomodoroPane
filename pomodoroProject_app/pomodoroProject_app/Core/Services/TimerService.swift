import Foundation

/// Drift-proof countdown anchored to a single finish time (endDate).
/// UI stays correct even if the app stalls, sleeps, or the process is throttled.
final class TimerService {

    // MARK: - Callbacks (always delivered on main thread)
    private var tickHandler: ((TimeInterval) -> Void)?
    private var completionHandler: (() -> Void)?

    // MARK: - State
    private var timer: DispatchSourceTimer?
    private var endDate: Date?
    private var pausedRemaining: TimeInterval = 0

    /// Test-time scale factor. In the app this is 1.0; in tests we set an env var.
    private let timeScale: Double = {
        if let s = ProcessInfo.processInfo.environment["TIME_SCALE"],
           let v = Double(s), v > 0 { return v }
        return 1.0
    }()

    deinit { cancelTimer() }

    /// Start (or restart) a countdown for `duration` seconds.
    /// - Parameters:
    ///   - duration: seconds to count down from (real seconds before scaling)
    ///   - tick: called frequently with current remaining seconds (>= 0)
    ///   - completion: called once when it reaches 0
    func start(
        duration: TimeInterval,
        tick: @escaping (TimeInterval) -> Void,
        completion: @escaping () -> Void
    ) {
        // Reset state and store handlers
        cancelTimer()
        tickHandler = tick
        completionHandler = completion
        pausedRemaining = 0

        // Anchor to an absolute finish time (scaled for tests)
        let scaled = duration * timeScale
        endDate = Date().addingTimeInterval(scaled)

        // Schedule ticking
        scheduleTimer()

        // Immediate UI update so the label snaps without waiting a tick
        notifyTickNow()
    }

    /// Pause and preserve the remaining time.
    func pause() {
        // If we were running, freeze remaining time and stop ticking
        if let end = endDate {
            pausedRemaining = max(0, end.timeIntervalSinceNow)
        }
        endDate = nil
        cancelTimer()
        notifyTickNow() // keep UI in sync with the paused value
    }

    /// Resume from the last paused remaining time.
    // TimerService.swift
    func resume() {
        guard endDate == nil, pausedRemaining > 0 else { return }
        endDate = Date().addingTimeInterval(pausedRemaining)  // no re-scaling
        pausedRemaining = 0
        scheduleTimer()
        notifyTickNow()
    }


    // MARK: - Internals

    private func scheduleTimer() {
        cancelTimer()

        // GCD timer is robust vs. runloop stalls and background throttling
        let t = DispatchSource.makeTimerSource(queue: .global(qos: .userInteractive))
        t.schedule(deadline: .now(), repeating: .milliseconds(200), leeway: .milliseconds(50))

        t.setEventHandler { [weak self] in
            guard let self = self, let end = self.endDate else { return }
            let remaining = max(0, end.timeIntervalSinceNow)

            // Emit tick on main
            self.dispatchOnMain { self.tickHandler?(remaining) }

            if remaining <= 0 {
                // Finish once
                self.endDate = nil
                self.cancelTimer()
                self.dispatchOnMain { self.completionHandler?() }
            }
        }

        timer = t
        t.resume()
    }

    private func cancelTimer() {
        timer?.setEventHandler {}
        timer?.cancel()
        timer = nil
    }

    private func notifyTickNow() {
        let r: TimeInterval
        if let end = endDate {
            r = max(0, end.timeIntervalSinceNow)
        } else {
            r = max(0, pausedRemaining)
        }
        dispatchOnMain { self.tickHandler?(r) }
    }

    private func dispatchOnMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
    }
}
