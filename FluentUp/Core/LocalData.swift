import Foundation
import SwiftData
import LearningCore

@Model final class GuestProfile {
    var languageID: String
    var dailyMinutes: Int
    var appearance: String

    init(language: Language, dailyMinutes: Int) {
        languageID = language.id
        self.dailyMinutes = dailyMinutes
        appearance = "System"
    }

    var language: Language { Language(rawValue: languageID) ?? .english }
}

@Model final class LanguagePlan {
    @Attribute(.unique) var languageID: String
    var levelID: String
    var goalIDs: [String]

    init(language: Language, level: Level = .a1, goals: Set<Goal> = [.conversation]) {
        languageID = language.id
        levelID = level.id
        goalIDs = goals.map(\.id).sorted()
    }

    var level: Level { Level(rawValue: levelID) ?? .a1 }
}

@Model final class LessonAttempt {
    var languageID: String
    var lessonID: String
    var finishedAt: Date
    var seconds: Int
    var correctCount: Int
    var missedIDs: [String]

    init(language: Language, lesson: Lesson, seconds: Int, missedIDs: [String]) {
        languageID = language.id
        lessonID = lesson.id
        finishedAt = .now
        self.seconds = seconds
        correctCount = lesson.exercises.count - missedIDs.count
        self.missedIDs = missedIDs
    }

    var activity: StudyActivity { .init(date: finishedAt, seconds: seconds) }
}

@MainActor
func saveChanges(_ context: ModelContext, onFailure: () -> Void) -> Bool {
    do {
        try context.save()
        return true
    } catch {
        context.rollback()
        onFailure()
        return false
    }
}

#if DEBUG
enum UITestData {
    static let identifier = ProcessInfo.processInfo.environment["FLUENTUP_UI_TEST_STORE"]
        .flatMap(UUID.init(uuidString:))
}
#endif

extension ModelContainer {
    static func fluentUp() throws -> ModelContainer {
        let schema = Schema([GuestProfile.self, LanguagePlan.self, LessonAttempt.self, StudyReview.self,
                             MissionRecord.self, VocabularyPerformance.self, SpeakingSession.self, ConversationStudioRecord.self, DailyLearningRecord.self])
        #if DEBUG
        if let testID = UITestData.identifier {
            let url = FileManager.default.temporaryDirectory.appending(path: "FluentUp-\(testID).store")
            let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            return try ModelContainer(for: schema, configurations: configuration)
        }
        #endif
        return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, cloudKitDatabase: .none))
    }
}

@Model final class StudyReview {
    @Attribute(.unique) var key: String
    var stage: Int
    var due: Date
    var reviewedAt: Date

    init(key: String, now: Date) {
        self.key = key
        stage = 0
        due = now
        reviewedAt = now
    }

    func rate(remembered: Bool, now: Date) {
        let next = ReviewSchedule.next(stage: stage, remembered: remembered, now: now)
        stage = next.stage
        due = next.due
        reviewedAt = now
    }
}

@MainActor
func recordReview(key: String, remembered: Bool, in context: ModelContext, now: Date = .now) throws {
    let predicate = #Predicate<StudyReview> { $0.key == key }
    let existing = try context.fetch(FetchDescriptor(predicate: predicate)).first
    let review = existing ?? StudyReview(key: key, now: now)
    if existing == nil { context.insert(review) }
    review.rate(remembered: remembered, now: now)
}

extension LessonAttempt {
    func xp(for lesson: Lesson) -> Int {
        LessonXP.points(correctCount: correctCount, exerciseCount: lesson.exercises.count)
    }
}

func bestLessonXP(for language: Language, attempts: [LessonAttempt]) -> [String: Int] {
    let lessons = Dictionary(uniqueKeysWithValues: language.lessons.map { ($0.id, $0) })
    return LessonXP.bestByLesson(attempts.compactMap { attempt in
        guard attempt.languageID == language.id, let lesson = lessons[attempt.lessonID] else { return nil }
        return (attempt.lessonID, attempt.xp(for: lesson))
    })
}

func dueMistakes(for language: Language, attempts: [LessonAttempt], reviews: [StudyReview],
                 now: Date) -> [(Lesson, [Exercise])] {
    let schedule = Dictionary(uniqueKeysWithValues: reviews.map { ($0.key, $0) })
    let latest = attempts.filter { $0.languageID == language.id }
        .sorted { $0.finishedAt > $1.finishedAt }
        .reduce(into: [String: LessonAttempt]()) { result, attempt in
            if result[attempt.lessonID] == nil { result[attempt.lessonID] = attempt }
        }
    return language.lessons.compactMap { lesson in
        guard let attempt = latest[lesson.id] else { return nil }
        let due = lesson.exercises.filter { exercise in
            guard attempt.missedIDs.contains(exercise.id) else { return false }
            guard let review = schedule["mistake/\(lesson.id)/\(exercise.id)"],
                  review.reviewedAt >= attempt.finishedAt else { return true }
            return review.due <= now
        }
        return due.isEmpty ? nil : (lesson, due)
    }
}
