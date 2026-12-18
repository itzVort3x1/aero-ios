import Foundation

final class MockURLProtocol: URLProtocol {
    typealias RequestHandler = @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)

    private static let lock = NSLock()
    private nonisolated(unsafe) static var handlerQueue: [RequestHandler] = []
    private nonisolated(unsafe) static var recordedRequests: [URLRequest] = []

    static func reset() {
        lock.lock()
        defer { lock.unlock() }
        handlerQueue.removeAll()
        recordedRequests.removeAll()
    }

    static func enqueue(statusCode: Int, jsonBody: String, headers: [String: String] = [:]) {
        enqueue { request in
            let url = request.url ?? URL(string: "https://example.test/")!
            let response = HTTPURLResponse(
                url: url,
                statusCode: statusCode,
                httpVersion: "HTTP/1.1",
                headerFields: headers
            )!
            return (response, Data(jsonBody.utf8))
        }
    }

    static func enqueue(_ handler: @escaping RequestHandler) {
        lock.lock()
        defer { lock.unlock() }
        handlerQueue.append(handler)
    }

    static func takeRequests() -> [URLRequest] {
        lock.lock()
        defer { lock.unlock() }
        return recordedRequests
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let nextHandler: RequestHandler?
        Self.lock.lock()
        Self.recordedRequests.append(request)
        nextHandler = Self.handlerQueue.isEmpty ? nil : Self.handlerQueue.removeFirst()
        Self.lock.unlock()

        guard let nextHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        do {
            let (response, data) = try nextHandler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
