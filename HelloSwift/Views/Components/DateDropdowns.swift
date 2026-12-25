import SwiftUI

/// Year / Month / Day glass dropdown menus mirroring Android's `DateDropdowns`.
struct DateDropdowns: View {
    @Binding var selectedDate: Date

    private var calendar: Calendar { Calendar.current }

    private var currentYear: Int {
        calendar.component(.year, from: Date())
    }

    private var selectedYear: Int {
        calendar.component(.year, from: selectedDate)
    }

    private var selectedMonth: Int {
        calendar.component(.month, from: selectedDate)
    }

    private var selectedDay: Int {
        calendar.component(.day, from: selectedDate)
    }

    private var years: [Int] {
        Array((2000...max(currentYear, selectedYear)).reversed())
    }

    private var months: [Int] {
        Array(1...12)
    }

    private var daysInSelectedMonth: [Int] {
        let maxDay = daysCount(year: selectedYear, month: selectedMonth)
        return Array(1...maxDay)
    }

    var body: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                dropdownTile(label: "年", valueText: "\(selectedYear)") {
                    ForEach(years, id: \.self) { year in
                        Button("\(year) 年") {
                            updateDate(year: year, month: selectedMonth, day: selectedDay)
                        }
                    }
                }

                dropdownTile(label: "月", valueText: String(format: "%02d", selectedMonth)) {
                    ForEach(months, id: \.self) { month in
                        Button("\(month) 月") {
                            updateDate(year: selectedYear, month: month, day: selectedDay)
                        }
                    }
                }

                dropdownTile(label: "日", valueText: String(format: "%02d", selectedDay)) {
                    ForEach(daysInSelectedMonth, id: \.self) { day in
                        Button("\(day) 日") {
                            updateDate(year: selectedYear, month: selectedMonth, day: day)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func dropdownTile<MenuContent: View>(
        label: String,
        valueText: String,
        @ViewBuilder content: () -> MenuContent
    ) -> some View {
        Menu {
            content()
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(GuiWuTheme.tertiaryText)
                HStack(spacing: 4) {
                    Text(valueText)
                        .font(.subheadline.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(GuiWuTheme.primaryText)
                    Spacer(minLength: 2)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2)
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .guiWuGlassCard(cornerRadius: 14, interactive: true)
        }
    }

    private func daysCount(year: Int, month: Int) -> Int {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        guard let date = calendar.date(from: comps),
              let range = calendar.range(of: .day, in: .month, for: date)
        else {
            return 30
        }
        return range.count
    }

    private func updateDate(year: Int, month: Int, day: Int) {
        let clampedDay = min(day, daysCount(year: year, month: month))
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = clampedDay
        if let newDate = calendar.date(from: comps) {
            selectedDate = newDate
        }
    }
}
