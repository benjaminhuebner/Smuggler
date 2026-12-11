//
//  AppBundleConfigurationTests.swift
//  Smuggler
//
//  Created by Benjamin Hübner on 26.09.26.
//

import Foundation
import Testing

@testable import Smuggler

@Suite("App bundle configuration")
struct AppBundleConfigurationTests {
    private let info = Bundle.main.infoDictionary ?? [:]

    private var services: [[String: Any]] {
        get throws { try #require(info["NSServices"] as? [[String: Any]]) }
    }

    @Test("Sparkle reads its feed from the latest GitHub release")
    func feedIsTheLatestReleaseAsset() throws {
        let feed = try #require(info["SUFeedURL"] as? String)
        let expected = ProductLinks.sourceCode.appending(path: "releases/latest/download/appcast.xml")
        #expect(feed == expected.absoluteString)
    }

    @Test("Sparkle verifies an update's EdDSA signature before extracting it")
    func updatesAreVerifiedBeforeExtraction() {
        #expect(info["SUVerifyUpdateBeforeExtraction"] as? Bool == true)
        #expect((info["SUPublicEDKey"] as? String).flatMap { Data(base64Encoded: $0) }?.count == 32)
    }

    @Test("Sparkle trusts the appcast only with a valid EdDSA signature")
    func feedMustBeSigned() {
        #expect(info["SURequireSignedFeed"] as? Bool == true)
    }

    // The About panel prefers a localized InfoPlist.strings value, so a copy pinned
    // there would outlive the next change to the build setting.
    @Test("The build setting is the only copyright, in every localization", arguments: ["en", "de"])
    func buildSettingIsTheOnlyCopyright(localization: String) throws {
        #expect((info["NSHumanReadableCopyright"] as? String)?.isEmpty == false)
        #expect(try stringsTable("InfoPlist", localization: localization)?["NSHumanReadableCopyright"] == nil)
    }

    @Test("The Services entry makes macOS ask the user before it runs")
    func servicesEntryIsRestricted() throws {
        #expect(try services.map { $0["NSRestricted"] as? Bool } == [true])
    }

    // Without the key macOS registers the service and leaves it switched off until
    // someone finds it in the keyboard shortcut settings; an empty one is enough.
    @Test("The Services entry appears without being switched on in System Settings")
    func servicesEntryIsPresentedByDefault() throws {
        #expect(try services.map { $0["NSRequiredContext"] is [String: Any] } == [true])
    }

    // The Services menu looks its title up in ServicesMenu.strings, keyed on the
    // unlocalized title, and never reads InfoPlist.strings for it. A reworded title
    // would drop back to English without a single warning.
    @Test("The Services menu title has its German entry in the table macOS reads it from")
    func servicesMenuTitleIsLocalized() throws {
        let menuItem = try #require(try services.first?["NSMenuItem"] as? [String: String])
        let title = try #require(menuItem["default"])

        let german = try #require(try stringsTable("ServicesMenu", localization: "de"))
        #expect(german[title] == "Quarantäne mit Smuggler aufheben")
    }

    @Test("The privacy manifest ships and gives a reason for every API category it declares")
    func privacyManifestGivesReasons() throws {
        let url = try #require(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil)
        let entries = try #require((plist as? [String: Any])?["NSPrivacyAccessedAPITypes"] as? [[String: Any]])

        #expect(!entries.isEmpty)
        for entry in entries {
            #expect(entry["NSPrivacyAccessedAPIType"] is String)
            #expect((entry["NSPrivacyAccessedAPITypeReasons"] as? [String])?.isEmpty == false)
        }
    }

    private func stringsTable(_ name: String, localization: String) throws -> [String: String]? {
        guard
            let url = Bundle.main.url(
                forResource: name, withExtension: "strings", subdirectory: nil, localization: localization)
        else { return nil }
        return try #require(NSDictionary(contentsOf: url) as? [String: String])
    }
}
