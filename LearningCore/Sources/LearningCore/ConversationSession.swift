import Foundation
import Observation

public struct ConversationMessage: Identifiable {
    public enum Role: Equatable { case learner, scripted, tutor }
    public let id: UUID
    public let role: Role
    public fileprivate(set) var text: String?
    public let feedback: [ConversationFeedback]
}

@MainActor
@Observable public final class ConversationSession {
    public private(set) var options: ConversationOptions
    public private(set) var live = false
    public private(set) var messages: [ConversationMessage] = []
    public private(set) var problem: ConversationServiceError?
    public private(set) var isSending = false
    public private(set) var replyCancelled = false
    public var isLiveAvailable: Bool { service.isAvailable }
    public var hasPendingTurn: Bool { pending != nil }
    public var canRetry: Bool { hasPendingTurn && !isSending && (replyCancelled || problem?.canRetry == true) }

    private let service: any ConversationService
    private var pending: ConversationRequest?
    @ObservationIgnored private var task: Task<ConversationReply, Error>?
    @ObservationIgnored private var attempt: UUID?
    private var promptIndex = 0
    private var pendingScriptedReply: String?

    public var scriptedChoices: [ScriptedChoice] {
        guard !live, promptIndex == 0, messages.last?.role == .scripted else { return [] }
        return Language(rawValue: options.language)?.scriptedChoices(for: options.scenario) ?? []
    }


    public init(options: ConversationOptions, service: any ConversationService = UnconfiguredConversationService()) {
        self.options = options
        self.service = service
        appendFirstPrompt()
    }

    @discardableResult
    public func start(options: ConversationOptions, live: Bool) -> Bool {
        guard !live || service.isAvailable else { return false }
        resetAttempt()
        pending = nil
        problem = nil
        replyCancelled = false
        messages = []
        self.options = options
        self.live = live
        promptIndex = 0
        pendingScriptedReply = nil
        if !live { appendFirstPrompt() }
        return true
    }

    public func nextPrompt() {
        guard !live, let scenario else { return }
        promptIndex += 1
        if let reply = pendingScriptedReply {
            pendingScriptedReply = nil
            append(text: reply, role: .scripted)
            return
        }
        let say = Self.followUps[options.language]?[scenario.id]?[options.difficulty] ?? []
        let index = (promptIndex - 1) % max(say.count, 1)
        let fallback = options.language == "spanish"
            ? ["¿Me puedes contar un poco más?", "¿Qué más necesitas saber?"]
            : ["Could you tell me a little more?", "What else would you like to know?"]
        append(text: say.isEmpty ? fallback[(promptIndex - 1) % fallback.count] : say[index], role: .scripted)
    }

    @discardableResult
    public func addScriptedResponse(id: UUID, text: String?, hasRecording: Bool) -> Bool {
        guard !live else { return false }
        let cleaned = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard ConversationRequest.validText(cleaned) || (cleaned.isEmpty && hasRecording) else {
            problem = .invalidRequest
            return false
        }
        problem = nil
        updateBranch(for: cleaned)
        append(id: id, text: cleaned.isEmpty ? nil : cleaned, role: .learner)
        return true
    }

    public func updateScriptedTranscript(_ text: String, for id: UUID) {
        guard !live, ConversationRequest.validText(text),
              let index = messages.firstIndex(where: { $0.id == id && $0.role == .learner }) else { return }
        messages[index].text = text
        if index == messages.indices.last { updateBranch(for: text) }
    }

    public func chooseScriptedResponse(_ id: String) {
        guard let choice = scriptedChoices.first(where: { $0.id == id }) else { return }
        if addScriptedResponse(id: UUID(), text: choice.text, hasRecording: false) { nextPrompt() }
    }

    private func updateBranch(for text: String) {
        guard promptIndex == 0, let language = Language(rawValue: options.language) else { return }
        let words = phraseWords(text, ignoreDiacritics: true)
        pendingScriptedReply = language.scriptedChoices(for: options.scenario).first {
            phraseWords($0.text, ignoreDiacritics: true) == words
        }?.reply
    }

    public func removeScriptedResponse(id: UUID) {
        guard !live else { return }
        guard messages.contains(where: { $0.id == id && $0.role == .learner }) else { return }
        messages.removeAll { $0.id == id && $0.role == .learner }
        if promptIndex == 0 {
            updateBranch(for: messages.last?.role == .learner ? messages.last?.text ?? "" : "")
        }
    }

    public func setFeedback(_ enabled: Bool) {
        guard live, !hasPendingTurn else { return }
        options.feedback = enabled
    }

