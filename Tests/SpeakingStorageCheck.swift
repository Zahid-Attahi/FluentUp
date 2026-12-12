import Foundation
import LearningCore
import SwiftData

@main struct SpeakingStorageCheck {
    @MainActor static func main() throws {
        guard let mode = CommandLine.arguments.dropFirst().first, let testID = UITestData.identifier else {
            fatalError("Run through Tests/check-speaking-storage.sh with an isolated store ID.")
        }
        if ["seed", "seed-conversations", "seed-daily"].contains(mode) {
            try seedStore(testID: testID, withSpeaking: mode != "seed", withConversations: mode == "seed-daily")
            return
        }

        let container = try ModelContainer.fluentUp()
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        try assertExistingProgress(in: context)

        switch mode {
        case "write":
            let english = SpeakingCatalog.prompts(for: .english, kind: .challenge)[0]
            let spanish = SpeakingCatalog.prompts(for: .spanish, kind: .shadowing)[0]
            let id = UUID()
            let repeated = SpeakingOutcome(takeCount: 3, reviewedWordDifferences: true)!
            try SpeakingSession.save(id: id, prompt: english, outcome: repeated, in: context)
            try SpeakingSession.save(id: id, prompt: english, outcome: repeated, in: context)
            let practiced = SpeakingOutcome(takeCount: 1, reviewedWordDifferences: false)!
            try SpeakingSession.save(id: UUID(), prompt: spanish, outcome: practiced, in: context)
        case "delete":
            let sessions = try context.fetch(FetchDescriptor<SpeakingSession>())
            precondition(sessions.count == 2)
            let english = sessions.first { $0.languageID == "english" }
            precondition(english?.retries == 2 && english?.needsFollowUp == true && english?.kind == "challenge")
            let spanish = sessions.first { $0.languageID == "spanish" }
            precondition(spanish?.retries == 0 && spanish?.needsFollowUp == false)
            try SpeakingSession.delete(for: .english, in: context)
        case "verify":
            let sessions = try context.fetch(FetchDescriptor<SpeakingSession>())
            precondition(sessions.count == 1 && sessions[0].languageID == "spanish")
            print("Phase 9 migration, speaking relaunch, idempotence, and language-scoped deletion passed.")
        case "write-conversations":
            let prior = try context.fetch(FetchDescriptor<SpeakingSession>())
            precondition(prior.count == 1 && prior[0].languageID == "english")
            for language in [Language.english, .spanish] {
                let scenario = StudioCatalog.scenarios(for: language)[0]
                let record = try ConversationStudioRecord(scenario: scenario, difficulty: .intermediate)
                context.insert(record)
                var progress = StudioProgress(scenario: scenario, difficulty: .intermediate)
                _ = progress.submit(scenario.rounds[0].intents[0].sample, in: scenario)
                progress.setPaused(true)
                try record.checkpoint(progress, for: scenario, in: context)
            }
        case "delete-conversations":
            let saved = try context.fetch(FetchDescriptor<ConversationStudioRecord>())
            precondition(saved.count == 2)
            precondition(saved.allSatisfy { $0.progress?.turns.count == 1 && $0.progress?.paused == true })
            precondition(saved.allSatisfy { $0.progress?.difficulty == .intermediate && !$0.vocabulary.isEmpty })
            try ConversationStudioRecord.delete(for: .english, in: context)
        case "verify-conversations":
            let saved = try context.fetch(FetchDescriptor<ConversationStudioRecord>())
            let speaking = try context.fetch(FetchDescriptor<SpeakingSession>())
            precondition(saved.count == 1 && saved[0].languageID == "spanish")
            precondition(speaking.count == 1 && speaking[0].languageID == "english")
            print("Phase 10 migration, paused conversation restoration, and language-scoped deletion passed.")
        case "write-daily":
            let today = LearningDay(date: .now, calendar: .current)
            let saved = try context.fetch(FetchDescriptor<ConversationStudioRecord>())
            precondition(saved.count == 1 && saved[0].progress?.turns.count == 1)
            let choices = DailyChallenge.make(due: 5, available: [.speaking, .conversation], day: today)
            let lesson = Language.english.lessons[0]
            let event = LearningEvent(language: .english, skill: .lesson, subject: lesson.id, date: .now)
            for language in [Language.english, .spanish] {
                try DailyLearningRecord.update(day: today, language: language, choices: choices, events: [event], in: context)
            }
            try DailyLearningRecord.update(day: today, language: .english, choices: [], events: [event, event], in: context)
        case "verify-daily":
            let records = try context.fetch(FetchDescriptor<DailyLearningRecord>())
            precondition(records.count == 2 && records.allSatisfy { $0.challenges.count == 3 })
            precondition(records.first { $0.key.hasPrefix("english/") }?.completed == [.lesson])
            precondition(records.first { $0.key.hasPrefix("spanish/") }?.completed.isEmpty == true)
            let saved = try context.fetch(FetchDescriptor<ConversationStudioRecord>())
            precondition(saved.count == 1 && saved[0].progress?.turns.count == 1)
            print("Phase 11 migration and stable, language-scoped daily challenge relaunch checks passed.")
        case "verify-calendar-rollover":
            var eastern = Calendar(identifier: .gregorian)
            eastern.timeZone = TimeZone(identifier: "America/New_York")!
            var western = eastern
            western.timeZone = TimeZone(identifier: "America/Los_Angeles")!
            let noon = eastern.date(from: DateComponents(year: 2026, month: 11, day: 1, hour: 12))!
            let day = LearningDay(date: noon, calendar: eastern)
            let sameDate = LearningDay(date: noon, calendar: western)
            let tomorrow = LearningDay(date: day.interval.end, calendar: eastern)
            precondition(day.key == sameDate.key && day.interval.duration == 25 * 3_600 && day.key != tomorrow.key)
            let choices = DailyChallenge.make(due: 5, available: [.speaking, .conversation], day: day)
            let event = LearningEvent(language: .english, skill: .lesson, subject: "first", date: noon)
            try DailyLearningRecord.update(day: day, language: .english, choices: choices, events: [event], in: context)
            try DailyLearningRecord.update(day: sameDate, language: .english, choices: [], events: [], in: context)
            try DailyLearningRecord.update(day: tomorrow, language: .english, choices: choices, events: [event], in: context)
            let records = try context.fetch(FetchDescriptor<DailyLearningRecord>())
            let original = records.first { $0.key == DailyLearningRecord.key(for: day, language: .english) }
            let newDay = records.first { $0.key == DailyLearningRecord.key(for: tomorrow, language: .english) }
            precondition(original?.interval == day.interval && original?.challenges == choices && original?.completed == [.lesson])
            precondition(newDay?.completed.isEmpty == true)
            print("Daily snapshots retained the original challenge across timezone changes and reset at the next local day.")
        default:
            fatalError("Unexpected test operation: \(mode)")
        }
    }

