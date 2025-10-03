// Features/Insights/InsightsView.swift
import SwiftUI

// MARK: - Small shared formatters (local to this file)

fileprivate func longMinutes(_ m: Int) -> String {
    let h = m / 60, mm = m % 60
    if h == 0 { return "\(mm)m" }
    if mm == 0 { return "\(h)h" }
    return "\(h)h \(String(format: "%02dm", mm))"
}

fileprivate func hhmm(_ m: Int) -> String {
    let h = m / 60, mm = m % 60
    return h > 0 ? String(format: "%d:%02d", h, mm)
                 : String(format: "%02dm", mm)
}

// MARK: - Insights (container)

struct InsightsView: View {
    @EnvironmentObject var store: FocusStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // TODAY
                TodayRow(summary: store.todaySummary())

                // WEEK (stacked work+break bars)
                WeekSectionStacked(
                    stacks: store.weekStacks(),
                    totalMinutes: store.minutesThisWeek(filter: nil)
                )

                // YEAR (WORK-only grid, fast)
                YearGridSimple(
                    cells: store.yearWorkSimple(),
                    totalMinutes: store.minutesThisYearWork()
                )
            }
            .padding(16)
        }
    }
}

// MARK: - Today (equal-width pills)

private struct TodayRow: View {
    let summary: FocusStore.TodaySummary

    // One place to tweak the rhythm
    private let pillHeight: CGFloat = 92
    private let columns = 5
    private let spacing: CGFloat = 12

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Today")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white.opacity(0.95))
                Spacer()
            }

            GeometryReader { proxy in
                // Equal widths across 5 columns
                let w = max(120, (proxy.size.width - spacing * CGFloat(columns - 1)) / CGFloat(columns))

                HStack(spacing: spacing) {
                    TodayCard(title: "Work",          value: longMinutes(summary.workMinutes))
                        .frame(width: w, height: pillHeight)

                    TodayCard(title: "Break",         value: longMinutes(summary.breakMinutes))
                        .frame(width: w, height: pillHeight)

                    TodayCard(title: "Total (work)",  value: longMinutes(summary.totalWorkMinutes))
                        .frame(width: w, height: pillHeight)

                    TodayCard(title: "25m",           value: "×\(summary.count25)")
                        .frame(width: w, height: pillHeight)

                    TodayCard(title: "50m",           value: "×\(summary.count50)")
                        .frame(width: w, height: pillHeight)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: pillHeight) // keep the row from collapsing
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
}

private struct TodayCard: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.65))
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(value)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white.opacity(0.95))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                )
        )
    }
}

// MARK: - Week bars (stacked work+break, responsive)

private struct WeekSectionStacked: View {
    struct Day: Identifiable {
        let id = UUID()
        let label: String
        let work: Int
        let brk: Int
        var total: Int { work + brk }
    }

    let stacks: [(label: String, work: Int, brk: Int)]
    let totalMinutes: Int

    @State private var hovered: Int? = nil
    private let chartHeight: CGFloat = 120

