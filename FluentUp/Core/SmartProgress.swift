import Foundation
import SwiftData
import LearningCore

@Model final class MissionRecord {
    @Attribute(.unique) var missionID: String
    var languageID: String
    var payload: Data
    var updatedAt: Date
    var completedAt: Date?
    var awardedXP: Int = 0

    init(mission: Mission, payload: Data, now: Date) {
        missionID = mission.id
        languageID = mission.language.id
        self.payload = payload
        updatedAt = now
    }

    var progress: MissionProgress? { try? JSONDecoder().decode(MissionProgress.self, from: payload) }
    var reward: Int { awardedXP }

    @MainActor static func checkpoint(_ progress: MissionProgress, replacing previous: MissionProgress,
                                     for mission: Mission, in context: ModelContext, now: Date = .now) throws {
        let id = mission.id
        let descriptor = FetchDescriptor<MissionRecord>(predicate: #Predicate { $0.missionID == id })
        let record = try context.fetch(descriptor).first
        guard progress.isValid(for: mission), record?.completedAt == nil,
              (record?.progress ?? MissionProgress()) == previous else { throw MissionSaveError.changed }
        let payload = try JSONEncoder().encode(progress)
        let updated = record ?? MissionRecord(mission: mission, payload: payload, now: now)
        if record == nil { context.insert(updated) }
        updated.payload = payload
        updated.updatedAt = now
        if progress.step == .completed {
            updated.completedAt = now
            updated.awardedXP = progress.reward
        }
        do { try context.save() } catch { context.rollback(); throw error }
    }

    private enum MissionSaveError: Error { case changed }
}

@Model final class VocabularyPerformance {
    @Attribute(.unique) var cardID: String
    var languageID: String
    var correctCount: Int
    var missedCount: Int
    var lastReviewed: Date
    var learnedAt: Date?
    var reviewDays: [Date]

    init(cardID: String, languageID: String, now: Date) {
        self.cardID = cardID
        self.languageID = languageID
        correctCount = 0
        missedCount = 0
        lastReviewed = now
        reviewDays = []
    }

    var isDifficult: Bool { missedCount >= 2 }
}

@MainActor
func saveVocabularyReview(card: VocabularyCard, language: Language, remembered: Bool,
                          in context: ModelContext, now: Date = .now, calendar: Calendar = .current) throws {
    let id = card.id
    let descriptor = FetchDescriptor<VocabularyPerformance>(predicate: #Predicate { $0.cardID == id })
    do {
        let existing = try context.fetch(descriptor).first
        let performance = existing ?? VocabularyPerformance(cardID: id, languageID: language.id, now: now)
        if existing == nil { context.insert(performance) }
        if remembered {
            performance.correctCount += 1
            if performance.learnedAt == nil { performance.learnedAt = now }
        } else {
            performance.missedCount += 1
        }
        performance.lastReviewed = now
        if let index = performance.reviewDays.firstIndex(where: { calendar.isDate($0, inSameDayAs: now) }) {
            performance.reviewDays[index] = now
        } else {
            performance.reviewDays.append(now)
        }
        try recordReview(key: "card/\(id)", remembered: remembered, in: context, now: now)
        try context.save()
    } catch {
        context.rollback()
        throw error
    }
}

struct VocabularyOverview {
    let due: [VocabularyCard]
    let difficult: [VocabularyCard]
    let recent: [VocabularyCard]
    let reviewedDueCount: Int
    let masteredCount: Int
    let reviewStreak: Int

    init(language: Language, reviews: [StudyReview], performance: [VocabularyPerformance],
         now: Date, calendar: Calendar) {
        let cards = language.flashcards
        let schedules = Dictionary(uniqueKeysWithValues: reviews.map { ($0.key, $0) })
        let history = Dictionary(uniqueKeysWithValues: performance.filter { $0.languageID == language.id }
            .map { ($0.cardID, $0) })
        let difficultIDs = Set(history.values.filter(\.isDifficult).map(\.cardID))
        let dueCards = cards.filter { (schedules["card/\($0.id)"]?.due ?? .distantPast) <= now }
        due = dueCards.filter { difficultIDs.contains($0.id) } + dueCards.filter { !difficultIDs.contains($0.id) }
        difficult = cards.filter { difficultIDs.contains($0.id) }
        let recentCutoff = calendar.date(byAdding: .day, value: -7, to: now) ?? now
        recent = cards.compactMap { card -> (VocabularyCard, Date)? in
            guard let learned = history[card.id]?.learnedAt, learned >= recentCutoff else { return nil }
            return (card, learned)
        }.sorted { $0.1 > $1.1 }.map(\.0)
        reviewedDueCount = due.filter { schedules["card/\($0.id)"] != nil }.count
        masteredCount = cards.filter { (schedules["card/\($0.id)"]?.stage ?? 0) >= 4 }.count
        let activity = history.values.flatMap(\.reviewDays).map { StudyActivity(date: $0, seconds: 0) }
        reviewStreak = StudyActivity.streak(activity, today: now, calendar: calendar)
    }
}
