import Foundation
import Testing

@testable import Smuggler

@Suite("ServiceTokenStore")
struct ServiceTokenStoreTests {
    let sandbox = TestSandbox()

    private var store: ServiceTokenStore { ServiceTokenStore(containerURL: sandbox.root) }
    private var tokensDirectory: URL { sandbox.root.appending(path: "ServiceTokens") }

    @Test("A freshly issued token validates exactly once, a replay is rejected")
    func replayedTokenFails() throws {
        let token = try #require(store.issueToken())
        #expect(store.consumeToken(token))
        #expect(!store.consumeToken(token))
    }

    @Test(
        "A token is honored inside its max age and rejected past it",
        arguments: [(offsetFromLimit: -30.0, honored: true), (offsetFromLimit: 60.0, honored: false)])
    func maxAgeDecides(offsetFromLimit: TimeInterval, honored: Bool) throws {
        let token = try #require(store.issueToken())
        try sandbox.backdate(tokensDirectory.appending(path: token), by: ServiceTokenStore.maxAge + offsetFromLimit)

        #expect(store.consumeToken(token) == honored)
    }
}
