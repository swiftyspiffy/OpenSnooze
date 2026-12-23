import Foundation

/// Calendar positions are based on the machine's reporting date, independent of
/// the time zone on the iPhone. A missing record and a zero-use record differ.
struct ReportMonth: Equatable, Sendable {
    let first: Day
    let count: Int
    let leading: Int
    var cells: Int { ((count + leading + 6) / 7) * 7 }

    init(containing day: Day, firstWeekday: Int) {
        let calendar = Day.calendar
        let first = day.advanced(1 - calendar.component(.day, from: day.value))
        self.first = first
        count = calendar.range(of: .day, in: .month, for: first.value)!.count
        leading = (calendar.component(.weekday, from: first.value) - firstWeekday + 7) % 7
    }

    func day(at position: Int) -> Day? {
        guard (leading..<(leading + count)).contains(position) else { return nil }
        return first.advanced(position - leading)
    }

    static func recordedMonths(in nights: [Night]) -> [Day] {
        let months = nights.map { $0.day.advanced(1 - Day.calendar.component(.day, from: $0.day.value)) }
        return Set(months).sorted()
    }

    static func title(_ day: Day) -> String {
        var format = Date.FormatStyle().month(.wide).year()
        format.timeZone = .gmt
        format.calendar = Day.calendar
        return day.value.formatted(format)
    }
}
