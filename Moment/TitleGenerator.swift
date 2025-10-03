import Foundation
import NaturalLanguage

/// TitleGenerator
/// - Synchronous generateTitle(...) keeps the high-quality heuristic for immediate use.
/// - Asynchronous generateTitleAsync(...) tries ML providers (CoreML placeholder, then Remote if configured)
///   with a deadline; falls back to heuristic if ML isn't available or times out.
///
/// Remote ML:
/// - Add Info.plist keys (optional):
///   - TitleAPIEndpoint (String): e.g., https://your-api.example.com/generate-title
///   - TitleAPIToken   (String): optional Bearer token
///
/// Expected remote response:
///   POST { "text": "..." }  ->  200 { "title": "..." }
enum TitleGenerator {
    // MARK: Public APIs
    
    /// Synchronous, high-quality heuristic (no network).
    static func generateTitle(from raw: String, timestamp: Date = Date()) -> String {
        Heuristic.generate(from: raw, timestamp: timestamp)
    }
    
    /// Asynchronous, ML-first with deadline and fallback.
    /// - timeout: total time allowed before falling back to heuristic (default 1.2s).
    static func generateTitleAsync(from raw: String,
                                   timestamp: Date = Date(),
                                   timeout: TimeInterval = 1.2,
                                   completion: @escaping (String) -> Void) {
        let trimmed = raw.replacingOccurrences(of: "\n", with: " ")
                          .trimmingCharacters(in: .whitespacesAndNewlines)
        // Heuristic fallback computed immediately
        let heuristic = Heuristic.generate(from: trimmed, timestamp: timestamp)
        guard !trimmed.isEmpty else {
            completion(heuristic)
            return
        }
        
        // Attempt ML providers with deadline; use best result that arrives in time.
        TitleML.generatePreferML(text: trimmed, deadline: timeout) { mlTitle in
            let candidate = chooseBestTitle(primary: mlTitle, fallback: heuristic)
            completion(candidate)
        }
    }
    
    private static func chooseBestTitle(primary: String?, fallback: String) -> String {
        guard let t = primary?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else {
            return fallback
        }
        // Plausibility: 2–12 words; avoids shouting; not too long/short.
        let words = t.split(whereSeparator: \.isWhitespace)
        if words.count >= 2, words.count <= 12, t.count <= 64 {
            return stylistic(t) // normalize capitalization even for ML outputs
        }
        return fallback
    }
}

// MARK: - Heuristic Composer (improved)
private enum Heuristic {
    static func generate(from raw: String, timestamp: Date) -> String {
        let base = raw
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: #"["“”]"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !base.isEmpty else { return fallbackTitle(for: timestamp) }
        
        let sentences = splitIntoSentences(base)
        let primary = sentences.first ?? base
        let secondary = sentences.count > 1 ? sentences[1] : ""
        
        // 1) Event + Cause phrase
        if let event = detectEventNoun(in: base),
           let (connector, cause) = detectCausePhrase(primary: primary, secondary: secondary) {
            let causeGerund = gerundTitle(from: cause)
            if !causeGerund.isEmpty {
                return stylistic("\(event) \(connector) \(causeGerund)")
            }
        }
        // 2) Event alone
        if let eventOnly = detectEventNoun(in: primary) {
            return stylistic(eventOnly)
        }
        // 3) Readable sentence fragment
        let fragment = firstSentenceFragment(in: base)
        if fragment.count >= 8 {
            return stylistic(truncate(fragment, limit: 52))
        }
        // 4) Keyword fallback
        let keywords = extractKeywords(from: base)
        if !keywords.isEmpty {
            return stylistic(keywords.prefix(6).joined(separator: " "))
        }
        return fallbackTitle(for: timestamp)
    }
    
    // Event mapping
    private static func detectEventNoun(in text: String) -> String? {
        let lower = text.lowercased()
        
        let breakthroughVerbs: Set<String> = [
            "cracked","fixed","solved","resolved","figured","debugged","unblocked","squashed"
        ]
        if containsAny(lower, words: breakthroughVerbs) { return "Breakthrough" }
        
        let insightVerbs: Set<String> = [
            "realized","learned","discovered","noticed","understood","found"
        ]
        if containsAny(lower, words: insightVerbs) { return "Insight" }
        
        if containsAny(lower, words: ["shipped","launched","released"]) { return "Launch" }
        if containsAny(lower, words: ["started","began","kicked off"]) { return "Getting Started" }
        if lower.contains("bug") && containsAny(lower, words: breakthroughVerbs) { return "Breakthrough" }
        return nil
    }
    
