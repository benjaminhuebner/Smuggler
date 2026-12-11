//
//  ServiceBatchStoreTests.swift
//  Smuggler
//
//  Created by Benjamin Hübner on 10.08.26.
//

import Foundation
import Testing

@testable import Smuggler

@Suite("ServiceBatchStore")
struct ServiceBatchStoreTests {
    let sandbox = TestSandbox()

    private var store: ServiceBatchStore { ServiceBatchStore(containerURL: sandbox.root) }
    private var batchesDirectory: URL { sandbox.root.appending(path: "ServiceBatches") }

    @Test("Order, duplicates and odd names survive the round trip, a replay yields nothing")
    func payloadRoundTripsOnce() throws {
        let paths = ["/tmp/b", "/tmp/a", "/tmp/b", "/tmp/Ünïcode – name.app", "/tmp/with\nnewline"]
        let name = try #require(store.write(paths: paths))

        #expect(store.consume(name) == paths)
        #expect(store.consume(name).isEmpty)
    }

    @Test("An empty path list is not written")
    func emptyPathsAreNotWritten() {
        #expect(store.write(paths: []) == nil)
    }

    @Test("A batch whose payload is not a path list yields nothing and is gone")
    func undecodablePayloadYieldsNothing() throws {
        let name = UUID().uuidString
        try sandbox.file(name, in: batchesDirectory)

        #expect(store.consume(name).isEmpty)
        #expect(
            try FileManager.default.contentsOfDirectory(atPath: batchesDirectory.path(percentEncoded: false)).isEmpty)
    }
}
