//
//  SingleUseFileStoreTests.swift
//  Smuggler
//
//  Created by Benjamin Hübner on 26.09.26.
//

import Foundation
import Testing

@testable import Smuggler

@Suite("SingleUseFileStore")
struct SingleUseFileStoreTests {
    private static let maxAge: TimeInterval = 60

    let sandbox = TestSandbox()

    private var store: SingleUseFileStore {
        SingleUseFileStore(containerURL: sandbox.root, subdirectory: "Store", maxAge: Self.maxAge)
    }

    private var directory: URL { sandbox.root.appending(path: "Store") }

    private func backdate(_ name: String, by age: TimeInterval) throws {
        try sandbox.backdate(directory.appending(path: name), by: age)
    }

    private func exists(_ name: String) -> Bool {
        FileManager.default.fileExists(atPath: directory.appending(path: name).path(percentEncoded: false))
    }

    private func storedNames() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false))
    }

    @Test("A payload reads back once, a replay yields nothing")
    func payloadIsServedOnce() throws {
        let payload = Data("payload".utf8)
        let name = try #require(store.issue(payload))

        #expect(store.consume(name) == payload)
        #expect(store.consume(name) == nil)
        #expect(try storedNames().isEmpty)
    }

    @Test("Consumers racing for one name are served once between them")
    func racingConsumersAreServedOnce() async throws {
        let store = store
        let name = try #require(store.issue(Data("payload".utf8)))

        let served = await withTaskGroup(of: Bool.self) { group in
            for _ in 0..<32 {
                group.addTask { await Self.isServed(name, by: store) }
            }
            var served = 0
            for await wasServed in group where wasServed {
                served += 1
            }
            return served
        }

        #expect(served == 1)
    }

    @concurrent
    private nonisolated static func isServed(_ name: String, by store: SingleUseFileStore) async -> Bool {
        store.consume(name) != nil
    }

    @Test(
        "A file inside its age limit is served, one past it is not",
        arguments: [(offsetFromLimit: -30.0, served: true), (offsetFromLimit: 60.0, served: false)])
    func ageLimitDecidesService(offsetFromLimit: TimeInterval, served: Bool) throws {
        let name = try #require(store.issue(Data("payload".utf8)))
        try backdate(name, by: Self.maxAge + offsetFromLimit)

        #expect((store.consume(name) != nil) == served)
    }

    @Test(
        "A file dated ahead of the clock is served only within the slack, and never survives",
        arguments: [(aheadBy: 1.0, served: true), (aheadBy: 3600.0, served: false)])
    func futureDateDecidesService(aheadBy: TimeInterval, served: Bool) throws {
        let name = try #require(store.issue(Data("payload".utf8)))
        try backdate(name, by: -aheadBy)

        #expect((store.consume(name) != nil) == served)
        #expect(try storedNames().isEmpty)
    }

    @Test("A file that cannot be claimed is refused rather than risk serving it twice")
    func unclaimableFileIsRefused() throws {
        let name = try #require(store.issue(Data("payload".utf8)))
        try sandbox.lock(directory, permissions: 0o555)

        #expect(store.consume(name) == nil)
    }

    // The name arrives in a URL anyone can send: without the UUID check "../outside"
    // would pull a file from beside the store into it and serve its contents.
    @Test(
        "A file under a name that is not a UUID is neither served nor moved",
        arguments: ["not-a-uuid", "../outside"])
    func plantedFileUnderMalformedNameIsRefused(name: String) throws {
        _ = try sandbox.directory("Store")
        try sandbox.file(name, in: directory)

        #expect(store.consume(name) == nil)
        #expect(exists(name))
    }

    @Test("A name that was never issued is refused")
    func missingFileIsRefused() {
        #expect(store.consume(UUID().uuidString) == nil)
    }

    @Test("Without a container nothing is issued or served")
    func missingContainerFailsSafe() {
        let store = SingleUseFileStore(containerURL: nil, subdirectory: "Store", maxAge: Self.maxAge)

        #expect(store.issue(Data("payload".utf8)) == nil)
        #expect(store.consume(UUID().uuidString) == nil)
    }

    @Test("Issuing prunes files past their age limit or dated ahead of the clock", arguments: [120.0, -3600.0])
    func issuePrunesFilesOutsideTheWindow(age: TimeInterval) throws {
        let outside = try #require(store.issue(Data("outside".utf8)))
        try backdate(outside, by: age)

        _ = try #require(store.issue(Data("fresh".utf8)))

        #expect(!exists(outside))
    }

    @Test("Consuming prunes files left by flows that never came back")
    func consumePrunesStaleFiles() throws {
        let stale = try #require(store.issue(Data("stale".utf8)))
        let fresh = try #require(store.issue(Data("fresh".utf8)))
        try backdate(stale, by: Self.maxAge + 60)

        #expect(store.consume(fresh) == Data("fresh".utf8))
        #expect(!exists(stale))
    }

    @Test("An unreadable file is refused and removed")
    func unreadableFileIsRemoved() throws {
        let name = try #require(store.issue(Data("payload".utf8)))
        try sandbox.lock(directory.appending(path: name))

        #expect(store.consume(name) == nil)
        #expect(try storedNames().isEmpty)
    }
}
