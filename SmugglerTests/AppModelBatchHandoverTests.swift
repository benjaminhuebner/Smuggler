//
//  AppModelBatchHandoverTests.swift
//  Smuggler
//
//  Created by Benjamin Hübner on 26.09.26.
//

import Foundation
import Testing

@testable import Smuggler

@Suite("AppModel — Batch handover")
@MainActor
struct AppModelBatchHandoverTests {
    let sandbox = TestSandbox()
    let recorder = HandlerRecorder()

    @Test("A handover that cannot be read is reported instead of passing as an empty request")
    func unreadableBatchNotifiesFailure() async throws {
        let model = makeModel(recorder: recorder, confirming: true)

        model.handleIncomingRequest([], quitAfter: true, batchName: UUID().uuidString, isColdLaunch: true)

        try await model.settle()
        #expect(recorder.confirmations.isEmpty)
        #expect(recorder.failureNotifications == 1)
        #expect(recorder.notifiedBatches.isEmpty)
        #expect(recorder.terminateCount == 1)
        #expect(model.items.isEmpty)
    }

    @Test("A failed handover behind a queued successor reports without quitting")
    func unreadableBatchDefersToQueuedSuccessor() async throws {
        let real = try sandbox.file(quarantined: true)
        let model = makeModel(recorder: recorder, confirming: true)

        model.handleIncomingRequest([], quitAfter: true, batchName: UUID().uuidString, isColdLaunch: true)
        model.handleIncomingRequest([real])

        try await model.settle()
        #expect(recorder.failureNotifications == 1)
        #expect(recorder.terminateCount == 0)
        #expect(model.items.map(\.status) == [.clean])
    }

    @Test("A failed handover that launched the app does not quit over work dropped into the window")
    func unreadableBatchKeepsSessionForDroppedWork() async throws {
        let dropped = try sandbox.file(quarantined: true)
        // Holds the dropped file's walk, so it is still in flight when the request ends.
        let executor = GatedExecutor()
        let model = makeModel(recorder: recorder, walkExecutor: executor)

        let drop = Task { await model.process(urls: [dropped]) }
        try await waitUntil { executor.receivedJobs == 1 }
        model.handleIncomingRequest([], quitAfter: true, batchName: UUID().uuidString, isColdLaunch: true)

        try await model.settle()
        #expect(recorder.failureNotifications == 1)
        #expect(recorder.terminateCount == 0)
        #expect(recorder.sessionStaysCount == 1)
        executor.open()
        await drop.value
        #expect(model.items.map(\.status) == [.clean])
        #expect(recorder.terminateCount == 0)
    }

    @Test("A batch grants no trust: its paths are confirmed and blocked ones refused")
    func batchedRequestGrantsNoTrust() async throws {
        let real = try sandbox.file(quarantined: true)
        let blocked = URL(filePath: "/usr/bin/\(UUID().uuidString)")
        let batchStore = ServiceBatchStore(containerURL: sandbox.root)
        let batch = try #require(batchStore.write(paths: [real, blocked].map { $0.path(percentEncoded: false) }))
        let model = makeModel(recorder: recorder, confirming: true, batchStore: batchStore)

        model.handleIncomingRequest([], batchName: batch)

        try await model.settle()
        #expect(recorder.confirmations == [.init(kind: .remove, urls: [real])])
        #expect(model.items.map(\.url) == [blocked, real])
        #expect(model.items.map(\.status) == [.error(.blockedPath(blocked)), .clean])
    }

    @Test("A tokened batch from a cold launch runs silently, notifies, and terminates")
    func batchedTokenedColdLaunchRunsToTermination() async throws {
        let url = try sandbox.file(quarantined: true)
        let tokenStore = ServiceTokenStore(containerURL: sandbox.root)
        let batchStore = ServiceBatchStore(containerURL: sandbox.root)
        let token = try #require(tokenStore.issueToken())
        let batch = try #require(batchStore.write(paths: [url.path(percentEncoded: false)]))
        let model = makeModel(recorder: recorder, confirming: true, tokenStore: tokenStore, batchStore: batchStore)

        model.handleIncomingRequest([], quitAfter: true, token: token, batchName: batch, isColdLaunch: true)

        try await model.settle()
        #expect(recorder.confirmations.isEmpty)
        #expect(model.items.map(\.status) == [.clean])
        #expect(recorder.notifiedBatches.count == 1)
        #expect(recorder.terminateCount == 1)
    }

    @Test("A queued request's batch is read on arrival, not when the queue drains")
    func incomingRequestReadsBatchOnArrival() async throws {
        let url = try sandbox.file(quarantined: true)
        let batchStore = ServiceBatchStore(containerURL: sandbox.root)
        let batch = try #require(batchStore.write(paths: [url.path(percentEncoded: false)]))
        let batchFile = sandbox.root.appending(path: "ServiceBatches").appending(path: batch)
        let model = makeModel(confirming: true, batchStore: batchStore)
        try #require(FileManager.default.fileExists(atPath: batchFile.path(percentEncoded: false)))

        let release = model.parkRequestQueue()
        model.handleIncomingRequest([], batchName: batch)

        try await waitUntil { !FileManager.default.fileExists(atPath: batchFile.path(percentEncoded: false)) }
        release.finish()
        try await model.settle()
        #expect(model.items.map(\.status) == [.clean])
    }
}
