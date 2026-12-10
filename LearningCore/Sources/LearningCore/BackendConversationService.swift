import Foundation

/// The endpoint belongs to FluentUp. The token provider supplies a short-lived user session token.
public struct BackendConversationService: ConversationService {
    typealias Transport = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    public let isAvailable = true
    private let endpoint: URL
    private let accessToken: @Sendable () async throws -> String
    private let transport: Transport
    private static let maxResponseBytes = 32_768

    public init(endpoint: URL, accessToken: @escaping @Sendable () async throws -> String) throws {
        try self.init(endpoint: endpoint, accessToken: accessToken, transport: Self.perform)
    }

    init(endpoint: URL, accessToken: @escaping @Sendable () async throws -> String,
         transport: @escaping Transport) throws {
        guard let parts = URLComponents(url: endpoint, resolvingAgainstBaseURL: false),
              parts.scheme?.lowercased() == "https", let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil, parts.fragment == nil, parts.query == nil,
              parts.path == "/v1/conversations/reply" else {
            throw ConversationServiceError.invalidConfiguration
        }
        self.endpoint = endpoint
        self.accessToken = accessToken
        self.transport = transport
    }

    public func reply(to request: ConversationRequest) async throws -> ConversationReply {
        try Task.checkCancellation()
        try request.validate()
        let token: String
        do {
            token = try await accessToken()
            try Task.checkCancellation()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            try Task.checkCancellation()
            throw ConversationServiceError.authenticationRequired
        }
        // Reject malformed header values before giving them to URLSession.
        guard !token.isEmpty, token.utf8.count <= 8_192,
              token.utf8.allSatisfy({ 33...126 ~= $0 }) else {
            throw ConversationServiceError.authenticationRequired
        }

        var urlRequest = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 25)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue(request.requestID.uuidString, forHTTPHeaderField: "Idempotency-Key")
        urlRequest.httpBody = try JSONEncoder().encode(request)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await transport(urlRequest)
            try Task.checkCancellation()
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as ConversationServiceError {
            throw error
        } catch let error as URLError {
            switch error.code {
            case .cancelled: throw CancellationError()
            case .timedOut: throw ConversationServiceError.timedOut
            case .notConnectedToInternet, .networkConnectionLost, .cannotConnectToHost, .cannotFindHost:
                throw ConversationServiceError.offline
            default: throw ConversationServiceError.serverError
            }
        } catch {
            throw ConversationServiceError.serverError
        }
        guard let http = response as? HTTPURLResponse, http.url == endpoint else {
            throw ConversationServiceError.invalidResponse
        }
        switch http.statusCode {
        case 200: break
        case 400, 413, 422: throw ConversationServiceError.invalidRequest
        case 401: throw ConversationServiceError.authenticationRequired
        case 403: throw ConversationServiceError.forbidden
        case 429: throw ConversationServiceError.rateLimited
        case 500...599: throw ConversationServiceError.serverError
        default: throw ConversationServiceError.invalidResponse
        }
        guard http.mimeType?.lowercased() == "application/json", data.count <= Self.maxResponseBytes,
              let reply = try? JSONDecoder().decode(ConversationReply.self, from: data) else {
            throw ConversationServiceError.invalidResponse
        }
        return try reply.validated(for: request)
    }

    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 25
        configuration.timeoutIntervalForResource = 35
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        return URLSession(configuration: configuration, delegate: RefuseRedirects(), delegateQueue: nil)
    }()

    private static let perform: Transport = { request in
        let (bytes, response) = try await session.bytes(for: request)
        guard response.expectedContentLength <= Int64(maxResponseBytes) else {
            bytes.task.cancel()
            throw ConversationServiceError.invalidResponse
        }
        var data = Data()
        for try await byte in bytes {
            guard data.count < maxResponseBytes else {
                bytes.task.cancel()
                throw ConversationServiceError.invalidResponse
            }
            data.append(byte)
        }
        return (data, response)
    }

    private final class RefuseRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }
}
