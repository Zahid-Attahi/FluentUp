import Foundation

public struct StudioScenario: Identifiable {
    public let slug: String
    public let language: Language
    public let title: String
    public let partner: String
    public let icon: String
    public let vocabulary: [String]
    public let rounds: [Round]
    public var id: String { "\(language.id)/\(slug)" }

    public struct Round {
        public let prompts: [String]
        public let intents: [Intent]
        public let correction: Correction?
    }

    public struct Intent: Identifiable {
        public let id: String
        public let sample: String
        public let patterns: [String]
        public let reply: String

        public init(id: String, sample: String, patterns: [String], reply: String) {
            self.id = id
            self.sample = sample
            self.patterns = patterns
            self.reply = reply
        }
    }

    public struct Correction {
        public let original: String
        public let improvement: String
        public let explanation: String
        public let example: String
    }

    public func prompt(at index: Int, difficulty: ConversationDifficulty) -> String? {
        guard rounds.indices.contains(index) else { return nil }
        let level = ConversationDifficulty.allCases.firstIndex(of: difficulty) ?? 0
        return rounds[index].prompts[level]
    }
}

public enum StudioDecision {
    case supported(StudioScenario.Intent)
    case correction(StudioScenario.Correction)
    case clarify
}

/// The Studio defaults to the local provider. An optional remote provider can implement this contract
/// while the view retains control of cancellation, persistence and explicit submission.
@MainActor
public protocol StudioPartnerProvider {
    func respond(to text: String, progress: StudioProgress, scenario: StudioScenario) async throws -> StudioDecision
}

public struct OfflineStudioPartner: StudioPartnerProvider {
    public nonisolated init() {}

    public func respond(to text: String, progress: StudioProgress, scenario: StudioScenario) async throws -> StudioDecision {
        guard progress.scenarioID == scenario.id, !progress.paused, scenario.rounds.indices.contains(progress.turns.count)
        else { return .clarify }
        return StudioIntentEngine.evaluate(text, round: scenario.rounds[progress.turns.count], language: scenario.language)
    }
}

public enum StudioIntentEngine {
    public static func evaluate(_ input: String, round: StudioScenario.Round, language: Language) -> StudioDecision {
        let words = SpeakingText.words(input, language: language)
        guard !words.isEmpty, ConversationRequest.validText(input) else { return .clarify }
        if let correction = round.correction, words == SpeakingText.words(correction.original, language: language) {
            return .correction(correction)
        }
        let matches = round.intents.filter { intent in
            let sample = SpeakingText.words(intent.sample, language: language)
            if words == sample { return true }
            // Reject uncertain polarity and mixed intents rather than treating a keyword as assent.
            let negation: Set<String> = language == .spanish
                ? ["no", "nunca", "tampoco", "ni", "sin"] : ["no", "not", "never", "neither", "without"]
            guard negation.isDisjoint(with: words), words.last != "maybe", !words.contains("quizas") else { return false }
            return intent.patterns.contains { contains(SpeakingText.words($0, language: language), in: words) }
        }
        guard matches.count == 1, let match = matches.first else { return .clarify }
        return .supported(match)
    }

    private static func contains(_ phrase: [String], in words: [String]) -> Bool {
        guard !phrase.isEmpty, phrase.count <= words.count else { return false }
        return (0...(words.count - phrase.count)).contains {
            words[$0..<($0 + phrase.count)].elementsEqual(phrase)
        }
    }
}

public struct StudioProgress: Codable, Equatable {
    public struct Turn: Codable, Equatable, Identifiable {
        public let id: UUID
        public let prompt: String
        public let response: String
        public let reply: String
        public let intentID: String
    }

    public let scenarioID: String
    public let difficulty: ConversationDifficulty
    public private(set) var turns: [Turn] = []
    public private(set) var paused = false

    public init(scenario: StudioScenario, difficulty: ConversationDifficulty) {
        scenarioID = scenario.id
        self.difficulty = difficulty
    }

    public func isComplete(in scenario: StudioScenario) -> Bool { turns.count == scenario.rounds.count }

    public mutating func setPaused(_ value: Bool) { paused = value }

    @discardableResult
    public mutating func submit(_ text: String, in scenario: StudioScenario) -> StudioDecision {
        guard scenario.rounds.indices.contains(turns.count) else { return .clarify }
        let decision = StudioIntentEngine.evaluate(text, round: scenario.rounds[turns.count], language: scenario.language)
        return apply(decision, to: text, in: scenario)
    }

    @discardableResult
    public mutating func apply(_ decision: StudioDecision, to text: String, in scenario: StudioScenario) -> StudioDecision {
        let response = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard scenarioID == scenario.id, !paused, ConversationRequest.validText(response),
              let prompt = scenario.prompt(at: turns.count, difficulty: difficulty) else { return .clarify }
        if case .supported(let intent) = decision {
            let reply = contextualReply(intent, in: scenario)
            turns.append(.init(id: UUID(), prompt: prompt, response: response, reply: reply, intentID: intent.id))
        }
        return decision
    }

    private func contextualReply(_ intent: StudioScenario.Intent, in scenario: StudioScenario) -> String {
        guard let opening = turns.last?.intentID else { return intent.reply }
        return switch (scenario.language, scenario.slug, opening, intent.id) {
        case (.english, "food", "intent-0", "intent-0"): "I’ll bring the soup to your table."
        case (.english, "food", "intent-0", "intent-1"): "I’ll put a lid on the soup and pack it for you."
        case (.english, "food", "intent-1", "intent-0"): "I’ll bring the sandwich and salad to your table."
        case (.english, "food", "intent-1", "intent-1"): "I’ll pack the sandwich and salad in a bag."
        case (.spanish, "food", "intent-0", "intent-0"): "Le llevo la sopa a su mesa."
        case (.spanish, "food", "intent-0", "intent-1"): "Le pongo una tapa a la sopa y se la preparo para llevar."
        case (.spanish, "food", "intent-1", "intent-0"): "Le llevo el sándwich y la ensalada a su mesa."
        case (.spanish, "food", "intent-1", "intent-1"): "Le empaco el sándwich y la ensalada en una bolsa."
        case (.english, "shopping", "intent-0", "intent-0"): "Here’s the small. The fitting rooms are at the back."
        case (.spanish, "shopping", "intent-0", "intent-0"): "Aquí tiene la talla chica. Los probadores están al fondo."
        default: intent.reply
        }
    }
}
