import Foundation
import XCTest
@testable import LearningCore

final class ConversationStudioTests: XCTestCase {
    func testLocalizedCatalogAndEveryBranch() throws {
        for language in [Language.english, .spanish] {
            let scenarios = StudioCatalog.scenarios(for: language)
            XCTAssertEqual(scenarios.count, 12)
            XCTAssertEqual(Set(scenarios.map(\.id)).count, 12)
            for scenario in scenarios {
                XCTAssertEqual(scenario.rounds.count, 2)
                XCTAssertFalse(scenario.vocabulary.isEmpty)
                for round in scenario.rounds {
                    XCTAssertEqual(Set(round.prompts).count, 3)
                    XCTAssertEqual(Set(round.intents.map(\.reply)).count, 2)
                    for intent in round.intents {
                        guard case .supported(let matched) = StudioIntentEngine.evaluate(intent.sample, round: round, language: language) else {
                            XCTFail("Authored sample unsupported for \(scenario.id): \(intent.sample)")
                            continue
                        }
                        XCTAssertEqual(matched.id, intent.id)
                    }
                    guard let rule = round.correction else { continue }
                    guard case .correction(let actual) = StudioIntentEngine.evaluate(rule.original, round: round, language: language) else {
                        return XCTFail("Authored correction did not match")
                    }
                    XCTAssertEqual(actual.improvement, rule.improvement)
                    XCTAssertFalse(actual.example.isEmpty)
                }
            }
        }
    }

    func testSpecificIntentsAndUnsupportedInputDoNotAdvance() throws {
        let scenario = try XCTUnwrap(StudioCatalog.scenarios(for: .english).first { $0.slug == "food" })
        var progress = StudioProgress(scenario: scenario, difficulty: .advanced)
        guard case .clarify = progress.submit("Tell me about Mars", in: scenario) else {
            return XCTFail("Unsupported input should clarify.")
        }
        guard case .clarify = progress.submit("I do not like the soup", in: scenario) else {
            return XCTFail("Negated input should clarify.")
        }
        guard case .clarify = progress.submit("Could I have the soup and could I have a sandwich?", in: scenario) else {
            return XCTFail("Multiple intents should clarify.")
        }
        XCTAssertTrue(progress.turns.isEmpty)
        guard case .supported(let intent) = progress.submit("Could I have the soup today, please?", in: scenario) else {
            return XCTFail("A supported expression should route within the scenario.")
        }
        XCTAssertTrue(intent.reply.contains("tomato"))
        XCTAssertEqual(progress.turns.first?.prompt, scenario.rounds[0].prompts[2])
        XCTAssertFalse(progress.isComplete(in: scenario))
        progress.setPaused(true)
        _ = progress.submit("To go, please.", in: scenario)
        XCTAssertEqual(progress.turns.count, 1)

        var restored = try JSONDecoder().decode(StudioProgress.self, from: JSONEncoder().encode(progress))
        XCTAssertEqual(restored, progress)
        restored.setPaused(false)
        _ = restored.submit("To go, please.", in: scenario)
        XCTAssertTrue(restored.isComplete(in: scenario))
        XCTAssertEqual(restored.turns.last?.reply, "I’ll put a lid on the soup and pack it for you.")
        _ = restored.submit("For here.", in: scenario)
        XCTAssertEqual(restored.turns.count, 2)
        var other = StudioProgress(scenario: scenario, difficulty: .beginner)
        _ = other.submit("I’d like a sandwich, please.", in: scenario)
        _ = other.submit("To go, please.", in: scenario)
        XCTAssertEqual(other.turns.last?.reply, "I’ll pack the sandwich and salad in a bag.")
    }

    func testEnglishAndSpanishUseDifferentConversationIDsAndSupportLocalVariants() throws {
        let spanish = try XCTUnwrap(StudioCatalog.scenarios(for: .spanish).first)
        let english = try XCTUnwrap(StudioCatalog.scenarios(for: .english).first)
        XCTAssertNotEqual(spanish.id, english.id)
        var progress = StudioProgress(scenario: spanish, difficulty: .intermediate)
        guard case .clarify = progress.submit("I’m from Mexico.", in: english) else {
            return XCTFail("A different language's scenario should not mutate this session.")
        }
        guard case .supported = progress.submit("Hola, soy de Mexico.", in: spanish) else {
            return XCTFail("Omitted stress marks should still route.")
        }
        XCTAssertEqual(progress.turns.first?.reply, "¡Qué bien! Un vecino mío creció en Puebla.")
    }

    @MainActor
    func testDefaultProviderResolvesWithoutMutatingTheCheckpoint() async throws {
        let scenario = try XCTUnwrap(StudioCatalog.scenarios(for: .english).first)
        let checkpoint = StudioProgress(scenario: scenario, difficulty: .beginner)
        let text = "I'm from Canada."
        let provider: any StudioPartnerProvider = OfflineStudioPartner()
        let decision = try await provider.respond(to: text, progress: checkpoint, scenario: scenario)
        XCTAssertTrue(checkpoint.turns.isEmpty)
        var next = checkpoint
        guard case .supported = next.apply(decision, to: text, in: scenario) else {
            return XCTFail("The local provider should respond to the authored option.")
        }
        XCTAssertTrue(next.turns.first?.reply.contains("Montréal") == true)
    }
}
