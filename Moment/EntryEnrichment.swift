import Foundation
import NaturalLanguage

struct EnrichedEntry {
    let cleanedText: String
    let summary: String
    let mood: String
    let keywords: [String]
    let tags: [String]
    let questions: [String]
    let actionItems: [String]
}

enum EntryEnrichment {
    
    static func enrich(text original: String) -> EnrichedEntry {
        let cleaned = TranscriptionPostProcessor.clean(original)
        let sentences = splitSentences(cleaned)
        let keywords = extractKeywords(cleaned, max: 8)
        let summary = summarize(sentences: sentences, keywords: keywords)
        let mood = detectMood(cleaned)
        let questions = sentences.filter { $0.contains("?") }
        let actions = sentences.filter { looksLikeAction($0) }
        let tags = buildTags(mood: mood, keywords: keywords, actions: actions, questions: questions)
        
        return EnrichedEntry(
            cleanedText: cleaned,
            summary: summary,
            mood: mood,
            keywords: keywords,
            tags: tags,
            questions: questions,
            actionItems: actions
        )
    }
    
    private static func splitSentences(_ text: String) -> [String] {
        text.components(separatedBy: CharacterSet(charactersIn: ".!?"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { $0.capitalizedFirst() }
    }
    
    private static func extractKeywords(_ text: String, max: Int) -> [String] {
        let tagger = NLTagger(tagSchemes: [.lexicalClass, .nameType])
        tagger.string = text
        var scores: [String: Double] = [:]
        let options: NLTagger.Options = [.omitWhitespace, .omitPunctuation, .omitOther]
        
        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .lexicalClass, options: options) { tag, range in
            let token = String(text[range]).lowercased()
            guard token.count > 2 else { return true }
            switch tag {
            case .noun?: scores[token, default: 0] += 3
            case .verb?: scores[token, default: 0] += 2
            case .adjective?: scores[token, default: 0] += 1.5
            default: scores[token, default: 0] += 0.5
            }
            return true
        }
        return scores.sorted { $0.value > $1.value }
            .map { $0.key }
            .uniqued()
            .prefix(max)
            .map { $0 }
    }
    
    private static func summarize(sentences: [String], keywords: [String]) -> String {
        guard !sentences.isEmpty else { return "" }
        if sentences.count <= 2 { return sentences.joined(separator: ". ") + "." }
        let scored = sentences.map { s -> (String, Int) in
            let c = keywords.reduce(0) { $0 + (s.lowercased().contains($1) ? 1 : 0) }
            return (s, c)
        }
        let top = scored.sorted { $0.1 > $1.1 }.prefix(2).map { $0.0 }
        return top.joined(separator: ". ") + "."
    }
    
    private static func detectMood(_ text: String) -> String {
        let lower = text.lowercased()
        let positive = ["great","happy","excited","proud","love","good","grateful","productive","relieved","amazing","win"]
        let negative = ["sad","tired","angry","frustrated","anxious","worried","bad","exhausted","overwhelmed","stressed"]
        let score = positive.reduce(0) { $0 + (lower.contains($1) ? 1 : 0) } -
                    negative.reduce(0) { $0 + (lower.contains($1) ? 1 : 0) }
        if score > 1 { return "positive" }
        if score < -1 { return "negative" }
        return "neutral"
    }
    
    private static func looksLikeAction(_ sentence: String) -> Bool {
        let first = sentence.split(separator: " ").first?.lowercased() ?? ""
        let verbs = ["finish","call","email","review","plan","fix","ship","write","prepare","schedule","organize","update","submit","clean","refactor"]
        return verbs.contains(first)
    }
    
    private static func buildTags(mood: String, keywords: [String], actions: [String], questions: [String]) -> [String] {
        var tags: Set<String> = []
        tags.insert("#mood-\(mood)")
        if !actions.isEmpty { tags.insert("#action") }
        if !questions.isEmpty { tags.insert("#question") }
        keywords.prefix(4).forEach { tags.insert("#\($0.replacingOccurrences(of: " ", with: "_"))") }
        return Array(tags)
    }
}

private extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}

private extension String {
    func capitalizedFirst() -> String {
        guard let f = first else { return self }
        return String(f).uppercased() + dropFirst()
    }
}
