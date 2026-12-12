import Foundation
import SwiftData
import LearningCore

@Model final class DailyLearningRecord {
    @Attribute(.unique) var key: String
    var startsAt: Date
    var endsAt: Date
    var challengeData: Data
    var completedIDs: [String]

    static func key(for day: LearningDay, language: Language) -> String { "\(language.id)/\(day.key)" }

    init(day: LearningDay, language: Language, challenges: [DailyChallenge]) throws {
        key = Self.key(for: day, language: language)
        startsAt = day.interval.start
        endsAt = day.interval.end
        challengeData = try JSONEncoder().encode(challenges)
        completedIDs = []
    }

    var interval: DateInterval { DateInterval(start: startsAt, end: endsAt) }
    var challenges: [DailyChallenge] { (try? JSONDecoder().decode([DailyChallenge].self, from: challengeData)) ?? [] }
    var completed: Set<LearningSkill> { Set(completedIDs.compactMap(LearningSkill.init(rawValue:))) }

    @MainActor static func update(day: LearningDay, language: Language, choices: [DailyChallenge],
                                 events: [LearningEvent], in context: ModelContext) throws {
        let key = key(for: day, language: language)
        let descriptor = FetchDescriptor<DailyLearningRecord>(predicate: #Predicate { $0.key == key })
        let existing = try context.fetch(descriptor).first
        let record = try existing ?? DailyLearningRecord(day: day, language: language, challenges: choices)
        let complete = DailyChallenge.completed(record.completed, challenges: record.challenges,
                                                events: events, language: language, during: record.interval)
        guard existing == nil || complete != record.completed else { return }
        if existing == nil { context.insert(record) }
        record.storeCompletion(complete)
        do { try context.save() } catch { context.rollback(); throw error }
    }

    func storeCompletion(_ skills: Set<LearningSkill>) {
        completedIDs = skills.map(\.rawValue).sorted()
    }
}
