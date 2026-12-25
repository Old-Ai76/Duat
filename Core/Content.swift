import Foundation

/// Where a piece of text comes from. Shown beside every entry.
enum Origin: String, Codable {
    case ancient, modern, app

    var label: String {
        switch self {
        case .ancient: return "From ancient sources"
        case .modern: return "Modern practice"
        case .app: return "Written for this app"
        }
    }
}

struct MonthInfo: Codable { let name, also, season: String }

struct DayTypeInfo: Codable {
    let title, what, how: String
    let origin: Origin
}

struct Festival: Codable, Identifiable {
    let id, name: String
    let month, startDay, endDay: Int
    let netjeru, what, how, say: String
    let origin: Origin
    let source: String
    var span: Int { endDay - startDay }
}

struct Offering: Codable, Hashable {
    let offer, why, how, say: String
    let origin: Origin
}

struct Prayer: Codable, Hashable {
    let title, text: String
    let origin: Origin
}

struct Deity: Codable, Identifiable, Hashable {
    let id, name, also, epithet, about, care: String
    let offerings: [Offering]
    let prayers: [Prayer]
}

struct Lesson: Codable, Identifiable {
    let id, title, body, tryThis: String
    let origin: Origin
}

struct Rite: Codable, Identifiable {
    let id, title, purpose: String
    let need, steps: [String]
    let say, after: String
    let origin: Origin
    let source: String
}

struct Content: Codable {
    let months: [MonthInfo]
    let dayTypes: [String: DayTypeInfo]
    let festivals: [Festival]
    let deities: [Deity]
    let lessons: [Lesson]
    let rites: [Rite]

    func info(for type: DayType) -> DayTypeInfo { dayTypes[type.rawValue]! }

    /// Most specific first, so a one-day feast comes before the season around it.
    func festivals(on date: KemeticDate) -> [Festival] {
        festivals
            .filter { $0.month == date.month && ($0.startDay...$0.endDay).contains(date.day) }
            .sorted { $0.span < $1.span }
    }
}

/// Rotates through the altar one deity a day, moving to a new offering each round.
func suggestion(for day: CivilDay, altar: [Deity]) -> (deity: Deity, offering: Offering)? {
    let usable = altar.filter { !$0.offerings.isEmpty }
    guard !usable.isEmpty else { return nil }
    let deity = usable[day.jdn % usable.count]
    return (deity, deity.offerings[(day.jdn / usable.count) % deity.offerings.count])
}
