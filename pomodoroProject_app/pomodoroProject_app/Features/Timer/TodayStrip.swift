//
//  TodayStrip.swift
//  
//
//  Created by Sravani on 15/9/2025.
//

// Features/Timer/TodayStrip.swift
import SwiftUI

struct TodayStrip: View {
    @EnvironmentObject var store: FocusStore

    var body: some View {
        let workMins  = store.minutesToday(filter: .work,      outcome: .completed)
        let breakMins = store.minutesToday(filter: .breakTime, outcome: .completed)
        let totalWork = workMins // total = work-only

        let todaysWorkSessions = store.sessionsToday(mode: .work, outcome: .completed)
        let count25 = todaysWorkSessions.filter { $0.plannedMinutes == 25 }.count
        let count50 = todaysWorkSessions.filter { $0.plannedMinutes == 50 }.count

        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                StatChip(title: "Work",  value: hoursString(workMins))
                StatChip(title: "Break", value: hoursString(breakMins))
                StatChip(title: "Total (work)", value: hoursString(totalWork))
                StatChip(title: "25m", value: "×\(count25)")
                StatChip(title: "50m", value: "×\(count50)")
            }
            .padding(12)
        }
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(.white.opacity(0.15), lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Today summary")
    }

    private func hoursString(_ minutes: Int) -> String {
        String(format: "%.1fh", Double(minutes) / 60.0)
    }
}

private struct StatChip: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.70))
            Text(value)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .monospacedDigit()
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
    }
}