    // Cause phrase detection
    private static func detectCausePhrase(primary: String, secondary: String) -> (String, String)? {
        let lowerAll = (primary + " " + secondary).lowercased()
        if let after = slice(after: "after", in: lowerAll) { return ("After", after) }
        if let by = slice(after: "by", in: lowerAll) { return ("By", by) }
        if let from = slice(after: "from", in: lowerAll) { return ("From", from) }
        if let when = slice(after: "when", in: lowerAll) { return ("When", when) }
        if let because = slice(after: "because", in: lowerAll) { return ("Because", because) }
        
        // Behavioral cues
        if lowerAll.contains("step away") || lowerAll.contains("come back fresh") || lowerAll.contains("stepped away") {
            return ("After", "stepping back")
        }
        if lowerAll.contains("took a break") || lowerAll.contains("take a break") || lowerAll.contains("taking a break") {
            return ("After", "taking a break")
        }
        if lowerAll.contains("refactor") { return ("By", "refactoring") }
        if lowerAll.contains("asked for help") || lowerAll.contains("asking for help") {
            return ("With", "a little help")
        }
        return nil
    }
    
    private static func slice(after keyword: String, in text: String) -> String? {
        guard let range = text.range(of: "\\b\(NSRegularExpression.escapedPattern(for: keyword))\\b",
                                     options: .regularExpression) else { return nil }
        let tail = text[range.upperBound...]
        if let stop = tail.firstIndex(where: { ".!?,".contains($0) }) {
            return String(tail[..<stop]).trimmingCharacters(in: .whitespaces)
        }
        return String(tail).trimmingCharacters(in: .whitespaces)
    }
    
    private static func gerundTitle(from phrase: String) -> String {
        let trimmed = phrase
            .replacingOccurrences(of: #"^to\s+"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        let parts = trimmed.split(separator: " ").map(String.init)
        guard let first = parts.first else { return "" }
        let ingFirst = toGerund(first)
        let rest = parts.dropFirst().joined(separator: " ")
        let combined = rest.isEmpty ? ingFirst : "\(ingFirst) \(rest)"
        return stylistic(combined)
    }
    
    private static func toGerund(_ base: String) -> String {
        let w = base.lowercased()
        if w.hasSuffix("ie") { return String(w.dropLast(2)) + "ying" } // tie -> tying
        if w.hasSuffix("e"), !w.hasSuffix("ee"), !w.hasSuffix("oe") { return String(w.dropLast()) + "ing" }
        if w.hasSuffix("ing") { return w }
        return w + "ing"
    }
    
    // Keyword fallback
    private static func extractKeywords(from sentence: String) -> [String] {
        guard sentence.count > 3 else { return [] }
        let tagger = NLTagger(tagSchemes: [.lexicalClass, .nameType])
        tagger.string = sentence
        
        let options: NLTagger.Options = [.omitWhitespace, .omitPunctuation, .omitOther, .joinNames]
        var scores: [String: Double] = [:]
        
        let stop: Set<String> = [
            "i","the","a","an","and","but","or","so","of","to","for","in","on","with","was","were",
            "is","are","it","that","this","at","from","my","we","you","our","your","be","have",
            "has","had","as","by","if","into","over","under","just","really","very","then","finally"
        ]
        let nameTypes: Set<NLTag> = [.personalName, .organizationName, .placeName]
        
        tagger.enumerateTags(in: sentence.startIndex..<sentence.endIndex,
                             unit: .word,
                             scheme: .lexicalClass,
                             options: options) { lexicalTag, range in
            var token = sentence[range].lowercased()
            token = token.trimmingCharacters(in: .whitespacesAndNewlines)
            guard token.count > 1, !stop.contains(token) else { return true }
            var weight: Double = 0.6
            switch lexicalTag {
            case .noun?: weight = 3
            case .verb?: weight = 2
            case .adjective?: weight = 1.5
            case .adverb?: weight = 1.2
            default: break
            }
            let (maybeNameTag, _) = tagger.tag(at: range.lowerBound, unit: .word, scheme: .nameType)
            if let nt = maybeNameTag, nameTypes.contains(nt) { weight += 4 }
            scores[token, default: 0] += weight
            return true
        }
        
        return scores.sorted { $0.value > $1.value }.map { $0.key }.uniqued()
    }
    
    // Fragments / Formatting
    private static func splitIntoSentences(_ text: String) -> [String] {
        text
            .replacingOccurrences(of: "?!", with: ".")
            .replacingOccurrences(of: "!", with: ".")
            .split(whereSeparator: { ".?".contains($0) })
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
    private static func firstSentenceFragment(in text: String) -> String {
        if let boundary = text.firstIndex(where: { ".!?".contains($0) }) {
            let slice = text[..<boundary]
            if slice.count >= 8 { return String(slice) }
        }
        return String(text.prefix(160))
    }
    private static func truncate(_ s: String, limit: Int) -> String {
        guard s.count > limit else { return s }
        return s.prefix(limit).trimmingCharacters(in: .whitespacesAndNewlines) + "…"
    }
    private static func fallbackTitle(for date: Date) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5..<12: return "Morning Reflection"
        case 12..<17: return "Afternoon Note"
        case 17..<22: return "Evening Thoughts"
        default: return "Late Night Moment"
        }
    }
    fileprivate static func stylistic(_ raw: String) -> String {
        let small = Set(["and","or","the","for","with","a","an","of","to","in","on","from","by","after","when","because"])
        return raw
            .split(separator: " ")
            .enumerated()
            .map { idx, part -> String in
                let w = part.lowercased()
                if small.contains(w) && idx != 0 { return w }
                return w.capitalized
            }
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private static func containsAny(_ text: String, words: Set<String>) -> Bool {
        for w in words where text.contains(w) { return true }
        return false
    }
}

// MARK: - ML Providers (CoreML placeholder + Remote)
private enum TitleML {
    /// Attempts ML providers within deadline, returns first viable result.
    static func generatePreferML(text: String,
                                 deadline: TimeInterval,
                                 completion: @escaping (String?) -> Void) {
        let group = DispatchGroup()
        var result: String?
        let lock = NSLock()
        
        // Timer: enforce deadline
        var finished = false
        let deadlineTime = DispatchTime.now() + deadline
        DispatchQueue.global().asyncAfter(deadline: deadlineTime) {
            lock.lock()
            defer { lock.unlock() }
            if !finished {
                finished = true
                completion(result) // possibly nil; caller will fallback
            }
        }
        
        func resolve(_ candidate: String?) {
            lock.lock()
            defer { lock.unlock() }
            guard !finished, let t = candidate, !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            result = t
            finished = true
            completion(t)
        }
        
        // 1) CoreML local (placeholder - returns nil unless you plug in a model)
        group.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            let coreMLTitle = CoreMLTitleProvider.makeTitle(text: text)
            if let t = coreMLTitle { resolve(t) }
            group.leave()
        }
        
