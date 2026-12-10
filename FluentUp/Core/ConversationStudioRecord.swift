import Foundation
import SwiftData
import LearningCore

@Model final class ConversationStudioRecord {
    @Attribute(.unique) var id: UUID
    var languageID: String
    var scenarioID: String
    var payload: Data
    var vocabulary: [String]
    var updatedAt: Date
    var complete: Bool

    init(scenario: StudioScenario, difficulty: ConversationDifficulty, now: Date = .now) throws {
        id = UUID()
        languageID = scenario.language.id
        scenarioID = scenario.id
        payload = try JSONEncoder().encode(StudioProgress(scenario: scenario, difficulty: difficulty))
        vocabulary = scenario.vocabulary
        updatedAt = now
        complete = false
    }

    var progress: StudioProgress? { try? JSONDecoder().decode(StudioProgress.self, from: payload) }

    @MainActor func checkpoint(_ value: StudioProgress, for scenario: StudioScenario,
                               in context: ModelContext) throws {
        guard value.scenarioID == scenarioID, value.scenarioID == scenario.id,
              value.turns.count <= scenario.rounds.count else { throw StorageError.invalidProgress }
        payload = try JSONEncoder().encode(value)
        complete = value.isComplete(in: scenario)
        updatedAt = .now
        do { try context.save() } catch { context.rollback(); throw error }
    }

    @MainActor static func delete(for language: Language, in context: ModelContext) throws {
        let id = language.id
        let records = try context.fetch(FetchDescriptor<ConversationStudioRecord>(
            predicate: #Predicate { $0.languageID == id }
        ))
        for record in records { context.delete(record) }
        do { try context.save() } catch { context.rollback(); throw error }
    }

    private enum StorageError: Error { case invalidProgress }
}
