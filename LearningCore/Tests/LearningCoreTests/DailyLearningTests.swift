import Foundation
import XCTest
@testable import LearningCore

final class DailyLearningTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_762_171_200)

    private func calendar(_ zone: String = "UTC") -> Calendar {
        var result = Calendar(identifier: .gregorian)
        result.timeZone = TimeZone(identifier: zone)!
        return result
    }

    private func event(_ skill: LearningSkill, _ subject: String, date: Date? = nil,
                       language: Language = .english) -> LearningEvent {
        LearningEvent(language: language, skill: skill, subject: subject, date: date ?? now)
    }

    func testPlanPrioritizesDraftsAndDueVocabularyThenBalancesRecentSkills() {
        let candidates: [DailySuggestion] = [
            .init(skill: .lesson, subject: "lesson", title: "New", reason: "Next"),
            .init(skill: .mission, subject: "mission", title: "Mission", reason: "Resume", unfinished: true),
            .init(skill: .vocabulary, subject: "deck", title: "Deck", reason: "Due"),
            .init(skill: .speaking, subject: "voice", title: "Shadowing", reason: "New skill")
        ]
        XCTAssertEqual(DailySuggestion.plan(candidates, recent: [.lesson], minutes: 5).map(\.skill),
                       [.mission, .vocabulary, .speaking])
        XCTAssertEqual(DailySuggestion.plan(candidates, recent: [.lesson], minutes: 10).count, 4)
        XCTAssertEqual(DailySuggestion.plan([], recent: [], minutes: 20), [])
    }

    func testChallengesUseAvailableContentAndDistinctLanguageEvents() throws {
        let day = LearningDay(date: now, calendar: calendar())
        let available: Set<LearningSkill> = [.lesson, .speaking, .conversation]
        let challenges = DailyChallenge.make(due: 2, available: available, day: day)
        XCTAssertEqual(challenges.count, 3)
        XCTAssertEqual(Set(DailyChallenge.make(due: 0, available: available, day: day).map(\.skill)), available)
        let review = try XCTUnwrap(challenges.first(where: { $0.skill == .vocabulary }))
        XCTAssertEqual(review.target, 2)
        let events = [event(.vocabulary, "one"), event(.vocabulary, "one"), event(.vocabulary, "two", language: .spanish),
                      event(.vocabulary, "after midnight", date: day.interval.end)]
        XCTAssertEqual(review.progress(in: events, language: .english, during: day.interval), 1)
        let completed = DailyChallenge.completed([], challenges: challenges, events: events + [event(.vocabulary, "two")],
                                                 language: .english, during: day.interval)
        XCTAssertEqual(completed, [.vocabulary])
        XCTAssertEqual(DailyChallenge.completed(completed, challenges: challenges, events: [],
                                                language: .english, during: day.interval), completed)
    }

    func testCalendarRolloverUsesCivilDaysAcrossDSTAndCalendarFormats() throws {
        let newYork = calendar("America/New_York")
        let spring = try XCTUnwrap(newYork.date(from: DateComponents(year: 2026, month: 3, day: 8, hour: 13)))
        let fall = try XCTUnwrap(newYork.date(from: DateComponents(year: 2026, month: 11, day: 1, hour: 13)))
        let day = LearningDay(date: spring, calendar: newYork)
        XCTAssertEqual(day.interval.duration, 23 * 3_600)
        XCTAssertEqual(LearningDay(date: fall, calendar: newYork).interval.duration, 25 * 3_600)
        XCTAssertNotEqual(day.key, LearningDay(date: day.interval.end, calendar: newYork).key)
        var alternate = Calendar(identifier: .buddhist)
        alternate.timeZone = newYork.timeZone
        XCTAssertEqual(day.key, LearningDay(date: spring, calendar: alternate).key)
        XCTAssertNotEqual(day.key, LearningDay(date: day.interval.start, calendar: calendar("Pacific/Honolulu")).key)
    }

    func testWeeklyReviewAndAchievementDatesComeFromEvidence() {
        let cal = calendar()
        let days = (0..<10).compactMap { cal.date(byAdding: .day, value: -$0, to: now) }
        let events = days.map { event(.lesson, "same lesson", date: $0) } + [
            event(.mission, "one"), event(.vocabulary, "one", language: .spanish)
        ]
        let week = LearningWeek(events: events, language: .english, through: now, calendar: cal)
        XCTAssertEqual(week.activeDays, 7)
        XCTAssertEqual(week.count(.lesson), 7)
        XCTAssertEqual(week.count(.vocabulary), 0)
        XCTAssertEqual(week.activities.count, 8)
        XCTAssertEqual(week.mostPracticed, [.lesson])
        XCTAssertEqual(LearningAchievement.streak.unlock(events: events, language: .english, calendar: cal), days[3])
        XCTAssertEqual(LearningAchievement.consistency.unlock(events: events, language: .english, calendar: cal), now)
        XCTAssertNil(LearningAchievement.fiveLessons.unlock(events: events, language: .english, calendar: cal))
        XCTAssertNil(LearningAchievement.firstLesson.unlock(events: events, language: .spanish, calendar: cal))
        let empty = LearningWeek(events: [], language: .english, through: now, calendar: cal)
        XCTAssertEqual(empty.days.count, 7)
        XCTAssertEqual(empty.activeDays, 0)
        XCTAssertEqual(empty.mostPracticed, [])
    }
}
