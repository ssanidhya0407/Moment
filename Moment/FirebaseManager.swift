
import Foundation
import FirebaseDatabase

class FirebaseManager {
    static let shared = FirebaseManager()
    private let dbRef = Database.database().reference().child("entries")

    func saveEntry(_ entry: JournalEntry, completion: @escaping (Error?) -> Void) {
        dbRef.child(entry.id).setValue(entry.dictionary) { error, _ in
            completion(error)
        }
    }

    func fetchEntries(completion: @escaping ([JournalEntry]) -> Void) {
        dbRef.observeSingleEvent(of: .value) { snapshot in
            var entries: [JournalEntry] = []
            for child in snapshot.children {
                if let snap = child as? DataSnapshot,
                   let dict = snap.value as? [String: Any],
                   let entry = JournalEntry.fromDict(dict) {
                    entries.append(entry)
                }
            }
            completion(entries.sorted { $0.timestamp > $1.timestamp })
        }
    }

    func deleteEntry(_ entry: JournalEntry, completion: @escaping (Error?) -> Void) {
        dbRef.child(entry.id).removeValue { error, _ in
            completion(error)
        }
    }
}
