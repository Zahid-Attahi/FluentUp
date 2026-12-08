import Foundation

public struct SpeakingPrompt: Identifiable {
    public enum Kind: String, CaseIterable {
        case shadowing, pronunciation, challenge
        public var title: String {
            switch self {
            case .shadowing: "Shadowing Studio"
            case .pronunciation: "American English sounds"
            case .challenge: "Speaking challenges"
            }
        }
    }

    public let id: String
    public let language: Language
    public let kind: Kind
    public let topic: String
    public let level: Level
    public let text: String
    public let guidance: String?
    public let examples: [String]
    public let challenge: String?

    public var length: String {
        switch phraseWords(text).count {
        case ...6: "Short"
        case 7...13: "Medium"
        default: "Long"
        }
    }
}

public enum SpeakingText {
    public static func words(_ text: String, language: Language) -> [String] {
        let tokens = phraseWords(text)
        return tokens.enumerated().flatMap { index, word in
            if language == .spanish {
                // Preserve ñ and ü while allowing a recognizer to omit a written stress mark.
                return [word.replacingOccurrences(of: "á", with: "a")
                    .replacingOccurrences(of: "é", with: "e")
                    .replacingOccurrences(of: "í", with: "i")
                    .replacingOccurrences(of: "ó", with: "o")
                    .replacingOccurrences(of: "ú", with: "u")]
            }
            guard language == .english else { return [word] }
            if let expansion = contractions[word] { return expansion }
            if word.hasSuffix("'d"), index + 1 < tokens.count,
               ["like", "love", "rather", "prefer"].contains(tokens[index + 1]) {
                return [String(word.dropLast(2)), "would"]
            }
            if word.hasSuffix("n't"), word.count > 3 { return [String(word.dropLast(3)), "not"] }
            for (suffix, expanded) in [("'re", "are"), ("'ve", "have"), ("'ll", "will")] {
                if word.hasSuffix(suffix), word.count > suffix.count {
                    return [String(word.dropLast(suffix.count)), expanded]
                }
            }
            return [word]
        }
    }

    public static func comparison(expected: String, heard: String, language: Language) -> PhraseComparison? {
        let target = words(expected, language: language)
        let transcript = words(heard, language: language)
        guard !target.isEmpty, !transcript.isEmpty else { return nil }
        return PhraseComparison(expectedWords: target, heardWords: transcript)
    }

    private static let contractions: [String: [String]] = [
        "can't": ["can", "not"], "cannot": ["can", "not"], "won't": ["will", "not"],
        "i'm": ["i", "am"], "it's": ["it", "is"], "that's": ["that", "is"],
        "what's": ["what", "is"], "here's": ["here", "is"], "there's": ["there", "is"],
        "he's": ["he", "is"], "she's": ["she", "is"], "let's": ["let", "us"]
    ]
}

public struct SpeakingOutcome: Equatable {
    public let retries: Int
    public let reviewedWordDifferences: Bool

    public init?(takeCount: Int, reviewedWordDifferences: Bool) {
        guard takeCount > 0 else { return nil }
        retries = takeCount - 1
        self.reviewedWordDifferences = reviewedWordDifferences
    }

    public var needsFollowUp: Bool { retries > 0 || reviewedWordDifferences }
}

public struct SpeakingActivity {
    public let language: Language
    public let promptID: String
    public let date: Date
    public let needsFollowUp: Bool

    public init(language: Language, promptID: String, date: Date, needsFollowUp: Bool) {
        self.language = language
        self.promptID = promptID
        self.date = date
        self.needsFollowUp = needsFollowUp
    }
}

public enum SpeakingRecommendation {
    public static func next(language: Language, prompts: [SpeakingPrompt], history: [SpeakingActivity]) -> SpeakingPrompt? {
        let available = prompts.filter { $0.language == language }
        let availableIDs = Set(available.map(\.id))
        let latest = history.filter { $0.language == language && availableIDs.contains($0.promptID) }
            .sorted { $0.date > $1.date }
        var seen = Set<String>()
        let distinct = latest.filter { seen.insert($0.promptID).inserted }
        let id = distinct.first(where: \.needsFollowUp)?.promptID
        return available.first { $0.id == id }
            ?? available.first { !seen.contains($0.id) }
            ?? available.first { $0.id == distinct.first?.promptID }
    }
}
