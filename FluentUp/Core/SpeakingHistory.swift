import Foundation
import SwiftData
import LearningCore

@Model final class SpeakingSession {
    @Attribute(.unique) var id: UUID
    var languageID: String
    var promptID: String
    var kind: String
    var topic: String
    var completedAt: Date
    var retries: Int
    var needsFollowUp: Bool

    init(id: UUID, prompt: SpeakingPrompt, outcome: SpeakingOutcome, now: Date) {
        self.id = id
        languageID = prompt.language.id
        promptID = prompt.id
        kind = prompt.kind.rawValue
        topic = prompt.topic
        completedAt = now
        retries = outcome.retries
        needsFollowUp = outcome.needsFollowUp
    }

    var activity: SpeakingActivity? {
        guard let language = Language(rawValue: languageID) else { return nil }
        return SpeakingActivity(language: language, promptID: promptID, date: completedAt, needsFollowUp: needsFollowUp)
    }

    @MainActor static func save(id: UUID, prompt: SpeakingPrompt, outcome: SpeakingOutcome,
                               in context: ModelContext, now: Date = .now) throws {
        let descriptor = FetchDescriptor<SpeakingSession>(predicate: #Predicate { $0.id == id })
        guard try context.fetch(descriptor).isEmpty else { return }
        context.insert(SpeakingSession(id: id, prompt: prompt, outcome: outcome, now: now))
        do { try context.save() } catch { context.rollback(); throw error }
    }

    @MainActor static func delete(for language: Language, in context: ModelContext) throws {
        let languageID = language.id
        let descriptor = FetchDescriptor<SpeakingSession>(predicate: #Predicate { $0.languageID == languageID })
        let sessions = try context.fetch(descriptor)
        for session in sessions { context.delete(session) }
        do { try context.save() } catch { context.rollback(); throw error }
    }
}
