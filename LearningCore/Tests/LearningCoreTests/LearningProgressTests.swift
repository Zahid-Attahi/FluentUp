import XCTest
@testable import LearningCore

final class LearningProgressTests: XCTestCase {
    func testBilingualUnitsPreserveStartersAndOfferAllExerciseTypes() {
        for language in Language.available {
            XCTAssertEqual(language.units.count, 20)
            XCTAssertEqual(language.lessons.count, 50)
            XCTAssertTrue(language.units.allSatisfy { $0.lessons.count >= 2 })
            let all = language.lessons.flatMap(\.exercises)
            XCTAssertTrue(all.contains { $0.kind == .choice })
            XCTAssertTrue(all.contains { $0.kind == .blank })
            XCTAssertTrue(all.contains { $0.kind == .order })
            XCTAssertTrue(all.contains { $0.kind == .match })
            XCTAssertTrue(all.contains { $0.kind == .listening })
            XCTAssertTrue(all.contains { $0.kind == .translation })
            XCTAssertTrue(all.contains { $0.kind == .speaking })
            XCTAssertTrue(language.lessons.allSatisfy { Set($0.exercises.map(\.id)).count == $0.exercises.count })
            XCTAssertEqual(Set(language.flashcards.map(\.id)).count, language.flashcards.count)
        }
        XCTAssertEqual(StarterCatalog.english.map(\.id), ["en-greetings", "en-coffee"])
        XCTAssertEqual(StarterCatalog.spanish.map(\.id), ["es-greetings", "es-cafe"])
    }

    func testCourseUnlocksNextAndKeepsLegacyCompletionsPlayable() throws {
        let lessons = Language.english.lessons
        let second = try XCTUnwrap(lessons.dropFirst().first)
        let initial = CourseProgress(lessons: lessons, completed: ["en-coffee"])
        XCTAssertEqual(initial.nextLessonID, "en-greetings")
        XCTAssertTrue(initial.isAvailable("en-coffee"))
        XCTAssertFalse(initial.isAvailable(second.id))
        let advanced = CourseProgress(lessons: lessons, completed: ["en-coffee", "en-greetings"])
        XCTAssertEqual(advanced.nextLessonID, second.id)
        XCTAssertTrue(advanced.isAvailable(second.id))
        XCTAssertTrue(advanced.isAvailable("en-greetings"))
    }

    func testExpansionAppendsCompleteAndDistinctLessons() {
        for language in Language.available {
            let originals = language.lessons.prefix(20)
            let expansion = language.lessons.dropFirst(20)
            let originalPrefix = language == .english ? "en" : "es"
            XCTAssertEqual(originals.first?.id, "\(originalPrefix)-greetings")
            XCTAssertEqual(originals.last?.id, "\(originalPrefix)-unit-listening-phrases")
            XCTAssertEqual(Set(expansion.map(\.title)).count, 30)
            XCTAssertEqual(Set(expansion.map(\.objective)).count, 30)
            let expansionExercises = expansion.flatMap(\.exercises)
            for kind: Exercise.Kind in [.choice, .blank, .order, .match, .listening, .translation, .speaking] {
                XCTAssertTrue(expansionExercises.contains { $0.kind == kind })
            }
            for lesson in expansion {
                XCTAssertGreaterThanOrEqual(lesson.exercises.count, 3)
                XCTAssertTrue(lesson.exercises.allSatisfy {
                    !$0.prompt.isEmpty && !$0.answer.isEmpty && !$0.explanation.isEmpty
                })
                for audio in lesson.exercises where audio.kind == .listening || audio.kind == .speaking {
                    XCTAssertNotNil(audio.audioText)
                }
            }
        }
    }

    func testFirstExpansionLessonUnlocksAfterLegacyPathAndMilestonesUseRealCompletions() {
        for language in Language.available {
            let completed = Set(language.lessons.prefix(20).map(\.id))
            let path = CourseProgress(lessons: language.lessons, completed: completed)
            XCTAssertEqual(path.nextLessonID, language.lessons[20].id)
            XCTAssertTrue(path.isAvailable(language.lessons[0].id))
            XCTAssertFalse(path.isAvailable(language.lessons[21].id))
            XCTAssertEqual(path.completedUnits(in: language.units), 10)
            let next = CourseProgress(lessons: language.lessons,
                                      completed: completed.union(language.lessons[20...22].map(\.id)))
            XCTAssertEqual(next.nextLessonID, language.lessons[23].id)
            XCTAssertEqual(next.completedUnits(in: language.units), 11)
        }
        let englishIDs = Set(Language.english.lessons.prefix(20).map(\.id))
        let spanish = CourseProgress(lessons: Language.spanish.lessons, completed: englishIDs)
        XCTAssertEqual(spanish.nextLessonID, "es-greetings")
        XCTAssertEqual(spanish.completedUnits(in: Language.spanish.units), 0)
    }

    func testMatchingWordOrderAndXP() throws {
        let apply = try XCTUnwrap(Language.spanish.units.first?.lessons.last)
        let match = try XCTUnwrap(apply.exercises.first { $0.kind == .match })
        let pairs = Dictionary(uniqueKeysWithValues: match.pairs.map { ($0.term, $0.meaning) })
        XCTAssertTrue(match.accepts(matches: pairs))
        XCTAssertFalse(match.accepts(matches: [:]))
        let order = try XCTUnwrap(apply.exercises.first { $0.kind == .order })
        XCTAssertTrue(order.accepts("Me llamo Elena"))
        XCTAssertFalse(order.accepts("Elena llamo Me"))
        XCTAssertEqual(LessonXP.points(correctCount: 2, exerciseCount: 4), 20)
        XCTAssertEqual(LessonXP.points(correctCount: 8, exerciseCount: 4), 40)
        XCTAssertEqual(LessonXP.points(correctCount: -1, exerciseCount: 4), 0)
    }

    func testPhraseComparisonReportsDifferencesAndIgnoresPunctuation() {
        XCTAssertTrue(PhraseComparison(expected: "¿Quién llama?", heard: "quién llama").isMatch)
        XCTAssertFalse(PhraseComparison(expected: "¿Quién llama?", heard: "").isMatch)
        XCTAssertEqual(PhraseComparison(expected: "the red dog", heard: "the blue dog").words,
                       [.same("the"), .substituted(expected: "red", heard: "blue"), .same("dog")])
        XCTAssertEqual(PhraseComparison(expected: "one two", heard: "one").words,
                       [.same("one"), .missing("two")])
        XCTAssertEqual(PhraseComparison(expected: "one", heard: "one two").words,
                       [.same("one"), .extra("two")])
    }

    func testSpacedReviewResetsAndCapsIntervals() {
        let now = Date(timeIntervalSince1970: 42)
        let success = ReviewSchedule.next(stage: 0, remembered: true, now: now)
        XCTAssertEqual(success.stage, 1)
        XCTAssertEqual(success.due.timeIntervalSince(now), 86_400)
        let later = ReviewSchedule.next(stage: success.stage, remembered: true, now: now)
        XCTAssertEqual(later.due.timeIntervalSince(now), 3 * 86_400)
        let cap = ReviewSchedule.next(stage: 100, remembered: true, now: now)
        XCTAssertEqual(cap.due.timeIntervalSince(now), 30 * 86_400)
        let miss = ReviewSchedule.next(stage: 4, remembered: false, now: now)
        XCTAssertEqual(miss.stage, 0)
        XCTAssertEqual(miss.due.timeIntervalSince(now), 600)
    }
}
