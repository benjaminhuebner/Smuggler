//
//  FinderExtensionActivationTests.swift
//  Smuggler
//
//  Created by Benjamin Hübner on 28.11.26.
//

import Foundation
import Testing

@testable import Smuggler

@Suite("FinderExtensionActivation")
struct FinderExtensionActivationTests {
    @Test(
        "Only an extension nobody has decided on is switched on",
        arguments: [
            ("     com.example.Extension(1.1)\n", true),
            ("+    com.example.Extension(1.1)\n", false),
            ("!    com.example.Extension(1.1)\n", false),
            ("-    com.example.Extension(1.1)\n", false),
            ("     com.example.Extension(1.1)\n-    com.example.Extension(1.0)\n", false),
            ("", false),
        ])
    func electionDecides(listing: String, isUndecided: Bool) {
        #expect(FinderExtensionActivation.isUndecided(listing: listing) == isUndecided)
    }

    @Test("The identifier names the extension the app embeds")
    func identifierMatchesTheEmbeddedExtension() throws {
        let appex = try #require(
            Bundle.main.builtInPlugInsURL.flatMap { Bundle(url: $0.appending(path: "SmugglerFinderExtension.appex")) })

        #expect(appex.bundleIdentifier == FinderExtensionActivation.extensionIdentifier)
    }
}