    var body: some View {
        let days = stacks.map { Day(label: $0.label, work: $0.work, brk: $0.brk) }
        let maxValue = max(days.map(\.total).max() ?? 0, 1)

        VStack(spacing: 10) {
            HStack {
                Text("This Week")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white.opacity(0.95))
                Spacer()
                Text(hhmm(totalMinutes))
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.9))
            }

            HStack(spacing: 10) {
                legendChip(color: .green.opacity(0.8), title: "Work")
                legendChip(color: .blue.opacity(0.8),  title: "Break")
                Spacer(minLength: 0)
            }

            GeometryReader { proxy in
                let n = max(days.count, 1)
                let spacing: CGFloat = 10
                let totalSpacing = spacing * CGFloat(n - 1)
                let barWidth = max(14, (proxy.size.width - totalSpacing) / CGFloat(n))

                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(Array(days.enumerated()), id: \.offset) { i, d in
                        let workH  = CGFloat(d.work) / CGFloat(maxValue) * chartHeight
                        let breakH = CGFloat(d.brk)  / CGFloat(maxValue) * chartHeight
                        let totalH = max(workH + breakH, 1)

                        VStack(spacing: 6) {
                            ZStack(alignment: .bottom) {
                                VStack(spacing: 0) {
                                    Spacer(minLength: 0)
                                    Rectangle()
                                        .fill(Color.blue.opacity(0.75))  // Break
                                        .frame(width: barWidth, height: breakH)
                                    Rectangle()
                                        .fill(Color.green.opacity(0.80)) // Work
                                        .frame(width: barWidth, height: workH)
                                }
                                .frame(height: chartHeight)

                                if hovered == i, d.total > 0 {
                                    Text(tooltipText(d))
                                        .font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 8).padding(.vertical, 4)
                                        .background(
                                            Capsule().fill(Color.white)
                                                .shadow(color: .black.opacity(0.25), radius: 6, x: 0, y: 2)
                                        )
                                        .foregroundColor(.black)
                                        .offset(y: -(totalH + 14))
                                        .zIndex(1)
                                        .allowsHitTesting(false)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .center)
                            .contentShape(Rectangle())
                            .onHover { inside in hovered = inside ? i : nil }

                            Text(d.label)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.7))
                                .frame(width: barWidth + 2)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .frame(height: chartHeight + 30)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.18), lineWidth: 1))
        )
    }

    private func legendChip(color: Color, title: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 10, height: 10)
            Text(title).font(.caption2).foregroundStyle(.white.opacity(0.75))
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.05)))
    }

    private func tooltipText(_ d: Day) -> String {
        func fmt(_ m: Int) -> String {
            let h = m / 60, mm = m % 60
            if h == 0 { return "\(mm)m" }
            if mm == 0 { return "\(h)h" }
            return "\(h)h \(String(format:"%02dm", mm))"
        }
        let parts = [
            d.work  > 0 ? "Work \(fmt(d.work))"   : nil,
            d.brk   > 0 ? "Break \(fmt(d.brk))"   : nil,
            "Total \(fmt(d.total))"
        ].compactMap { $0 }
        return parts.joined(separator: " • ")
    }
}

// MARK: - Year grid (WORK only, calendar year)

private struct YearGridSimple: View {
    // Precomputed immutable data
    let weekStarts: [Date]
    let minutesByDay: [Date: Int]          // startOfDay -> work minutes
    let monthLabelByWeek: [Int: String]    // week index -> month tick
    let yearStart: Date
    let yearEnd: Date
    let totalMinutes: Int

    // UI state
    @State private var hover: (col: Int, row: Int, date: Date, minutes: Int)?

    // Styling
    private let cellSize: CGFloat = 11
    private let gap: CGFloat = 3
    private let ddmmyy: DateFormatter = {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("dd/MM/yy")
        return f
    }()

    init(cells: [YearSimpleCell], totalMinutes: Int) {
        self.totalMinutes = totalMinutes

        let cal = Calendar.current
        let now = Date()
        let yStart = cal.date(from: cal.dateComponents([.year], from: now))!
        let yEnd   = cal.date(byAdding: .year, value: 1, to: yStart)!

        // Fill the whole year so we draw a complete grid
        var dict: [Date: Int] = [:]
        var d = yStart
        while d < yEnd {
            dict[cal.startOfDay(for: d)] = 0
            d = cal.date(byAdding: .day, value: 1, to: d)!
        }

        // Apply WORK minutes
        for c in cells {
            let day = cal.startOfDay(for: c.date)
            if day >= yStart && day < yEnd {
                dict[day, default: 0] += c.minutes
            }
        }

        // Build week columns
        var weeks: [Date] = []
        var w = cal.dateInterval(of: .weekOfYear, for: yStart)!.start
        while w < yEnd {
            weeks.append(w)
            w = cal.date(byAdding: .weekOfYear, value: 1, to: w)!
        }

        // Month ticks — single letter to avoid wrapping
        var labels: [Int: String] = [:]
        let monthSymbols = DateFormatter().shortStandaloneMonthSymbols ?? []
        for (i, ws) in weeks.enumerated() {
            for off in 0..<7 {
                let dd = cal.date(byAdding: .day, value: off, to: ws)!
                if dd >= yStart && dd < yEnd && cal.component(.day, from: dd) == 1 {
                    let m = cal.component(.month, from: dd) - 1
                    labels[i] = String((monthSymbols.indices.contains(m) ? monthSymbols[m] : " ").prefix(1))
                    break
                }
            }
        }

        self.yearStart = yStart
        self.yearEnd = yEnd
        self.weekStarts = weeks
        self.minutesByDay = dict
        self.monthLabelByWeek = labels
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Pomodoro Sessions This Year (Work)")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white.opacity(0.95))
                Spacer()
                Text(hhmm(totalMinutes))
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.9))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 6) {

                    // Month ticks
                    HStack(spacing: gap) {
                        ForEach(Array(weekStarts.indices), id: \.self) { i in
                            Text(monthLabelByWeek[i] ?? "")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.65))
                                .frame(width: cellSize, alignment: .leading)
                                .fixedSize()
                        }
                    }

                    // Grid (7 rows x weeks)
                    HStack(alignment: .top, spacing: gap) {
                        ForEach(Array(weekStarts.enumerated()), id: \.offset) { col, ws in
                            WeekColumnView(
                                weekStart: ws,
                                columnIndex: col,
                                yearStart: yearStart,
                                yearEnd: yearEnd,
                                minutesByDay: minutesByDay,
                                cellSize: cellSize,
                                gap: gap,
                                hover: $hover,
                                colorFunction: color,
                                ddmmyy: ddmmyy
                            )
                        }
                    }
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white.opacity(0.04))
                    )
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.18), lineWidth: 1))
        )
    }

    private func color(for minutes: Int, enabled: Bool) -> Color {
        guard enabled else { return Color.white.opacity(0.12) }
        switch minutes {
        case 0:          return Color.white.opacity(0.14)
        case 1..<25:     return Color.green.opacity(0.30)
        case 25..<50:    return Color.green.opacity(0.50)
        case 50..<100:   return Color.green.opacity(0.70)
        case 100..<150:  return Color.green.opacity(0.85)
        default:         return Color.green
        }
    }
}

