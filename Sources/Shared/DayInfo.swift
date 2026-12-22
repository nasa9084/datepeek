import Foundation

/// Today's date as the control and the widget show it.
struct DayInfo: Equatable, Sendable {
    /// Day of the month, 1...31
    let day: Int
    /// Day of the week as `Calendar` numbers it: 1 is Sunday, 7 is Saturday
    let weekday: Int
    /// The date this was made from
    let date: Date
    /// The language and region of the texts below
    let locale: Locale

    init(date: Date = .now, calendar: Calendar = .autoupdatingCurrent, locale: Locale = .autoupdatingCurrent) {
        // Days and weekdays come from the Gregorian calendar whatever the user's calendar is:
        // the symbols are drawn for its 31 days and 7 weekdays
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let parts = gregorian.dateComponents([.day, .weekday], from: date)
        self.day = parts.day ?? 1
        self.weekday = parts.weekday ?? 1
        self.date = date
        self.locale = locale
    }

    /// Name of the custom symbol that draws this day and weekday (Resources/DateSymbols.xcassets,
    /// written by tools/make-symbols.py)
    var symbolName: String {
        Self.symbolName(day: day, weekday: weekday, language: Self.symbolLanguage)
    }

    static func symbolName(day: Int, weekday: Int, language: String) -> String {
        "date.\(day).\(weekday).\(language)"
    }

    /// Weekdays in the symbols are Japanese when the app runs in Japanese, English otherwise
    static var symbolLanguage: String {
        Bundle.main.preferredLocalizations.first == "ja" ? "ja" : "en"
    }

    /// "12月22日" / "Dec 22"
    var dateText: String {
        date.formatted(.dateTime.month(.abbreviated).day().locale(locale))
    }

    /// "火曜日" / "Tuesday"
    var weekdayText: String {
        date.formatted(.dateTime.weekday(.wide).locale(locale))
    }

    /// "2026年12月" / "December 2026"
    var monthText: String {
        date.formatted(.dateTime.year().month(.wide).locale(locale))
    }

    /// The next midnight, when the shown date goes out of date
    static func nextMidnight(after date: Date = .now, calendar: Calendar = .autoupdatingCurrent) -> Date {
        calendar.nextDate(after: date, matching: DateComponents(hour: 0, minute: 0, second: 0), matchingPolicy: .nextTime)
            ?? date.addingTimeInterval(24 * 60 * 60)
    }

    /// When to next bring the control and the widget up to date: at midnight, and every hour before
    /// it so that a reload the system skipped at midnight is made up for soon after
    static func nextRefresh(after date: Date = .now, calendar: Calendar = .autoupdatingCurrent) -> Date {
        min(nextMidnight(after: date, calendar: calendar), date.addingTimeInterval(60 * 60))
    }
}
