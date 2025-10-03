import Foundation

/// Cleans raw partial/final transcriptions (remove fillers, fix casing, punctuation).
enum TranscriptionPostProcessor {
    static func clean(_ raw: String) -> String {
        var text = raw
        
        // Basic filler removal (heuristic)
        let fillers = ["um ", "uh ", "erm ", "hmm ", "like ", "you know ", "sort of ", "kind of "]
        fillers.forEach {
            text = text.replacingOccurrences(of: " \($0)", with: " ", options: .caseInsensitive)
            text = text.replacingOccurrences(of: $0, with: "", options: .caseInsensitive)
        }
        
        // Standalone 'i'
        text = text.replacingOccurrences(of: " i ", with: " I ")
        if text.hasPrefix("i ") { text = "I " + text.dropFirst(2) }
        
        // Ensure punctuation at end
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let last = trimmed.last, !"!.?…".contains(last) {
            text = trimmed + "."
        } else {
            text = trimmed
        }
        
        // Collapse double spaces
        while text.contains("  ") { text = text.replacingOccurrences(of: "  ", with: " ") }
        
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
