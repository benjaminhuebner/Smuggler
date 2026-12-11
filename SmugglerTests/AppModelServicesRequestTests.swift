//
//  AppModelServicesRequestTests.swift
//  Smuggler
//
//  Created by Benjamin Hübner on 26.09.26.
//

import Foundation
import Testing

@testable import Smuggler

@Suite("AppModel — Services requests")
@MainActor
struct AppModelServicesRequestTests {
    let sandbox = TestSandbox()
    let recorder = HandlerRecorder()

    @Test("A Services request frees its items without asking")
    func servicesRequestRunsWithoutConfirmation() async throws {
        let url = try sandbox.file(quarantined: true)
        let model = makeModel(recorder: recorder)

        model.handleServicesRequest([url], isColdLaunch: false)

        try await model.settle()
        #expect(recorder.confirmations.isEmpty)
        #expect(recorder.openedURLs.isEmpty)
        #expect(model.items.map(\.status) == [.clean])
        #expect(try !hasQuarantine(url))
    }

    @Test("A Services request drops missing paths and refuses protected ones like any request")
    func servicesRequestFiltersLikeAnyRequest() async throws {
        let real = try sandbox.file(quarantined: true)
        let missing = sandbox.url()
        let blocked = URL(filePath: "/usr/bin/\(UUID().uuidString)")
        let model = makeModel(recorder: recorder)

        model.handleServicesRequest([real, missing, blocked], isColdLaunch: false)

        try await model.settle()
        #expect(recorder.confirmations.isEmpty)
        #expect(model.items.map(\.url) == [blocked, real])
        #expect(model.items.map(\.status) == [.error(.blockedPath(blocked)), .clean])
    }

    @Test("A Services request that launched the app shows an item it cannot look at as a row and stays")
    func coldServicesRequestReportsWhatItCannotStat() async throws {
        let lockedFolder = try sandbox.directory()
        let unreachable = try sandbox.file(in: lockedFolder, quarantined: true)
        try sandbox.lock(lockedFolder)
        let dangling = try sandbox.symlink(to: sandbox.url())
        let model = makeModel(recorder: recorder)

        model.handleServicesRequest([unreachable, dangling], isColdLaunch: true)

        try await model.settle()
        #expect(
            model.items.map(\.status) == [.error(.symbolicLink(dangling)), .error(.permissionDenied(unreachable))])
        #expect(recorder.notifiedBatches.count == 1)
        #expect(recorder.failureNotifications == 0)
        #expect(recorder.terminateCount == 0)
        #expect(model.serviceMode == nil)
    }
}