    public func send(_ text: String, id: UUID) async {
        guard live, !hasPendingTurn, !Task.isCancelled else { return }
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard ConversationRequest.validText(text) else { problem = .invalidRequest; return }

        let prior = messages.suffix(ConversationRequest.maxContextTurns - 1).compactMap { message -> ConversationRequest.Turn? in
            guard let content = message.text, message.role != .scripted else { return nil }
            return .init(role: message.role == .learner ? .learner : .tutor, text: content)
        }
        let request = ConversationRequest(requestID: id, options: options, turns: prior + [.init(role: .learner, text: text)])
        do { try request.validate() } catch { problem = .invalidRequest; return }

        append(id: id, text: text, role: .learner)
        pending = request
        await execute(request)
    }

    public func retry() async {
        guard canRetry, let pending, !Task.isCancelled else { return }
        await execute(pending)
    }

    public func cancel() {
        guard isSending else { return }
        resetAttempt()
        replyCancelled = true
    }

    public func discardPendingTurn() {
        guard !isSending, let pending else { return }
        messages.removeAll { $0.id == pending.requestID }
        self.pending = nil
        problem = nil
        replyCancelled = false
    }

    private var scenario: VoiceScenario? {
        Language(rawValue: options.language)?.voiceScenarios.first { $0.id == options.scenario }
    }

    private func appendFirstPrompt() {
        if let scenario { append(text: scenario.prompt, role: .scripted) }
    }

    private func append(id: UUID = UUID(), text: String?, role: ConversationMessage.Role,
                        feedback: [ConversationFeedback] = []) {
        messages.append(.init(id: id, role: role, text: text, feedback: feedback))
    }

    private func execute(_ request: ConversationRequest) async {
        let attempt = UUID()
        self.attempt = attempt
        isSending = true
        problem = nil
        replyCancelled = false
        let service = service
        let task = Task {
            try await service.reply(to: request).validated(for: request)
        }
        self.task = task
        do {
            let reply = try await withTaskCancellationHandler {
                try await task.value
            } onCancel: {
                task.cancel()
            }
            try Task.checkCancellation()
            guard self.attempt == attempt else { return }
            append(text: reply.text, role: .tutor, feedback: reply.feedback)
            pending = nil
        } catch {
            guard self.attempt == attempt else { return }
            if error is CancellationError || Task.isCancelled {
                replyCancelled = true
            } else {
                problem = error as? ConversationServiceError ?? .serverError
            }
        }
        resetAttempt()
    }

    private func resetAttempt() {
        attempt = nil
        task?.cancel()
        task = nil
        isSending = false
    }

    private static let followUps: [String: [String: [ConversationDifficulty: [String]]]] = [
        "english": [
            "intro": [.beginner: ["Where do you live?", "What do you like to do?"],
                      .intermediate: ["What do you enjoy about where you live?", "How do you usually meet new people?"],
                      .advanced: ["How would you introduce yourself at a networking event?", "How would you change that introduction for a new neighbor?"]],
            "cafe": [.beginner: ["What size would you like?", "Is that for here or to go?"],
                     .intermediate: ["Would you like to substitute oat milk?", "How would you ask if the drink contains nuts?"],
                     .advanced: ["How would you clarify an incorrect order politely?", "What would you say if your preferred drink were unavailable?"]],
            "directions": [.beginner: ["Where would you like to go?", "Would you like to walk or take the bus?"],
                           .intermediate: ["Could you ask how long it takes to walk there?", "How would you confirm which turn to take?"],
                           .advanced: ["What would you ask if the usual route were closed?", "How would you summarize those directions back to me?"]]
        ],
        "spanish": [
            "intro": [.beginner: ["¿Dónde vives?", "¿Qué te gusta hacer?"],
                      .intermediate: ["¿Qué te gusta de tu ciudad?", "¿Cómo sueles conocer gente nueva?"],
                      .advanced: ["¿Cómo te presentarías en un evento profesional?", "¿Cómo cambiarías esa presentación al conocer a un vecino?"]],
            "cafe": [.beginner: ["¿De qué tamaño?", "¿Para aquí o para llevar?"],
                     .intermediate: ["¿Prefieres leche de avena?", "¿Cómo preguntarías si la bebida contiene nueces?"],
                     .advanced: ["¿Cómo aclararías con cortesía que el pedido no es correcto?", "¿Qué dirías si no quedara tu bebida favorita?"]],
            "directions": [.beginner: ["¿Adónde quieres ir?", "¿Vas a pie o en autobús?"],
                           .intermediate: ["¿Podrías preguntar cuánto se tarda a pie?", "¿Cómo confirmarías en qué calle debes girar?"],
                           .advanced: ["¿Qué preguntarías si la ruta habitual estuviera cerrada?", "¿Cómo me resumirías las indicaciones?"]]
        ]
    ]
}