        // 2) Remote API (if configured)
        if let endpoint = RemoteTitleProvider.endpoint {
            group.enter()
            RemoteTitleProvider.requestTitle(text: text, endpoint: endpoint) { t in
                resolve(t)
                group.leave()
            }
        }
        
        // If nothing started (no providers), finish immediately.
        if RemoteTitleProvider.endpoint == nil {
            // Wait a tick to allow possible CoreML; otherwise will time out.
        }
        
        // Safety completion if providers all finish before deadline but no result chosen
        group.notify(queue: .global(qos: .userInitiated)) {
            // Do nothing here; deadline timer will close the loop unless a result already resolved.
        }
    }
}

// MARK: - CoreML provider (stub to be replaced with your model)
private enum CoreMLTitleProvider {
    /// If you have a seq2seq title model, load and infer here.
    /// Return nil by default (no bundled model).
    static func makeTitle(text: String) -> String? {
        // Example placeholder: return nil to skip.
        // Integrate your CoreML model here if available.
        return nil
    }
}

// MARK: - Remote provider
private enum RemoteTitleProvider {
    static var endpoint: URL? = {
        if let s = Bundle.main.object(forInfoDictionaryKey: "TitleAPIEndpoint") as? String {
            return URL(string: s)
        }
        return nil
    }()
    static var token: String? = {
        Bundle.main.object(forInfoDictionaryKey: "TitleAPIToken") as? String
    }()
    
    static func requestTitle(text: String, endpoint: URL, completion: @escaping (String?) -> Void) {
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.addValue("application/json", forHTTPHeaderField: "Content-Type")
        if let t = token, !t.isEmpty {
            req.addValue("Bearer \(t)", forHTTPHeaderField: "Authorization")
        }
        let body = ["text": text]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body, options: [])
        
        let task = URLSession.shared.dataTask(with: req) { data, resp, _ in
            guard let http = resp as? HTTPURLResponse, http.statusCode == 200, let data else {
                completion(nil); return
            }
            if let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
               let title = json["title"] as? String {
                completion(title.trimmingCharacters(in: .whitespacesAndNewlines))
            } else {
                completion(nil)
            }
        }
        task.resume()
    }
}

// MARK: - Shared stylistic cap (exposed for reuse)
fileprivate func stylistic(_ raw: String) -> String {
    Heuristic.stylistic(raw)
}

// MARK: - Helpers
private extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
