import Foundation
import XCTest
@testable import LearningCore

final class MissionTests: XCTestCase {
    func testEveryMissionHasTwoDistinctPathsAndAValidatedChallenge() throws {
        for language in [Language.english, .spanish] {
            let missions = MissionCatalog.missions(for: language)
            XCTAssertEqual(missions.count, 8)
            XCTAssertEqual(Set(missions.map(\.id)).count, missions.count)
            for mission in missions {
                XCTAssertEqual(mission.routes.count, 2)
                XCTAssertEqual(Set(mission.routes.map { $0.followUp.prompt }).count, 2)
                XCTAssertFalse(mission.vocabulary.isEmpty)
                for route in mission.routes {
                    var progress = MissionProgress()
                    progress.begin()
                    XCTAssertFalse(try XCTUnwrap(progress.respond(mission.openerCorrection.id, in: mission)).accepts)
                    XCTAssertEqual(progress.step, .opening)
                    XCTAssertEqual(progress.corrections, 1)
                    XCTAssertNil(progress.respond("unknown", in: mission))
                    XCTAssertTrue(try XCTUnwrap(progress.respond(route.response.id, in: mission)).accepts)
                    XCTAssertEqual(mission.turn(for: progress)?.prompt, route.followUp.prompt)
                    XCTAssertTrue(try XCTUnwrap(progress.respond("continue", in: mission)).accepts)
                    XCTAssertEqual(progress.step, .challenge)
                    XCTAssertFalse(try XCTUnwrap(progress.respond("retry", in: mission)).accepts)
                    XCTAssertEqual(progress.reward, 0)
                    XCTAssertTrue(try XCTUnwrap(progress.respond("continue", in: mission)).accepts)
                    XCTAssertEqual(progress.step, .completed)
                    XCTAssertEqual(progress.reward, 40)
                    XCTAssertNil(progress.respond("continue", in: mission))
                }
            }
        }
    }

    func testCheckpointRoundTripRestoresTheBranchAndKeepsLanguagesSeparate() throws {
        let english = try XCTUnwrap(MissionCatalog.missions(for: .english).first)
        let spanish = try XCTUnwrap(MissionCatalog.missions(for: .spanish).first)
        XCTAssertNotEqual(english.id, spanish.id)
        XCTAssertTrue(Set(Language.english.flashcards.map(\.id)).isDisjoint(with: Language.spanish.flashcards.map(\.id)))

        var progress = MissionProgress()
        progress.begin()
        _ = progress.respond("route-1", in: english)
        let restored = try JSONDecoder().decode(MissionProgress.self, from: JSONEncoder().encode(progress))
        XCTAssertEqual(restored, progress)
        XCTAssertTrue(restored.isValid(for: english))
        XCTAssertEqual(english.turn(for: restored)?.prompt, "Of course. Black tea or green tea?")
    }

    func testRuleBasedRecommendationsPrioritizeDraftsAndPractice() {
        XCTAssertEqual(NextActivity.recommend(resume: "english/coffee", dueWords: 5, difficultWords: 2,
                                              mistakes: 3, lesson: "en-greetings", mission: "english/intro",
                                              studiedToday: false), .resumeMission("english/coffee"))
        XCTAssertEqual(NextActivity.recommend(resume: nil, dueWords: 5, difficultWords: 2,
                                              mistakes: 3, lesson: "en-greetings", mission: nil,
                                              studiedToday: false), .reviewVocabulary(2))
        XCTAssertEqual(NextActivity.recommend(resume: nil, dueWords: 0, difficultWords: 0,
                                              mistakes: 0, lesson: "en-greetings", mission: "english/intro",
                                              studiedToday: false), .lesson("en-greetings"))
        let missions = MissionCatalog.missions(for: .english)
        XCTAssertEqual(MissionCatalog.suggested(for: .a1, from: missions)?.slug, "coffee")
        XCTAssertEqual(MissionCatalog.suggested(for: .a2, from: missions)?.slug, "interview")
    }

    func testVocabularyRecallValidationAndSchedule() {
        XCTAssertTrue(VocabularyRecall.accepts("  ¡CAFÉ! ", expected: "café"))
        XCTAssertFalse(VocabularyRecall.accepts("cafe", expected: "café"))
        XCTAssertFalse(VocabularyRecall.accepts("please milk", expected: "milk, please"))
        let now = Date(timeIntervalSince1970: 1_000)
        var stage = 0
        for days in [1, 3, 7, 14, 30, 30] {
            let schedule = ReviewSchedule.next(stage: stage, remembered: true, now: now)
            XCTAssertEqual(schedule.due.timeIntervalSince(now), Double(days) * 86_400)
            stage = schedule.stage
        }
        let failed = ReviewSchedule.next(stage: stage, remembered: false, now: now)
        XCTAssertEqual(failed.stage, 0)
        XCTAssertEqual(failed.due.timeIntervalSince(now), 600)
    }
}
