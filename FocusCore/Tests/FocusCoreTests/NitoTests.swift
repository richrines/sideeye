import Foundation
import Testing
@testable import FocusCore

private final class NitoStub: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let url = request.url!
        #expect(url.absoluteString == "https://app.trynito.ai/v1/chat/completions")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer fixture")
        let content = #"{"onTask":0.91,"category":"task work"}"#
        let json: [String: Any] = ["model": InferenceProvider.nitoModel,
                                   "choices": [["message": ["content": content]]]]
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: try! JSONSerialization.data(withJSONObject: json))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

@Suite struct NitoTests {
    @Test func inferenceRoutes() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [NitoStub.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        let judge = JevJudge(provider: .nito, session: session) { "fixture" }
        let result = try await judge.judge(state: "TASK: draft memo\nNOW: memo")
        #expect(result.onTask == 0.91)
        #expect(result.category == "task work")
        #expect(result.model == InferenceProvider.nitoModel)
        let writer = BriefWriter(provider: .nito, session: session) { "fixture" }
        _ = try await writer.write(input: "draft memo")
        let describer = Describer(provider: .nito, session: session) { "fixture" }
        _ = try await describer.describe(jpeg: Data([1, 2]))
    }

    @Test func chatPayloads() throws {
        let image = Data([0, 1])
        let vision = try Describer.requestBody(model: "vision", jpeg: image, provider: .nito)
        let brief = try BriefWriter.requestBody(model: "text", input: "draft memo", provider: .nito)
        for data in [vision, brief] {
            let body = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
            #expect(body["provider"] == nil)
            #expect(body["messages"] != nil)
        }
        #expect(String(decoding: vision, as: UTF8.self).contains(image.base64EncodedString()))
    }

    @Test func rejectsInvalidScore() throws {
        for content in [#"{"onTask":1.4,"category":"task work"}"#, "no score"] {
            let data = try JSONSerialization.data(withJSONObject: ["choices": [["message": ["content": content]]]])
            #expect(throws: OpenRouterError.self) { try JevJudge.parseNito(data) }
        }
    }

    @Test func rejectsKeysForTheOtherProvider() async {
        let wrongNitoKey = JevJudge(provider: .nito) { "sk-or-fixture" }
        let wrongRouterKey = JevJudge { "nito_sk_fixture" }
        await #expect(throws: OpenRouterError.wrongProvider) { try await wrongNitoKey.judge(state: "sample") }
        await #expect(throws: OpenRouterError.wrongProvider) { try await wrongRouterKey.judge(state: "sample") }
        #expect(await Credit.remaining(apiKey: "z_sk_fixture") == nil)
    }

    @Test func redactsNitoKeys() {
        #expect(Redactor.redact("nito_sk_abcdefghijklmnop z_sk_abcdefghijklmnop") == "[key] [key]")
    }
}
