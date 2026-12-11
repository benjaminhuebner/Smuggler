//
//  AppModelURLRequestTests.swift
//  Smuggler
//
//  Created by Benjamin Hübner on 26.09.26.
//

import Foundation
import Testing

@testable import Smuggler

@Suite("AppModel — URL requests")
@MainActor
struct AppModelURLRequestTests {
    let sandbox = TestSandbox()
    let recorder = HandlerRecorder()

    @Test("URL remove request without a token asks for confirmation")
    func urlRemoveWithoutTokenAsksConfirmation() async throws {
        let url = try sandbox.file(quarantined: true)

        let model = makeModel(recorder: recorder, confirming: true)

        model.handleIncomingRequest([url])

        try await model.settle()
        #expect(recorder.confirmations == [.init(kind: .remove, urls: [url])])
        #expect(model.items.map(\.status) == [.clean])
    }

    @Test("URL remove request with a valid token runs without confirmation")
    func urlRemoveWithValidTokenIsSilent() async throws {
        let url = try sandbox.file(quarantined: true)

        let store = ServiceTokenStore(containerURL: sandbox.root)
        let token = try #require(store.issueToken())
        let model = makeModel(recorder: recorder, confirming: true, tokenStore: store)

        model.handleIncomingRequest([url], token: token)

        try await model.settle()
        #expect(recorder.confirmations.isEmpty)
        #expect(model.items.map(\.status) == [.clean])
    }

    @Test("URL remove request with an invalid token asks for confirmation")
    func urlRemoveWithInvalidTokenAsksConfirmation() async throws {
        let url = try sandbox.file(quarantined: true)

        let model = makeModel(recorder: recorder, tokenStore: ServiceTokenStore(containerURL: sandbox.root))

        model.handleIncomingRequest([url], token: UUID().uuidString)

        try await model.settle()
        #expect(recorder.confirmations == [.init(kind: .remove, urls: [url])])
        #expect(model.items.isEmpty)
    }

    @Test("A token replayed through the entry point falls back to the dialog")
    func urlRemoveWithReplayedTokenAsksConfirmation() async throws {
        let first = try sandbox.file(quarantined: true)
        let second = try sandbox.file(quarantined: true)
        let store = ServiceTokenStore(containerURL: sandbox.root)
        let token = try #require(store.issueToken())

        let model = makeModel(recorder: recorder, tokenStore: store)

        model.handleIncomingRequest([first], token: token)
        try await model.settle()
        #expect(recorder.confirmations.isEmpty)

        model.handleIncomingRequest([second], token: token)

        try await model.settle()
        #expect(recorder.confirmations == [.init(kind: .remove, urls: [second])])
        #expect(model.items.map(\.url) == [first])
        #expect(model.items.map(\.status) == [.clean])
        #expect(try hasQuarantine(second))
    }

    @Test("An untrusted open request removes and opens nothing until it is approved", arguments: [true, false])
    func untrustedOpenRequestWaitsForApproval(approves: Bool) async throws {
        let url = try sandbox.file(quarantined: true)

        let model = makeModel(recorder: recorder, confirming: approves)

        model.handleIncomingRequest([url], action: .open)

        try await model.settle()
        let asked: [HandlerRecorder.Confirmation] = [
            .init(kind: .remove, urls: [url]), .init(kind: .open, urls: [url]),
        ]
        #expect(recorder.confirmations == (approves ? asked : [asked[0]]))
        #expect(recorder.openedURLs == (approves ? [url] : []))
        #expect(model.items.map(\.status) == (approves ? [.clean] : []))
        #expect(try hasQuarantine(url) == !approves)
    }

    @Test("A tokened Remove-and-Open still asks before launching", arguments: [true, false], [true, false])
    func tokenedOpenStillAsksBeforeLaunching(isColdLaunch: Bool, approves: Bool) async throws {
        let url = try sandbox.file(quarantined: true)
        let store = ServiceTokenStore(containerURL: sandbox.root)
        let token = try #require(store.issueToken())

        let model = makeModel(recorder: recorder, confirming: approves, tokenStore: store)

        model.handleIncomingRequest(
            [url], action: .open, quitAfter: true, token: token, isColdLaunch: isColdLaunch
        )

        try await model.settle()
        #expect(recorder.confirmations == [.init(kind: .open, urls: [url])])
        #expect(recorder.openedURLs == (approves ? [url] : []))
        #expect(try !hasQuarantine(url))
        #expect(recorder.terminateCount == (isColdLaunch ? 1 : 0))
    }

