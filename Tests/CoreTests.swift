import XCTest
@testable import DuatCore

final class CoreTests: XCTestCase {
    func k(_ y: Int, _ m: Int, _ d: Int) -> KemeticDate { KemeticDate(CivilDay(year: y, month: m, day: d)) }

    func testMatchesReferenceScreenshot() {
        XCTAssertEqual(k(2026, 12, 10), KemeticDate(year: 426, month: 4, day: 1))
        XCTAssertEqual(k(2026, 12, 25), KemeticDate(year: 426, month: 4, day: 16))
        XCTAssertEqual(k(2027, 1, 8), KemeticDate(year: 426, month: 4, day: 30))
        XCTAssertEqual(k(2027, 1, 9), KemeticDate(year: 426, month: 5, day: 1))
        let expected: [Int: DayType] = [10: .ordinary, 13: .rest, 14: .ancestral, 18: .holy, 19: .rest,
                                        23: .rest, 24: .ancestral, 25: .ordinary, 28: .holy, 29: .rest]
        for (day, type) in expected { XCTAssertEqual(k(2026, 12, day).type, type, "Dec \(day)") }
    }

    func testYearEnds() {
        XCTAssertEqual(k(2026, 9, 10), KemeticDate(year: 425, month: 13, day: 5))
        XCTAssertEqual(k(2026, 9, 11), KemeticDate(year: 426, month: 1, day: 1))
        XCTAssertEqual(k(2027, 9, 11), KemeticDate(year: 426, month: 13, day: 6))
        XCTAssertEqual(k(2027, 9, 12), KemeticDate(year: 427, month: 1, day: 1))
        XCTAssertEqual(KemeticDate.length(ofMonth: 13, year: 425), 5)
        XCTAssertEqual(KemeticDate.length(ofMonth: 13, year: 426), 6)
    }

    func testEveryDayRoundTripsAndFollowsOn() {
        for offset in [-10, 0, 10] {
            var previous: KemeticDate?
            let start = CivilDay(year: 2020, month: 1, day: 1).jdn
            for jdn in start..<(start + 11_000) {
                let civil = CivilDay(jdn: jdn)
                let c = civil.components
                XCTAssertEqual(CivilDay(year: c.year, month: c.month, day: c.day), civil)
                let date = KemeticDate(civil, offset: offset)
                XCTAssertEqual(date.civil(offset: offset), civil)
                if let p = previous {
                    let follows = date.day == p.day + 1 && date.month == p.month
                    XCTAssertTrue(follows || date.day == 1, "\(p) then \(date)")
                }
                previous = date
            }
        }
    }

    func testGrainGrowsOnlyDuringTheMysteries() {
        XCTAssertNil(KemeticDate(year: 426, month: 4, day: 11).grainGrowth)
        XCTAssertNil(KemeticDate(year: 426, month: 5, day: 1).grainGrowth)
        XCTAssertNil(KemeticDate(year: 426, month: 3, day: 16).grainGrowth)
        XCTAssertEqual(KemeticDate(year: 426, month: 4, day: 30).grainGrowth, 1)
        let growth = (12...30).compactMap { KemeticDate(year: 426, month: 4, day: $0).grainGrowth }
        XCTAssertEqual(growth.count, 19)
        XCTAssertEqual(growth, growth.sorted())
        XCTAssertGreaterThan(growth[0], 0)
    }

    func testTimeZones() {
        let instant = ISO8601DateFormatter().date(from: "2026-12-24T23:30:00Z")!
        XCTAssertEqual(CivilDay(instant, timeZone: TimeZone(identifier: "Europe/Paris")!), CivilDay(year: 2026, month: 12, day: 25))
        XCTAssertEqual(CivilDay(instant, timeZone: TimeZone(identifier: "UTC")!), CivilDay(year: 2026, month: 12, day: 24))
        let day = CivilDay(year: 2027, month: 3, day: 28)
        XCTAssertEqual(CivilDay(day.date()), day)
    }

    func content() throws -> Content {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try JSONDecoder().decode(Content.self, from: Data(contentsOf: root.appending(path: "App/Resources/content.json")))
    }

    func testContentIsComplete() throws {
        let c = try content()
        XCTAssertEqual(c.months.count, 13)
        for type in DayType.allCases { XCTAssertNotNil(c.dayTypes[type.rawValue]) }
        XCTAssertEqual(c.deities.map(\.id), ["bast", "aset", "anpu"])
        XCTAssertEqual(Set(c.festivals.map(\.id)).count, c.festivals.count)
        for f in c.festivals {
            XCTAssertTrue((1...13).contains(f.month) && f.startDay >= 1 && f.startDay <= f.endDay, f.id)
            XCTAssertLessThanOrEqual(f.endDay, f.month == 13 ? 6 : 30, f.id)
            XCTAssertFalse(f.source.isEmpty, f.id)
        }
        for d in c.deities { XCTAssertFalse(d.offerings.isEmpty || d.prayers.isEmpty) }
    }

    func testFestivalPriority() throws {
        let c = try content()
        XCTAssertEqual(c.festivals(on: KemeticDate(year: 426, month: 4, day: 16)).map(\.id), ["mysteries"])
        XCTAssertEqual(c.festivals(on: KemeticDate(year: 426, month: 4, day: 26)).map(\.id), ["sokar", "mysteries"])
        XCTAssertTrue(c.festivals(on: KemeticDate(year: 426, month: 4, day: 11)).isEmpty)
    }

    func testSuggestionsRotateAndCoverEverything() throws {
        let altar = try content().deities
        let start = CivilDay(year: 2026, month: 12, day: 25)
        var seen: [String: Set<Offering>] = [:]
        for i in 0..<60 {
            let s = suggestion(for: start.adding(i), altar: altar)!
            seen[s.deity.id, default: []].insert(s.offering)
            XCTAssertNotEqual(s.deity.id, suggestion(for: start.adding(i + 1), altar: altar)!.deity.id)
        }
        for d in altar { XCTAssertEqual(seen[d.id]?.count, d.offerings.count) }
        XCTAssertNil(suggestion(for: start, altar: []))
    }

    func tempURL() -> URL { FileManager.default.temporaryDirectory.appending(path: UUID().uuidString).appendingPathExtension("json") }

    func testJournalPersistsAndImportsOnce() throws {
        let day = CivilDay(year: 2026, month: 12, day: 25), url = tempURL()
        let store = Store(url: url)
        store.add(JournalEntry(day: day, kind: .note, text: "Clear dream"))
        store.add(JournalEntry(day: day, kind: .offering, deity: "bast", text: "Water"))
        XCTAssertEqual(Store(url: url).entries(on: day).count, 2)
        XCTAssertTrue(store.hasOffering(on: day, to: "bast"))

        let other = Store(url: tempURL())
        XCTAssertEqual(try other.importData(store.exportData()), 2)
        XCTAssertEqual(try other.importData(store.exportData()), 0)
        XCTAssertThrowsError(try other.importData(Data("nope".utf8)))
        XCTAssertEqual(other.data.entries.count, 2)
    }

    func testDamagedJournalIsKept() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: "duat-journal.json")
        try Data("{broken".utf8).write(to: url)
        let store = Store(url: url)
        XCTAssertNotNil(store.problem)
        store.add(JournalEntry(day: CivilDay(jdn: 1), kind: .note, text: "x"))
        let kept = try FileManager.default.contentsOfDirectory(atPath: folder.path).first { $0.contains("damaged") }
        XCTAssertEqual(try String(contentsOf: folder.appending(path: XCTUnwrap(kept)), encoding: .utf8), "{broken")
    }
}
