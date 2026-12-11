//
//  AppModelRequestQueueTests.swift
//  Smuggler
//
//  Created by Benjamin Hübner on 26.09.26.
//

import Foundation
import Testing

@testable import Smuggler

@Suite("AppModel — Request queue")
@MainActor
struct AppModelRequestQueueTests {
    let sandbox = TestSandbox()
    let recorder = HandlerRecorder()

    @Test("Rapid incoming requests apply in arrival order")
    func incomingRequestsKeepArrivalOrder() async throws {
        let urlA = try sandbox.file(quarantined: true)
        let urlB = try sandbox.file(quarantined: true)
        let model = makeModel(confirming: true)

        // Slow to resolve, so only the chain keeps the quick second request behind it.
        model.handleIncomingRequest((0..<2000).map { _ in sandbox.url() } + [urlA])
        model.handleIncomingRequest([urlB])

        try await model.settle()
        try await waitUntil { !model.isProcessing }
        #expect(model.items.map(\.url) == [urlB, urlA])
    }

    @Test("A queued request's token is consumed on arrival, not when the queue drains")
    func incomingRequestConsumesTokenOnArrival() async throws {
        let url = try sandbox.file(quarantined: true)
        let store = ServiceTokenStore(containerURL: sandbox.root)
        let token = try #require(store.issueToken())
        let model = makeModel(recorder: recorder, confirming: true, tokenStore: store)

        let release = model.parkRequestQueue()
        model.handleIncomingRequest([url], token: token)

        // Already consumed: presenting the same token again must fail.
        #expect(!store.consumeToken(token))
        release.finish()
        try await model.settle()
        #expect(model.items.map(\.status) == [.clean])
        #expect(recorder.confirmations.isEmpty)
    }

    @Test("Clear cancels every queued request, not only the newest")
    func clearCancelsEveryQueuedRequest() async throws {
        let first = try sandbox.file(quarantined: true)
        let second = try sandbox.file(quarantined: true)
        let model = makeModel(recorder: recorder, confirming: true)

        let release = model.parkRequestQueue()
        let earlier = model.handleIncomingRequest([first])
        let later = model.handleIncomingRequest([second])
        model.clear()
        release.finish()
        await earlier.value
        await later.value

        #expect(model.items.isEmpty)
        #expect(recorder.confirmations.isEmpty)
        #expect(recorder.failureNotifications == 0)
    }

    @Test("An empty cold-launch request does not quit while a later request is queued")
    func emptyColdLaunchDefersToQueuedSuccessor() async throws {
        let missing = sandbox.url()
        let real = try sandbox.file(quarantined: true)
        let model = makeModel(recorder: recorder, confirming: true)

        model.handleIncomingRequest([missing], quitAfter: true, isColdLaunch: true)
        model.handleIncomingRequest([real])

        try await model.settle()
        #expect(recorder.terminateCount == 0)
        #expect(model.items.map(\.status) == [.clean])
    }

    @Test("A request still waiting its turn when the quit grace ends keeps the session")
    func pendingQuitDefersToQueuedRequest() async throws {
        let first = try sandbox.file(quarantined: true)
        let second = try sandbox.file(quarantined: true)
        let model = makeModel(recorder: recorder, confirming: true)

        model.handleServiceURLs([first], action: .remove, quitAfter: true)
        let session = try #require(model.serviceMode)
        await session.processingTask?.value
        let pendingQuit = try #require(session.terminationTask)
        let release = model.parkRequestQueue()
        model.handleIncomingRequest([second])

        await pendingQuit.value
        #expect(recorder.terminateCount == 0)
        #expect(model.serviceMode == nil)

        release.finish()
        try await model.settle()
        #expect(model.items.map(\.status) == [.clean, .clean])
        #expect(recorder.notifiedBatches.count == 1)
        #expect(recorder.terminateCount == 0)
    }

    @Test("A URL the parser rejects still honors a cold launch's quit contract")
    func rejectedColdLaunchRequestTerminates() throws {
        let model = makeModel(recorder: recorder)
        let quitting = try #require(URL(string: "smuggler://process?path=relative/a.app&quitAfter=true"))
        let staying = try #require(URL(string: "smuggler://process?path=relative/a.app"))

        model.rejectIncomingRequest(staying, isColdLaunch: true)
        model.rejectIncomingRequest(quitting, isColdLaunch: false)
        #expect(recorder.terminateCount == 0)

        model.rejectIncomingRequest(quitting, isColdLaunch: true)
        #expect(recorder.terminateCount == 1)
    }

    @Test("A cold-launch request whose paths are all gone does not quit over work dropped into the window")
    func emptyColdLaunchKeepsSessionForDroppedWork() async throws {
        let dropped = try sandbox.file(quarantined: true)
        // Holds the dropped file's walk, so it is still in flight when the request ends.
        let executor = GatedExecutor()
        let model = makeModel(recorder: recorder, walkExecutor: executor)

        let drop = Task { await model.process(urls: [dropped]) }
        try await waitUntil { executor.receivedJobs == 1 }
        model.handleIncomingRequest([sandbox.url()], quitAfter: true, isColdLaunch: true)

        try await model.settle()
        #expect(recorder.terminateCount == 0)
        #expect(recorder.sessionStaysCount == 1)
        executor.open()
        await drop.value
        #expect(model.items.map(\.status) == [.clean])
        #expect(recorder.terminateCount == 0)
    }
}
