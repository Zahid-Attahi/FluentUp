import Foundation
import XCTest
@testable import LearningCore

final class SpeakingPracticeTests: XCTestCase {
    func testCatalogCountsAndStableUniqueIDs() {
        let english = SpeakingCatalog.prompts(for: .english, kind: .shadowing)
        let spanish = SpeakingCatalog.prompts(for: .spanish, kind: .shadowing)
        let sounds = SpeakingCatalog.prompts(for: .english, kind: .pronunciation)
        let challenges = SpeakingCatalog.prompts(for: .english, kind: .challenge)
        XCTAssertEqual(english.count, 30)
        XCTAssertEqual(spanish.count, 20)
        XCTAssertEqual(sounds.count, 10)
        XCTAssertEqual(challenges.count, 8)
        let all = english + spanish + sounds + challenges
        XCTAssertEqual(Set(all.map(\.id)).count, all.count)
        XCTAssertEqual(Set(english.map(\.length)), ["Short", "Medium", "Long"])
        XCTAssertEqual(Set(spanish.map(\.length)), ["Short", "Medium", "Long"])
        XCTAssertTrue(sounds.allSatisfy { !$0.examples.isEmpty && $0.guidance != nil && $0.challenge != nil })
        XCTAssertTrue(challenges.allSatisfy { $0.guidance != nil && $0.challenge != nil })
    }

    func testNormalizationAcceptsPunctuationContractionsAndStressMarkVariations() {
        let english = SpeakingText.comparison(expected: "I can’t come. We'll call!", heard: "I CAN NOT come, we will call", language: .english)
        XCTAssertTrue(english?.isMatch == true)
        XCTAssertTrue(SpeakingText.comparison(expected: "I’d like tea", heard: "I would like tea",
                                               language: .english)?.isMatch == true)
        let spanish = SpeakingText.comparison(expected: "¿Me da un café?", heard: "me da un cafe", language: .spanish)
        XCTAssertTrue(spanish?.isMatch == true)
        XCTAssertFalse(SpeakingText.comparison(expected: "año", heard: "ano", language: .spanish)?.isMatch == true)
        XCTAssertNil(SpeakingText.comparison(expected: "Call me.", heard: "…", language: .english))
    }

    func testRecognizedWordDifferencesAreClassified() throws {
        let omitted = try XCTUnwrap(SpeakingText.comparison(expected: "I can walk there", heard: "I walk there", language: .english))
        XCTAssertEqual(omitted.words, [.same("i"), .missing("can"), .same("walk"), .same("there")])
        let substituted = try XCTUnwrap(SpeakingText.comparison(expected: "A green coat", heard: "a blue coat", language: .english))
        XCTAssertTrue(substituted.words.contains(.substituted(expected: "green", heard: "blue")))
        let extra = try XCTUnwrap(SpeakingText.comparison(expected: "Take a seat", heard: "Please take a seat", language: .english))
        XCTAssertTrue(extra.words.contains(.extra("please")))
    }

    func testCompletionAndRecommendationsAreLanguageSpecific() throws {
        XCTAssertNil(SpeakingOutcome(takeCount: 0, reviewedWordDifferences: false))
        XCTAssertFalse(try XCTUnwrap(SpeakingOutcome(takeCount: 1, reviewedWordDifferences: false)).needsFollowUp)
        let repeated = try XCTUnwrap(SpeakingOutcome(takeCount: 3, reviewedWordDifferences: false))
        XCTAssertEqual(repeated.retries, 2)
        XCTAssertTrue(repeated.needsFollowUp)

        let english = SpeakingCatalog.prompts(for: .english, kind: .shadowing)
        let spanish = SpeakingCatalog.prompts(for: .spanish, kind: .shadowing)
        let recent = Date(timeIntervalSince1970: 100)
        let records = [
            SpeakingActivity(language: .english, promptID: english[1].id, date: recent, needsFollowUp: true),
            SpeakingActivity(language: .spanish, promptID: spanish[0].id, date: recent, needsFollowUp: false)
        ]
        XCTAssertEqual(SpeakingRecommendation.next(language: .english, prompts: english + spanish, history: records)?.id, english[1].id)
        XCTAssertEqual(SpeakingRecommendation.next(language: .spanish, prompts: english + spanish, history: records)?.id, spanish[1].id)
        let resolved = SpeakingActivity(language: .english, promptID: english[1].id,
                                        date: recent.addingTimeInterval(1), needsFollowUp: false)
        XCTAssertEqual(SpeakingRecommendation.next(language: .english, prompts: english, history: records + [resolved])?.id, english[0].id)
    }
}
