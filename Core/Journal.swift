import Foundation
import Observation

struct JournalEntry: Codable, Identifiable, Hashable {
    enum Kind: String, Codable { case note, offering }
    var id = UUID()
    var day: CivilDay
    var created = Date()
    var kind: Kind
    var deity: String?
    var text: String
}

struct SavedData: Codable {
    var entries: [JournalEntry] = []
    var customDeities: [Deity] = []
}

@Observable
final class Store {
    private(set) var data = SavedData()
    /// Shown to the user when something could not be read or saved.
    var problem: String?

    @ObservationIgnored private let url: URL

    init(url: URL = URL.documentsDirectory.appending(path: "duat-journal.json")) {
        self.url = url
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            data = try JSONDecoder().decode(SavedData.self, from: Data(contentsOf: url))
        } catch {
            // Move the damaged file aside rather than ever writing over it.
            let stamp = Int(Date().timeIntervalSince1970)
            let backup = url.deletingLastPathComponent().appending(path: "duat-journal-damaged-\(stamp).json")
            try? FileManager.default.moveItem(at: url, to: backup)
            problem = "Your journal file couldn't be read. It was kept as \(backup.lastPathComponent), and a new journal was started."
        }
    }

    var newestFirst: [JournalEntry] {
        data.entries.sorted { ($0.day.jdn, $0.created) > ($1.day.jdn, $1.created) }
    }

    func entries(on day: CivilDay) -> [JournalEntry] { newestFirst.filter { $0.day == day } }

    func hasOffering(on day: CivilDay, to deity: String) -> Bool {
        data.entries.contains { $0.day == day && $0.kind == .offering && $0.deity == deity }
    }

    func add(_ entry: JournalEntry) { data.entries.append(entry); save() }
    func delete(_ id: UUID) { data.entries.removeAll { $0.id == id }; save() }

    func removeOffering(on day: CivilDay, to deity: String) {
        data.entries.removeAll { $0.day == day && $0.kind == .offering && $0.deity == deity }
        save()
    }

    func add(_ deity: Deity) { data.customDeities.append(deity); save() }
    func deleteDeity(_ id: String) { data.customDeities.removeAll { $0.id == id }; save() }

    func exportData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(data)
    }

    /// Adds anything not already here. Returns how many entries were new.
    @discardableResult
    func importData(_ incoming: Data) throws -> Int {
        let other = try JSONDecoder().decode(SavedData.self, from: incoming)
        let known = Set(data.entries.map(\.id))
        let fresh = other.entries.filter { !known.contains($0.id) }
        let knownDeities = Set(data.customDeities.map(\.id))
        data.entries += fresh
        data.customDeities += other.customDeities.filter { !knownDeities.contains($0.id) }
        save()
        return fresh.count
    }

    private func save() {
        do { try exportData().write(to: url, options: .atomic) }
        catch { problem = "That couldn't be saved: \(error.localizedDescription)" }
    }
}
