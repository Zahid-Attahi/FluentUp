import Foundation
import XCTest
@testable import LearningCore

final class ConversationTests: XCTestCase {
    private static let options = ConversationOptions(language: "spanish", scenario: "cafe")

    @MainActor
    func testOfflinePracticeUsesScriptLabelsAndStaysAvailable() async {
        let session = ConversationSession(options: Self.options)
        XCTAssertFalse(session.isLiveAvailable)
        XCTAssertFalse(session.start(options: Self.options, live: true))
        XCTAssertEqual(session.messages.first?.role, .scripted)
        let takeID = UUID()
        XCTAssertTrue(session.addScriptedResponse(id: takeID, text: nil, hasRecording: true))
        session.updateScriptedTranscript("Un café, por favor.", for: takeID)
        XCTAssertEqual(session.messages.last?.text, "Un café, por favor.")
        session.nextPrompt()
        XCTAssertEqual(session.messages.last?.text, "¿De qué tamaño?")
        XCTAssertEqual(session.messages.last?.role, .scripted)

        var advanced = Self.options
        advanced.difficulty = .advanced
        XCTAssertTrue(session.start(options: advanced, live: false))
        session.nextPrompt()
        XCTAssertEqual(session.messages.last?.text, "¿Cómo aclararías con cortesía que el pedido no es correcto?")
        XCTAssertFalse(session.addScriptedResponse(id: UUID(), text: "  ", hasRecording: false))
        XCTAssertEqual(session.problem, .invalidRequest)
    }

    @MainActor
    func testRetryKeepsRequestIDAndAddsOneTutorMessage() async {
        let service = FixtureService(failFirst: true)
        let session = ConversationSession(options: Self.options, service: service)
        XCTAssertTrue(session.start(options: Self.options, live: true))
        let id = UUID()
        await session.send("  Un café.  ", id: id)

        XCTAssertEqual(session.problem, .timedOut)
        XCTAssertTrue(session.canRetry)
        XCTAssertEqual(session.messages.map(\.role), [.learner])

        await session.retry()

        let requests = await service.requests
        XCTAssertEqual(requests.map(\.requestID), [id, id])
        XCTAssertEqual(requests.last?.turns.last?.text, "Un café.")
        XCTAssertEqual(session.messages.map(\.role), [.learner, .tutor])
        XCTAssertEqual(session.messages.last?.text, "¿Para llevar?")
        XCTAssertEqual(session.messages.last?.feedback, [])
        XCTAssertFalse(session.hasPendingTurn)
    }

    @MainActor
    func testLiveContextIsBoundedAndFeedbackIsOptIn() async {
        let service = FixtureService()
        let session = ConversationSession(options: Self.options, service: service)
        session.start(options: Self.options, live: true)
        session.setFeedback(true)

        for index in 0..<9 {
            await session.send("Respuesta \(index)", id: UUID())
        }

        let requests = await service.requests
        let context = requests.last?.turns
        XCTAssertEqual(context?.count, ConversationRequest.maxContextTurns)
        XCTAssertEqual(context?.last?.text, "Respuesta 8")
        XCTAssertEqual(context?.last?.role, .learner)
        XCTAssertEqual(session.messages.last?.feedback.first?.kind, .vocabulary)
        XCTAssertTrue(requests.allSatisfy(\.feedback))
    }

    @MainActor
    func testCancelKeepsPendingTurnAndIgnoresLateReply() async {
        let service = LateService()
        let session = ConversationSession(options: Self.options, service: service)
        session.start(options: Self.options, live: true)
        let id = UUID()
        let send = Task { await session.send("Hola", id: id) }
        await service.waitForRequest()
        session.cancel()

        XCTAssertTrue(session.replyCancelled)
        XCTAssertTrue(session.canRetry)
        XCTAssertFalse(session.isSending)
        await service.finish(id: id)
        await send.value

        XCTAssertEqual(session.messages.map(\.role), [.learner])
        session.discardPendingTurn()
        XCTAssertTrue(session.messages.isEmpty)
        XCTAssertFalse(session.hasPendingTurn)
    }

