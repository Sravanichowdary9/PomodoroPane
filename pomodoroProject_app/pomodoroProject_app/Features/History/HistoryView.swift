import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: FocusStore

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(sortedDays, id: \.self) { day in
                    section(for: day)
                }
            }
            .padding(16)
        }
        .background(Color.black.opacity(0.60).ignoresSafeArea())
    }

    // MARK: - Sections
    private func section(for day: Date) -> some View {
        let items = grouped[day] ?? []
        let total = items.reduce(0) { $0 + $1.actualSeconds }

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(dayTitle(day))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white.opacity(0.95))
                Spacer()
                Text(hhmmss(total))
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.9))
            }

            ForEach(items, id: \.id) { s in
                row(s)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.18), lineWidth: 1)
                )
        )
    }

    private func row(_ s: FocusSession) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Circle()
                .fill(s.mode == .work ? Color.green.opacity(0.9) : Color.blue.opacity(0.9))
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 2) {
                Text(title(for: s))
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.95))
                Text(subtitle(for: s))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
            }

            Spacer()

            Text(hhmmss(s.actualSeconds))
                .font(.headline.weight(.bold))
                .foregroundStyle(.white.opacity(0.9))
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.04))
        )
    }

    // MARK: - Helpers
    private var grouped: [Date: [FocusSession]] {
        let cal = Calendar.current
        return Dictionary(grouping: store.sessions) { cal.startOfDay(for: $0.start) }
    }

    private var sortedDays: [Date] {
        grouped.keys.sorted(by: >)
    }

    private func dayTitle(_ day: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .full
        f.timeStyle = .none
        return f.string(from: day)
    }

    private func title(for s: FocusSession) -> String {
        let mode = s.mode == .work ? "Work" : "Break"
        let outcome = s.outcome.rawValue.capitalized
        return "\(mode) · \(outcome)"
    }

    private func subtitle(for s: FocusSession) -> String {
        let time = DateFormatter()
        time.dateStyle = .none
        time.timeStyle = .short
        let startText = time.string(from: s.start)

        // NOTE: end is non-optional Date in your model now
        let endText = time.string(from: s.end)

        return "\(startText) – \(endText)  ·  planned \(s.plannedMinutes)m"
    }

    private func hhmmss(_ seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s)
                     : String(format: "%02d:%02d", m, s)
    }
}
