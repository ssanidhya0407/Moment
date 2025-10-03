import Foundation

struct JournalEntry: Codable, Hashable, Identifiable {
    let id: String
    let timestamp: Date
    let title: String
    let content: String
    
    init(
        id: String = UUID().uuidString,
        timestamp: Date = Date(),
        title: String,
        content: String
    ) {
        self.id = id
        self.timestamp = timestamp
        self.title = title
        self.content = content
    }
    
    // MARK: - Persistence Helpers (Firebase / Dictionary)
    var dictionary: [String: Any] {
        [
            "id": id,
            "timestamp": timestamp.timeIntervalSince1970,
            "title": title,
            "content": content
        ]
    }
    
    static func fromDict(_ dict: [String: Any]) -> JournalEntry? {
        guard
            let id = dict["id"] as? String,
            let ts = dict["timestamp"] as? Double,
            let title = dict["title"] as? String,
            let content = dict["content"] as? String
        else { return nil }
        return JournalEntry(
            id: id,
            timestamp: Date(timeIntervalSince1970: ts),
            title: title,
            content: content
        )
    }
    
    // MARK: - Presentation Convenience
    
    /// Short relative time (e.g. “2h ago”) for timeline cells.
    var relativeTime: String {
        timestamp.relativeFormatted()
    }
    
    /// Longer formatted date for detail screen footer (e.g. “Friday, Oct 3 • 3:41 PM”).
    var longDateString: String {
        let df = DateFormatter()
        df.locale = .current
        df.dateFormat = "EEEE, MMM d • h:mm a"
        return df.string(from: timestamp)
    }
    
    /// First sentence or first 120 chars – optional use for previews.
    var primaryExcerpt: String {
        if let period = content.firstIndex(of: ".") {
            let firstSentence = content[..<content.index(after: period)]
            if firstSentence.count < 140 { return String(firstSentence).trimmed() }
        }
        return String(content.prefix(140)).trimmed() + (content.count > 140 ? "…" : "")
    }
}
