import Foundation

final class TimelineViewModel {
    private(set) var entries: [JournalEntry] = []
    var didUpdate: (() -> Void)?
    
    func fetchEntries() {
        FirebaseManager.shared.fetchEntries { [weak self] newEntries in
            guard let self else { return }
            // Sort newest first (Apple-style chronological recency)
            self.entries = newEntries.sorted { $0.timestamp > $1.timestamp }
            self.didUpdate?()
        }
    }
    
    func deleteEntry(_ entry: JournalEntry) {
        FirebaseManager.shared.deleteEntry(entry) { [weak self] _ in
            self?.fetchEntries()
        }
    }
    

    func entry(for id: JournalEntry.ID) -> JournalEntry? {
        return entries.first { $0.id == id }
    }
}