    @MainActor private static func seedStore(testID: UUID, withSpeaking: Bool, withConversations: Bool) throws {
        var models: [any PersistentModel.Type] = [GuestProfile.self, LanguagePlan.self, LessonAttempt.self,
                                                  StudyReview.self, MissionRecord.self, VocabularyPerformance.self]
        if withSpeaking { models.append(SpeakingSession.self) }
        if withConversations { models.append(ConversationStudioRecord.self) }
        let schema = Schema(models)
        let url = FileManager.default.temporaryDirectory.appending(path: "FluentUp-\(testID).store")
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: configuration)
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let language = Language.english
        let lesson = language.lessons[0]
        context.insert(GuestProfile(language: language, dailyMinutes: 5))
        context.insert(LanguagePlan(language: language))
        context.insert(LessonAttempt(language: language, lesson: lesson, seconds: 60, missedIDs: []))
        try context.save()
        try saveVocabularyReview(card: language.flashcards[0], language: language, remembered: true, in: context)
        let legacyVocabulary = try context.fetch(FetchDescriptor<VocabularyPerformance>()).first!
        legacyVocabulary.reviewDays = [Calendar.current.startOfDay(for: legacyVocabulary.lastReviewed)]
        try context.save()

        if withConversations {
            let scenario = StudioCatalog.scenarios(for: language)[0]
            let record = try ConversationStudioRecord(scenario: scenario, difficulty: .advanced)
            context.insert(record)
            var progress = StudioProgress(scenario: scenario, difficulty: .advanced)
            _ = progress.submit(scenario.rounds[0].intents[0].sample, in: scenario)
            try record.checkpoint(progress, for: scenario, in: context)
        }

        let mission = MissionCatalog.missions(for: language)[0]
        var progress = MissionProgress()
        let initial = progress
        progress.begin()
        try MissionRecord.checkpoint(progress, replacing: initial, for: mission, in: context)
        for option in ["route-0", "continue", "continue"] {
            let previous = progress
            precondition(progress.respond(option, in: mission)?.accepts == true)
            try MissionRecord.checkpoint(progress, replacing: previous, for: mission, in: context)
        }
        if withSpeaking {
            let prompt = SpeakingCatalog.prompts(for: .english, kind: .shadowing)[0]
            let outcome = SpeakingOutcome(takeCount: 1, reviewedWordDifferences: false)!
            try SpeakingSession.save(id: UUID(), prompt: prompt, outcome: outcome, in: context)
        }
    }

    @MainActor private static func assertExistingProgress(in context: ModelContext) throws {
        let profiles = try context.fetch(FetchDescriptor<GuestProfile>())
        let attempts = try context.fetch(FetchDescriptor<LessonAttempt>())
        let missions = try context.fetch(FetchDescriptor<MissionRecord>())
        let vocabulary = try context.fetch(FetchDescriptor<VocabularyPerformance>())
        let reviews = try context.fetch(FetchDescriptor<StudyReview>())
        precondition(profiles.count == 1 && profiles[0].language == .english)
        precondition(bestLessonXP(for: .english, attempts: attempts).values.reduce(0, +) == 30)
        precondition(missions.count == 1 && missions[0].reward == 40)
        precondition(vocabulary.count == 1 && vocabulary[0].correctCount == 1)
        precondition(reviews.count == 1 && reviews[0].stage == 1 && reviews[0].due > reviews[0].reviewedAt)
        precondition(vocabulary[0].reviewDays == [Calendar.current.startOfDay(for: vocabulary[0].lastReviewed)])
    }
}
