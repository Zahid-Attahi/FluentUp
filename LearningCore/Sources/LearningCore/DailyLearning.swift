import Foundation

public enum LearningSkill: String, Codable, CaseIterable, Identifiable {
    case lesson, vocabulary, pronunciation, speaking, mission, conversation

    public var id: Self { self }
    public var title: String {
        switch self {
        case .lesson: "Lessons"
        case .vocabulary: "Vocabulary"
        case .pronunciation: "Pronunciation"
        case .speaking: "Speaking"
        case .mission: "Missions"
        case .conversation: "Conversations"
        }
    }
    public var symbol: String {
        switch self {
        case .lesson: "book"
        case .vocabulary: "rectangle.on.rectangle"
        case .pronunciation: "waveform"
        case .speaking: "mic"
        case .mission: "map"
        case .conversation: "bubble.left.and.bubble.right"
        }
    }
}

public struct LearningEvent {
    public let language: Language
    public let skill: LearningSkill
    public let subject: String
    public let date: Date
    public let isPrimaryActivity: Bool

    public init(language: Language, skill: LearningSkill, subject: String, date: Date, isPrimaryActivity: Bool = true) {
        self.language = language
        self.skill = skill
        self.subject = subject
        self.date = date
        self.isPrimaryActivity = isPrimaryActivity
    }
}

public struct DailySuggestion: Identifiable, Equatable {
    public let skill: LearningSkill
    public let subject: String
    public let title: String
    public let reason: String
    public let unfinished: Bool
    public var id: LearningSkill { skill }

    public init(skill: LearningSkill, subject: String, title: String, reason: String, unfinished: Bool = false) {
        self.skill = skill
        self.subject = subject
        self.title = title
        self.reason = reason
        self.unfinished = unfinished
    }

    public static func plan(_ candidates: [Self], recent: Set<LearningSkill>, minutes: Int) -> [Self] {
        let ordered = candidates.enumerated().sorted { first, second in
            func priority(_ activity: Self) -> Int {
                if activity.unfinished { return 0 }
                if activity.skill == .vocabulary { return 1 }
                return recent.contains(activity.skill) ? 3 : 2
            }
            let a = priority(first.element), b = priority(second.element)
            return a == b ? first.offset < second.offset : a < b
        }
        var seen = Set<LearningSkill>()
        let limit = minutes <= 5 ? 3 : minutes <= 10 ? 4 : 5
        return Array(ordered.map(\.element).filter { seen.insert($0.skill).inserted }.prefix(limit))
    }
}

public struct LearningDay {
    public let key: String
    public let interval: DateInterval

    public init(date: Date, calendar: Calendar) {
        var civil = Calendar(identifier: .gregorian)
        civil.timeZone = calendar.timeZone
        let parts = civil.dateComponents([.year, .month, .day], from: date)
        key = "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
        interval = civil.dateInterval(of: .day, for: date) ?? DateInterval(start: date, duration: 0)
    }
}

public struct DailyChallenge: Codable, Equatable, Identifiable {
    public let skill: LearningSkill
    public let target: Int
    public var id: LearningSkill { skill }

    public var instruction: String {
        switch skill {
        case .lesson: "Finish a lesson"
        case .vocabulary: target == 1 ? "Review one vocabulary card" : "Review \(target) different vocabulary cards"
        case .pronunciation: "Complete a pronunciation phrase"
        case .speaking: "Save a speaking exercise"
        case .mission: "Complete a mission"
        case .conversation: "Finish a Studio conversation"
        }
    }

    public static func make(due: Int, available: Set<LearningSkill>, day: LearningDay) -> [Self] {
        var options = [LearningSkill.lesson]
        if due > 0 { options.append(.vocabulary) }
        let rotation = [.conversation, .mission, .speaking, .pronunciation] as [LearningSkill]
        let offset = (Int(day.key.split(separator: "-").last ?? "0") ?? 0) % rotation.count
        options += (Array(rotation[offset...]) + Array(rotation[..<offset])).filter { available.contains($0) }
        return options.prefix(3).map { Self(skill: $0, target: $0 == .vocabulary ? min(5, due) : 1) }
    }

    public func progress(in events: [LearningEvent], language: Language, during interval: DateInterval) -> Int {
        let matching = events.filter { $0.language == language && $0.skill == skill &&
            $0.date >= interval.start && $0.date < interval.end }
        return min(target, Set(matching.map(\.subject)).count)
    }

