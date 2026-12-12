import XCTest
@testable import LearningCore

final class LearningCoreTests: XCTestCase {
    func testCatalogAvailabilityAndStableUniqueLessonIDs() {
        XCTAssertEqual(Language.available, [.english, .spanish])
        let lessons = Language.allCases.flatMap(\.lessons)
        XCTAssertEqual(Set(lessons.map(\.id)).count, lessons.count)
        for lesson in lessons {
            XCTAssertFalse(lesson.exercises.isEmpty)
            for exercise in lesson.exercises where !exercise.choices.isEmpty {
                XCTAssertEqual(exercise.choices.filter(exercise.accepts).count, 1)
            }
        }
    }

    func testWrittenAnswerNormalizesSpacingAndCaseButKeepsAccents() throws {
        let cafe = try XCTUnwrap(Language.spanish.lessons.first { $0.id == "es-cafe" })
        let exercise = cafe.exercises[0]
        XCTAssertTrue(exercise.accepts(" ¡AGUA, POR   FAVOR! "))
        XCTAssertFalse(exercise.accepts("Un cafe, por favor"))
        let coffee = exercise.choices[0]
        let accent = Exercise(id: "accent", prompt: "", choices: [], answer: coffee, explanation: "")
        XCTAssertFalse(accent.accepts("Un cafe, por favor"))
        XCTAssertTrue(accent.accepts("Un café, por favor"))
    }

    func testStreakCountsDistinctDaysAndAllowsTodayToBeOpen() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let today = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 3)))
        func activity(_ offset: Int, seconds: Int = 30) throws -> StudyActivity {
            .init(date: try XCTUnwrap(calendar.date(byAdding: .day, value: offset, to: today)), seconds: seconds)
        }
        let records = try [activity(-1), activity(-1, seconds: 40), activity(-2), activity(-4)]
        XCTAssertEqual(StudyActivity.streak(records, today: today, calendar: calendar), 2)
        XCTAssertEqual(StudyActivity.streak(records + [try activity(0)], today: today, calendar: calendar), 3)
        XCTAssertEqual(StudyActivity.dailySeconds(records, on: records[0].date, calendar: calendar), 70)
        XCTAssertEqual(StudyActivity.dailySeconds(records, on: today, calendar: calendar), 0)
    }
}

extension LearningCoreTests {
    func testVoiceContentMatchesReleasedPracticeLanguages() {
        XCTAssertEqual(Language.allCases.filter { $0.voiceLocale != nil }, Language.available)
        for language in Language.available {
            XCTAssertGreaterThanOrEqual(language.pronunciationPrompts.count, 3)
            XCTAssertEqual(Set(language.pronunciationPrompts.map(\.id)).count, language.pronunciationPrompts.count)
            XCTAssertEqual(Set(language.pronunciationPrompts.map(\.text)).count, language.pronunciationPrompts.count)
            XCTAssertEqual(Set(language.voiceScenarios.map(\.id)).count, language.voiceScenarios.count)
            XCTAssertFalse(language.voiceScenarios.isEmpty)
        }
    }

    func testVocabularyReflectsLatestCompletedAttemptAndLanguage() {
        XCTAssertEqual(StudyMetrics.vocabulary(in: .spanish, latestMisses: [:]), 0)
        XCTAssertEqual(StudyMetrics.vocabulary(in: .spanish, latestMisses: ["es-greetings": ["name"], "en-coffee": []]), 1)
        XCTAssertEqual(StudyMetrics.vocabulary(in: .english, latestMisses: ["en-coffee": ["milk"]]), 0)
        XCTAssertEqual(StudyMetrics.vocabulary(in: .english, latestMisses: ["en-coffee": []]), 1)
    }
}

extension LearningCoreTests {
    func testReleasedCoursesHaveUsableAnswerKeysAndReachableProgression() {
        for language in Language.available {
            var completed: Set<String> = []
            for lesson in language.lessons {
                let path = CourseProgress(lessons: language.lessons, completed: completed)
                XCTAssertEqual(path.nextLessonID, lesson.id)
                XCTAssertTrue(path.isAvailable(lesson.id))
                completed.insert(lesson.id)
                XCTAssertEqual(Set(lesson.exercises.map(\.id)).count, lesson.exercises.count, lesson.id)
                for exercise in lesson.exercises {
                    let key = "\(lesson.id)/\(exercise.id)"
                    XCTAssertFalse(exercise.prompt.isEmpty, key)
                    XCTAssertFalse(exercise.explanation.isEmpty, key)
                    XCTAssertFalse(exercise.answer.isEmpty, key)
                    if exercise.kind == .order {
                        XCTAssertEqual(exercise.tokens.sorted(), exercise.answer.split(separator: " ").map(String.init).sorted(), key)
                    }
                    if exercise.kind == .listening || exercise.kind == .speaking {
                        XCTAssertFalse(exercise.audioText?.isEmpty ?? true, key)
                    }
                    if exercise.kind == .match {
                        var matches: [String: String] = [:]
                        for pair in exercise.pairs {
                            XCTAssertNil(matches.updateValue(pair.meaning, forKey: pair.term), key)
                        }
                        XCTAssertTrue(exercise.accepts(matches: matches), key)
                    }
                }
            }
            XCTAssertNil(CourseProgress(lessons: language.lessons, completed: completed).nextLessonID)
            let expectedCards = language.units.flatMap(\.lessons).flatMap { lesson in
                lesson.exercises.flatMap { exercise in
                    exercise.pairs.indices.map { "\(lesson.id)/\(exercise.id)/\($0)" }
                }
            }
            XCTAssertEqual(language.flashcards.map(\.id), expectedCards)
            XCTAssertEqual(Set(expectedCards).count, expectedCards.count)
        }
    }

    func testWrittenAnswersAcceptSmartApostrophesWithoutDroppingSpanishAccents() {
        let english = Exercise(id: "english", prompt: "", choices: [], answer: "I'd like coffee", explanation: "")
        XCTAssertTrue(english.accepts("I’d like coffee."))
        let spanish = Exercise(id: "spanish", prompt: "", choices: [], answer: "Un café", explanation: "")
        XCTAssertFalse(spanish.accepts("Un cafe"))
    }
}