// MARK: - Year grid helpers

private struct WeekColumnView: View {
    let weekStart: Date
    let columnIndex: Int
    let yearStart: Date
    let yearEnd: Date
    let minutesByDay: [Date: Int]
    let cellSize: CGFloat
    let gap: CGFloat
    @Binding var hover: (col: Int, row: Int, date: Date, minutes: Int)?
    let colorFunction: (Int, Bool) -> Color
    let ddmmyy: DateFormatter

    var body: some View {
        let cal = Calendar.current
        VStack(spacing: gap) {
            ForEach(0..<7, id: \.self) { row in
                let day = cal.date(byAdding: .day, value: row, to: weekStart)!
                DayCellView(
                    day: day,
                    row: row,
                    columnIndex: columnIndex,
                    yearStart: yearStart,
                    yearEnd: yearEnd,
                    minutesByDay: minutesByDay,
                    cellSize: cellSize,
                    hover: $hover,
                    colorFunction: colorFunction,
                    ddmmyy: ddmmyy
                )
            }
        }
    }
}

private struct DayCellView: View {
    let day: Date
    let row: Int
    let columnIndex: Int
    let yearStart: Date
    let yearEnd: Date
    let minutesByDay: [Date: Int]
    let cellSize: CGFloat
    @Binding var hover: (col: Int, row: Int, date: Date, minutes: Int)?
    let colorFunction: (Int, Bool) -> Color
    let ddmmyy: DateFormatter

    var body: some View {
        let cal = Calendar.current
        let inYear = (day >= yearStart && day < yearEnd)
        let mins = inYear ? (minutesByDay[cal.startOfDay(for: day)] ?? 0) : 0

        Rectangle()
            .fill(colorFunction(mins, inYear))
            .frame(width: cellSize, height: cellSize)
            .cornerRadius(2)
            .contentShape(Rectangle())
            .onHover { inside in
                if inside && inYear {
                    hover = (columnIndex, row, day, mins)
                } else if hover?.col == columnIndex && hover?.row == row {
                    hover = nil
                }
            }
            .overlay(alignment: .top) {
                if let h = hover, h.col == columnIndex, h.row == row {
                    TooltipBubble(text: "\(longMinutes(mins)) • \(ddmmyy.string(from: day))")
                        .offset(y: -26)
                        .zIndex(1000)
                        .allowsHitTesting(false)
                }
            }
            .zIndex(10)
    }
}

private struct TooltipBubble: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.25), radius: 6, x: 0, y: 2)
            )
            .foregroundColor(.black)
            .fixedSize()
    }
}
