import Foundation

public struct Mission: Identifiable, Hashable {
    public let slug: String
    public let language: Language
    public let title: String
    public let symbol: String
    public let level: Level
    public let objective: String
    public let introduction: String
    public let vocabulary: [Word]
    public let character: String
    public let opening: String
    public let routes: [Route]
    public let openerCorrection: Option
    public let challenge: Turn

    public var id: String { "\(language.id)/\(slug)" }
    public static let reward = 40

    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
    public func hash(into hasher: inout Hasher) { hasher.combine(id) }

    public struct Word: Identifiable {
        public let term: String
        public let meaning: String
        public var id: String { term }
    }

    public struct Route {
        public let response: Option
        public let followUp: Turn
    }

    public struct Turn {
        public let prompt: String
        public let options: [Option]
    }

    public struct Option: Identifiable {
        public let id: String
        public let text: String
        public let explanation: String
        public let accepts: Bool
    }

    public func options(for progress: MissionProgress) -> [Option] {
        turn(for: progress)?.options ?? []
    }

    public func turn(for progress: MissionProgress) -> Turn? {
        switch progress.step {
        case .preparation, .completed: nil
        case .opening: Turn(prompt: opening, options: routes.map(\.response) + [openerCorrection])
        case .followUp: progress.route.flatMap { index in routes.indices.contains(index) ? routes[index].followUp : nil }
        case .challenge: challenge
        }
    }
}

public struct MissionProgress: Codable, Equatable {
    public enum Step: String, Codable { case preparation, opening, followUp, challenge, completed }

    public private(set) var step: Step = .preparation
    public private(set) var route: Int?
    public private(set) var corrections = 0

    public init() {}

    public func isValid(for mission: Mission) -> Bool {
        switch step {
        case .preparation, .opening: route == nil
        case .followUp, .challenge, .completed: route.map { mission.routes.indices.contains($0) } ?? false
        }
    }

    public mutating func begin() {
        guard step == .preparation else { return }
        step = .opening
    }

    @discardableResult
    public mutating func respond(_ optionID: String, in mission: Mission) -> Mission.Option? {
        let options = mission.options(for: self)
        guard let option = options.first(where: { $0.id == optionID }) else { return nil }
        guard option.accepts else {
            corrections += 1
            return option
        }
        switch step {
        case .opening:
            route = mission.routes.firstIndex { $0.response.id == optionID }
            guard route != nil else { return nil }
            step = .followUp
        case .followUp: step = .challenge
        case .challenge: step = .completed
        case .preparation, .completed: return nil
        }
        return option
    }

    public var completedTurns: Int {
        switch step {
        case .preparation, .opening: 0
        case .followUp: 1
        case .challenge: 2
        case .completed: 3
        }
    }

    public var reward: Int { step == .completed ? Mission.reward : 0 }
}

public enum NextActivity: Equatable {
    case resumeMission(String)
    case reviewVocabulary(Int)
    case reviewMistakes(Int)
    case lesson(String)
    case mission(String)

    public static func recommend(resume: String?, dueWords: Int, difficultWords: Int, mistakes: Int,
                                 lesson: String?, mission: String?, studiedToday: Bool) -> Self? {
        if let resume { return .resumeMission(resume) }
        if difficultWords > 0 { return .reviewVocabulary(difficultWords) }
        if mistakes > 0 { return .reviewMistakes(mistakes) }
        if dueWords > 0 { return .reviewVocabulary(dueWords) }
        if studiedToday, let mission { return .mission(mission) }
        if let lesson { return .lesson(lesson) }
        return mission.map(Self.mission)
    }
}

public enum VocabularyRecall {
    public static func accepts(_ answer: String, expected: String) -> Bool {
        let normalizedAnswer = phraseWords(answer)
        return !normalizedAnswer.isEmpty && normalizedAnswer == phraseWords(expected)
    }
}
