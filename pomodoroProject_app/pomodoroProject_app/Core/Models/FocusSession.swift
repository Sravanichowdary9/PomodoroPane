//
//  FocusSession.swift
//  pomodoroProject_app
//
//  Created by Sravani on 9/9/2025.
//

// Models/FocusSession.swift
import Foundation

/// One run between Start and Pause/Reset/Complete.
struct FocusSession: Identifiable, Codable, Hashable {
    enum Outcome: String, Codable { case completed, paused, reset }

    let id: UUID
    let start: Date
    let end: Date
    let mode: TimerMode          // .work or .breakTime
    let plannedMinutes: Int      // planned duration when started
    let actualSeconds: Int       // elapsed seconds for this run
    let outcome: Outcome
    let project: String?         // optional tag
    let note: String?            // optional note
}
