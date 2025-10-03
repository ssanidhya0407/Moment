
import Foundation

class JournalStorageManager {
    static let shared = JournalStorageManager()
    private let key = "journal_entries"

    func saveEntry(_ entry: JournalEntry) {
        var entries = loadEntries()
        entries.append(entry)
        let data = try? JSONEncoder().encode(entries)
        UserDefaults.standard.set(data, forKey: key)
    }

    func loadEntries() -> [JournalEntry] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let entries = try? JSONDecoder().decode([JournalEntry].self, from: data) else { return [] }
        return entries
    }

    func deleteEntry(_ entry: JournalEntry) {
        var entries = loadEntries()
        entries.removeAll { $0.id == entry.id }
        let data = try? JSONEncoder().encode(entries)
        UserDefaults.standard.set(data, forKey: key)
    }
}
