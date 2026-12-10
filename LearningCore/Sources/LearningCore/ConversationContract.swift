import Foundation

public enum ConversationDifficulty: String, CaseIterable, Identifiable, Codable, Sendable {
    case beginner, intermediate, advanced

    public var id: String { rawValue }
    public var title: String { rawValue.capitalized }
}

public struct ConversationOptions: Equatable, Sendable {
    public var language: String
    public var scenario: String
    public var difficulty: ConversationDifficulty
    public var feedback: Bool

    public init(language: String, scenario: String, difficulty: ConversationDifficulty = .beginner,
                feedback: Bool = false) {
        self.language = language
        self.scenario = scenario
        self.difficulty = difficulty
        self.feedback = feedback
    }
}

public struct ConversationRequest: Encodable, Sendable {
    public static let maxTextBytes = 2_400
    public static let maxContextTurns = 12

    public struct Turn: Encodable, Sendable {
        public enum Role: String, Codable, Sendable { case learner, tutor }
        public let role: Role
        public let text: String

        public init(role: Role, text: String) {
            self.role = role
            self.text = text
        }
    }

    public let requestID: UUID
    public let language: String
    public let scenario: String
    public let difficulty: ConversationDifficulty
    public let feedback: Bool
    public let turns: [Turn]

    private enum CodingKeys: String, CodingKey {
        case requestID = "request_id"
        case language, scenario, difficulty, feedback, turns
    }

    public init(requestID: UUID, options: ConversationOptions, turns: [Turn]) {
        self.requestID = requestID
        language = options.language
        scenario = options.scenario
        difficulty = options.difficulty
        feedback = options.feedback
        self.turns = turns
    }

    func validate() throws {
        guard let language = Language(rawValue: language),
              language.voiceScenarios.contains(where: { $0.id == scenario }),
              (1...Self.maxContextTurns).contains(turns.count),
              turns.last?.role == .learner,
              turns.allSatisfy({ Self.validText($0.text) }) else {
            throw ConversationServiceError.invalidRequest
        }
    }

    static func validText(_ text: String) -> Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && text.utf8.count <= maxTextBytes
    }
}

public struct ConversationFeedback: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable { case grammar, vocabulary, explanation }
    public let kind: Kind
    public let text: String

    public init(kind: Kind, text: String) {
        self.kind = kind
        self.text = text
    }

    public var title: String {
        switch kind {
        case .grammar: "Grammar correction"
        case .vocabulary: "Vocabulary suggestion"
        case .explanation: "Explanation"
        }
    }
}

public struct ConversationReply: Decodable, Sendable {
    public let requestID: UUID
    public let text: String
    public let feedback: [ConversationFeedback]

    private enum CodingKeys: String, CodingKey {
        case requestID = "request_id"
        case text, feedback
    }

    public init(requestID: UUID, text: String, feedback: [ConversationFeedback] = []) {
        self.requestID = requestID
        self.text = text
        self.feedback = feedback
    }

    func validated(for request: ConversationRequest) throws -> Self {
        guard requestID == request.requestID,
              ConversationRequest.validText(text),
              feedback.count <= 6,
              feedback.allSatisfy({ ConversationRequest.validText($0.text) }) else {
            throw ConversationServiceError.invalidResponse
        }
        return Self(requestID: requestID, text: text.trimmingCharacters(in: .whitespacesAndNewlines),
                    feedback: request.feedback ? feedback : [])
    }
}

public enum ConversationServiceError: Error, Equatable, Sendable {
    case unavailable, invalidConfiguration, invalidRequest, authenticationRequired, forbidden
    case rateLimited, offline, timedOut, invalidResponse, serverError

    public var message: String {
        switch self {
        case .unavailable, .invalidConfiguration: "The live tutor is unavailable. Scripted practice is available offline."
        case .invalidRequest: "The response is empty, too long, or uses an unavailable scenario."
        case .authenticationRequired: "Sign in again to use the live tutor."
        case .forbidden: "Your account cannot use the live tutor right now."
        case .rateLimited: "You’ve reached a conversation limit. Try again later."
        case .offline: "The tutor connection dropped. Check your connection and try again."
        case .timedOut: "The tutor took too long to respond. Try again."
        case .invalidResponse: "The tutor returned an unreadable response. Try again."
        case .serverError: "The tutor couldn’t respond. Try again later."
        }
    }

    public var canRetry: Bool {
        switch self {
        case .offline, .timedOut, .rateLimited, .invalidResponse, .serverError: true
        default: false
        }
    }
}

public protocol ConversationService: Sendable {
    var isAvailable: Bool { get }
    func reply(to request: ConversationRequest) async throws -> ConversationReply
}

public struct UnconfiguredConversationService: ConversationService {
    public let isAvailable = false

    public init() {}

    public func reply(to request: ConversationRequest) async throws -> ConversationReply {
        throw ConversationServiceError.unavailable
    }
}