    @Test("An open request confirms and launches only what it freed", arguments: [true, false])
    func openRequestLaunchesOnlyWhatWasFreed(isColdLaunch: Bool) async throws {
        let real = try sandbox.file(quarantined: true)
        let blocked = URL(filePath: "/usr/bin/\(UUID().uuidString)")

        let model = makeModel(recorder: recorder, confirming: true)

        model.handleIncomingRequest(
            [real, blocked], action: .open, quitAfter: true, isColdLaunch: isColdLaunch
        )

        try await model.settle()
        #expect(recorder.confirmations == [.init(kind: .remove, urls: [real]), .init(kind: .open, urls: [real])])
        #expect(recorder.openedURLs == [real])
        #expect(model.items.map(\.status) == [.error(.blockedPath(blocked)), .clean])
        #expect(recorder.terminateCount == 0)
    }

    @Test(
        "A request whose paths are all gone asks nothing, reports it, and quits only if it launched the app",
        arguments: [true, false])
    func requestForMissingPathsReports(isColdLaunch: Bool) async throws {
        let model = makeModel(recorder: recorder, confirming: true)

        model.handleIncomingRequest([sandbox.url()], quitAfter: true, isColdLaunch: isColdLaunch)

        try await model.settle()
        #expect(model.items.isEmpty)
        #expect(recorder.confirmations.isEmpty)
        #expect(recorder.failureNotifications == 1)
        #expect(recorder.terminateCount == (isColdLaunch ? 1 : 0))
    }

    @Test(
        "A request for a protected path is refused with a row and without asking, even when nothing is there",
        arguments: ["/usr/bin/no-such-tool", "/.nofollow/usr/bin/true"])
    func blockedRequestIsRefusedWithoutAsking(path: String) async throws {
        let model = makeModel(recorder: recorder, confirming: true)
        let url = try #require(URL(string: "smuggler://process?path=\(path)&action=remove"))

        model.handleIncomingRequest(try #require(IncomingRequest(url: url)), isColdLaunch: false)

        try await model.settle()
        #expect(model.items.map(\.status) == [.error(.blockedPath(URL(filePath: path)))])
        #expect(recorder.confirmations.isEmpty)
    }

    @Test("A cold-launch tokened remove processes silently, notifies, and terminates")
    func coldLaunchTokenedRemoveRunsToTermination() async throws {
        let url = try sandbox.file(quarantined: true)
        let store = ServiceTokenStore(containerURL: sandbox.root)
        let token = try #require(store.issueToken())
        let model = makeModel(recorder: recorder, confirming: true, tokenStore: store)

        model.handleIncomingRequest([url], quitAfter: true, token: token, isColdLaunch: true)

        try await model.settle()
        #expect(recorder.terminateCount == 1)
        #expect(recorder.sessionStaysCount == 0)
        #expect(recorder.confirmations.isEmpty)
        #expect(model.items.map(\.status) == [.clean])
        #expect(recorder.notifiedBatches.count == 1)
    }

    @Test("A cold request that never asked to quit hands its session to the window")
    func coldInteractiveRequestHandsBack() async throws {
        let url = try sandbox.file(quarantined: true)
        let model = makeModel(recorder: recorder, confirming: true)

        model.handleIncomingRequest([url], isColdLaunch: true)

        try await model.settle()
        #expect(recorder.sessionStaysCount == 1)
    }

    @Test("An untrusted symlink alias into a blocked tree skips the dialog and surfaces a refusal")
    func symlinkAliasSkipsConfirmation() async throws {
        let link = try sandbox.symlink(to: URL(filePath: "/usr/bin"))
        let alias = link.appending(path: "true")

        let model = makeModel(recorder: recorder, confirming: true)

        model.handleIncomingRequest([alias])

        try await model.settle()
        #expect(recorder.confirmations.isEmpty)
        #expect(model.items.map(\.status) == [.error(.blockedPath(alias))])
    }
}
