import XCTest
import Foundation
@testable import LearningCore

final class InteractivePracticeTests: XCTestCase {
    func testReplaysCreditOnlyTheBestScorePerLesson() {
        let best = LessonXP.bestByLesson([("a", 20), ("a", 20), ("b", 10), ("a", 30), ("a", 0)])
        XCTAssertEqual(best, ["a": 30, "b": 10])
    }

    @MainActor
    func testBothLanguagesHaveDistinctExplicitBranchesForEveryScenario() async {
        for language in [Language.english, .spanish] {
            XCTAssertEqual(language.voiceScenarios.count, 8)
            for scenario in language.voiceScenarios {
                let options = ConversationOptions(language: language.id, scenario: scenario.id)
                let session = ConversationSession(options: options)
                let choices = session.scriptedChoices
                XCTAssertEqual(choices.count, 2)
                XCTAssertEqual(Set(choices.map(\.reply)).count, 2)
                for choice in choices {
                    XCTAssertTrue(session.start(options: options, live: false))
                    session.chooseScriptedResponse(choice.id)
                    XCTAssertEqual(session.messages.suffix(2).compactMap(\.text), [choice.text, choice.reply])
                    XCTAssertTrue(session.scriptedChoices.isEmpty)
                }
            }
        }
    }

    @MainActor
    func testTypedOrRecognizedScriptedReplyBranchesOnlyOnAKnownResponse() async {
        let options = ConversationOptions(language: "spanish", scenario: "intro")
        let session = ConversationSession(options: options)
        let id = UUID()
        XCTAssertTrue(session.addScriptedResponse(id: id, text: nil, hasRecording: true))
        session.updateScriptedTranscript("soy de mexico", for: id)
        session.nextPrompt()
        XCTAssertEqual(session.messages.last?.text, "¿De qué parte de México eres?")

        XCTAssertTrue(session.start(options: options, live: false))
        XCTAssertTrue(session.addScriptedResponse(id: UUID(), text: "Hola, soy Luna.", hasRecording: false))
        session.nextPrompt()
        XCTAssertEqual(session.messages.last?.text, "¿Dónde vives?")
    }
}