    public static func completed(_ previous: Set<LearningSkill>, challenges: [Self], events: [LearningEvent],
                                 language: Language, during interval: DateInterval) -> Set<LearningSkill> {
        previous.union(challenges.filter { $0.progress(in: events, language: language, during: interval) >= $0.target }.map(\.skill))
    }
}

public struct LearningWeek {
    public let days: [Date]
    public let events: [LearningEvent]
    public let activeDays: Int

    public init(events: [LearningEvent], language: Language, through now: Date, calendar: Calendar) {
        let today = calendar.startOfDay(for: now)
        days = (0..<7).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
        let start = days.first ?? today
        self.events = events.filter { $0.language == language && $0.date >= start && $0.date <= now }
        activeDays = Set(self.events.map { calendar.startOfDay(for: $0.date) }).count
    }

    public var activities: [LearningEvent] { events.filter(\.isPrimaryActivity) }

    public func count(_ skill: LearningSkill) -> Int { events.filter { $0.skill == skill }.count }
    public var mostPracticed: [LearningSkill] {
        let counts = Dictionary(grouping: events, by: \.skill).mapValues(\.count)
        guard let maxCount = counts.values.max() else { return [] }
        return LearningSkill.allCases.filter { counts[$0] == maxCount }
    }
}

public enum LearningAchievement: String, CaseIterable, Identifiable {
    case firstLesson, fiveLessons, vocabulary, speaking, conversation, mission, streak, consistency, pronunciation

    public var id: Self { self }
    public var title: String {
        switch self {
        case .firstLesson: "First Lesson"
        case .fiveLessons: "Five Lessons Completed"
        case .vocabulary: "Vocabulary Explorer"
        case .speaking: "First Speaking Session"
        case .conversation: "First Conversation"
        case .mission: "Mission Explorer"
        case .streak: "Seven-Day Learning Streak"
        case .consistency: "Consistent Learner"
        case .pronunciation: "Pronunciation Milestone"
        }
    }
    public var criteria: String {
        switch self {
        case .firstLesson: "Finish your first lesson."
        case .fiveLessons: "Finish five different lessons."
        case .vocabulary: "Review ten different vocabulary cards."
        case .speaking: "Save a speaking exercise."
        case .conversation: "Finish a Conversation Studio session."
        case .mission: "Complete a Real-Life Mission."
        case .streak: "Practice on seven consecutive calendar days."
        case .consistency: "Practice on ten different calendar days."
        case .pronunciation: "Complete five different pronunciation exercises."
        }
    }
    public var symbol: String {
        switch self {
        case .firstLesson, .fiveLessons: LearningSkill.lesson.symbol
        case .vocabulary: LearningSkill.vocabulary.symbol
        case .speaking: LearningSkill.speaking.symbol
        case .conversation: LearningSkill.conversation.symbol
        case .mission: LearningSkill.mission.symbol
        case .streak: "flame"
        case .consistency: "calendar.badge.checkmark"
        case .pronunciation: LearningSkill.pronunciation.symbol
        }
    }

    public func unlock(events: [LearningEvent], language: Language, calendar: Calendar) -> Date? {
        let history = events.filter { $0.language == language }.sorted { $0.date < $1.date }
        let rule: (LearningSkill, Int)
        switch self {
        case .firstLesson: rule = (.lesson, 1)
        case .fiveLessons: rule = (.lesson, 5)
        case .vocabulary: rule = (.vocabulary, 10)
        case .speaking: rule = (.speaking, 1)
        case .conversation: rule = (.conversation, 1)
        case .mission: rule = (.mission, 1)
        case .pronunciation: rule = (.pronunciation, 5)
        case .streak, .consistency:
            var previous: Date?
            var consecutive = 0
            var count = 0
            for event in history {
                let day = calendar.startOfDay(for: event.date)
                guard day != previous else { continue }
                consecutive = previous.flatMap { calendar.date(byAdding: .day, value: 1, to: $0) } == day ? consecutive + 1 : 1
                count += 1
                if self == .streak ? consecutive == 7 : count == 10 { return event.date }
                previous = day
            }
            return nil
        }
        var subjects = Set<String>()
        for event in history where event.skill == rule.0 {
            subjects.insert(event.subject)
            if subjects.count >= rule.1 { return event.date }
        }
        return nil
    }
}