    func testBackendSendsContractAndSanitizesReply() async throws {
        let endpoint = try XCTUnwrap(URL(string: "https://conversation.example/v1/conversations/reply"))
        let id = UUID()
        let service = try BackendConversationService(endpoint: endpoint, accessToken: { "test-session" }) { request in
            XCTAssertEqual(request.url, endpoint)
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-session")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Idempotency-Key"), id.uuidString)
            let body = try XCTUnwrap(request.httpBody)
            let value = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
            XCTAssertEqual(Set(value.keys), ["request_id", "language", "scenario", "difficulty", "feedback", "turns"])
            XCTAssertEqual(value["request_id"] as? String, id.uuidString)
            XCTAssertEqual(value["language"] as? String, "spanish")
            XCTAssertEqual(value["scenario"] as? String, "cafe")
            XCTAssertEqual(value["difficulty"] as? String, "beginner")
            XCTAssertEqual(value["feedback"] as? Bool, false)
            XCTAssertEqual(value["turns"] as? [[String: String]], [["role": "learner", "text": "Hola"]])
            let response = try Self.response(endpoint, status: 200)
            let json = """
                {"request_id":"\(id.uuidString)","text":" ¿Para llevar? ","feedback":[{"kind":"grammar","text":"Use an article."}]}
                """
            return (Data(json.utf8), response)
        }

        let reply = try await service.reply(to: Self.request(id))
        XCTAssertEqual(reply.text, "¿Para llevar?")
        XCTAssertTrue(reply.feedback.isEmpty)
    }

    func testBackendRejectsInsecureEndpointInvalidInputAndMismatchedReply() async throws {
        let insecure = try XCTUnwrap(URL(string: "http://conversation.example/v1/conversations/reply"))
        XCTAssertThrowsError(try BackendConversationService(endpoint: insecure, accessToken: { "test-session" }))
        let endpoint = try XCTUnwrap(URL(string: "https://conversation.example/v1/conversations/reply"))
        let service = try BackendConversationService(endpoint: endpoint, accessToken: { "test-session" }) { _ in
            let json = "{\"request_id\":\"\(UUID().uuidString)\",\"text\":\"Hola\",\"feedback\":[]}"
            return (Data(json.utf8), try Self.response(endpoint, status: 200))
        }
        await expect(.invalidRequest) {
            try await service.reply(to: Self.request(UUID(), text: String(repeating: "é", count: 1_201)))
        }
        await expect(.invalidResponse) { try await service.reply(to: Self.request(UUID())) }
    }

    func testBackendMapsFailuresAndPreservesCancellation() async throws {
        let endpoint = try XCTUnwrap(URL(string: "https://conversation.example/v1/conversations/reply"))
        for (status, expected): (Int, ConversationServiceError) in [
            (401, .authenticationRequired), (403, .forbidden), (429, .rateLimited), (503, .serverError)
        ] {
            let service = try BackendConversationService(endpoint: endpoint, accessToken: { "test-session" }) { _ in
                (Data(), try Self.response(endpoint, status: status))
            }
            await expect(expected) { try await service.reply(to: Self.request(UUID())) }
        }
        let service = try BackendConversationService(endpoint: endpoint, accessToken: { "test-session" }) { _ in
            throw URLError(.cancelled)
        }
        do {
            _ = try await service.reply(to: Self.request(UUID()))
            XCTFail("Expected cancellation")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }

    private func expect(_ expected: ConversationServiceError,
                        action: () async throws -> ConversationReply) async {
        do {
            _ = try await action()
            XCTFail("Expected \(expected)")
        } catch {
            XCTAssertEqual(error as? ConversationServiceError, expected)
        }
    }

    private static func response(_ endpoint: URL, status: Int) throws -> HTTPURLResponse {
        try XCTUnwrap(HTTPURLResponse(url: endpoint, statusCode: status, httpVersion: nil,
                                     headerFields: ["Content-Type": "application/json"]))
    }

    private static func request(_ id: UUID, text: String = "Hola") -> ConversationRequest {
        .init(requestID: id, options: options, turns: [.init(role: .learner, text: text)])
    }
}

private actor FixtureService: ConversationService {
    nonisolated let isAvailable = true
    let failFirst: Bool
    private(set) var requests: [ConversationRequest] = []

    init(failFirst: Bool = false) { self.failFirst = failFirst }

    func reply(to request: ConversationRequest) async throws -> ConversationReply {
        requests.append(request)
        if failFirst && requests.count == 1 { throw ConversationServiceError.timedOut }
        return .init(requestID: request.requestID, text: "¿Para llevar?",
                     feedback: [.init(kind: .vocabulary, text: "Para llevar means to go.")])
    }
}

private actor LateService: ConversationService {
    nonisolated let isAvailable = true
    private var reply: CheckedContinuation<ConversationReply, Never>?
    private var requestStarted: CheckedContinuation<Void, Never>?

    func reply(to request: ConversationRequest) async throws -> ConversationReply {
        await withCheckedContinuation { continuation in
            reply = continuation
            requestStarted?.resume()
            requestStarted = nil
        }
    }

    func waitForRequest() async {
        if reply != nil { return }
        await withCheckedContinuation { requestStarted = $0 }
    }

    func finish(id: UUID) {
        reply?.resume(returning: .init(requestID: id, text: "Hola"))
        reply = nil
    }
}
