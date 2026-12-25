import Foundation

/// A plain Gregorian calendar day, independent of time zones once created.
struct CivilDay: Hashable, Codable {
    let jdn: Int

    init(jdn: Int) { self.jdn = jdn }

    init(year: Int, month: Int, day: Int) {
        let a = (14 - month) / 12
        let y = year + 4800 - a
        let m = month + 12 * a - 3
        jdn = day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
    }

    /// Always read through a Gregorian calendar, whatever calendar the phone uses.
    init(_ date: Date, timeZone: TimeZone = .current) {
        let c = Self.gregorian(timeZone).dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year!, month: c.month!, day: c.day!)
    }

    var components: (year: Int, month: Int, day: Int) {
        let a = jdn + 32044
        let b = (4 * a + 3) / 146097
        let c = a - 146097 * b / 4
        let d = (4 * c + 3) / 1461
        let e = c - 1461 * d / 4
        let m = (5 * e + 2) / 153
        return (100 * b + d - 4800 + m / 10, m + 3 - 12 * (m / 10), e - (153 * m + 2) / 5 + 1)
    }

    /// Noon, so daylight-saving changes can never move it to another day.
    func date(timeZone: TimeZone = .current) -> Date {
        let c = components
        return Self.gregorian(timeZone).date(
            from: DateComponents(year: c.year, month: c.month, day: c.day, hour: 12))!
    }

    func adding(_ days: Int) -> CivilDay { CivilDay(jdn: jdn + days) }

    static func gregorian(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}

enum DayType: String, Codable, CaseIterable {
    case ordinary, rest, ancestral, holy, extra
}

struct KemeticDate: Hashable {
    let year: Int
    /// 1...12, or 13 for the extra days at the end of the year.
    let month: Int
    let day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// `offset` moves the whole calendar by a number of days, as a user correction.
    init(_ civil: CivilDay, offset: Int = 0) {
        var gregorianYear = civil.components.year
        if civil.jdn < Self.newYear(in: gregorianYear, offset: offset).jdn { gregorianYear -= 1 }
        let index = civil.jdn - Self.newYear(in: gregorianYear, offset: offset).jdn
        self.init(year: gregorianYear - 1600, month: index / 30 + 1, day: index % 30 + 1)
    }

    func civil(offset: Int = 0) -> CivilDay {
        Self.newYear(in: year + 1600, offset: offset).adding((month - 1) * 30 + day - 1)
    }

    /// 11 September, or 12 September when the following Gregorian year is a leap year.
    static func newYear(in gregorianYear: Int, offset: Int = 0) -> CivilDay {
        CivilDay(year: gregorianYear, month: 9, day: isLeap(gregorianYear + 1) ? 12 : 11).adding(offset)
    }

    static func isLeap(_ y: Int) -> Bool { (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 }

    static func length(ofMonth month: Int, year: Int) -> Int {
        guard month == 13 else { return 30 }
        return newYear(in: year + 1601).jdn - newYear(in: year + 1600).jdn - 360
    }

    var isExtraDay: Bool { month == 13 }
    /// 1...10
    var dayOfWeek: Int { (day - 1) % 10 + 1 }

    var type: DayType {
        if isExtraDay { return .extra }
        switch dayOfWeek {
        case 4, 10: return .rest
        case 5: return .ancestral
        case 9: return .holy
        default: return .ordinary
        }
    }

    /// The day number in hieroglyphs: a hobble for ten, a stroke for one.
    var hieroglyphs: String {
        String(repeating: "\u{13386}", count: day / 10) + String(repeating: "\u{133FA}", count: day % 10)
    }

    var previousMonth: (year: Int, month: Int) { month == 1 ? (year - 1, 13) : (year, month - 1) }
    var nextMonth: (year: Int, month: Int) { month == 13 ? (year + 1, 1) : (year, month + 1) }
}

extension KemeticDate {
    /// How far the grain has grown during the Mysteries of Wesir, 0...1. Nil outside them.
    var grainGrowth: Double? {
        guard month == 4, (12...30).contains(day) else { return nil }
        return Double(day - 11) / 19
    }
}
