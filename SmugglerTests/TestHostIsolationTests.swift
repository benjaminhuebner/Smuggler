//
//  TestHostIsolationTests.swift
//  Smuggler
//
//  Created by Benjamin Hübner on 26.09.26.
//

import Foundation
import Testing

@testable import Smuggler

@Suite("Test host isolation")
struct TestHostIsolationTests {
    // The host is the full app under the shipped bundle ID and the real defaults
    // domain; only the scheme's Test-action arguments keep it from checking online,
    // asking for notification permission or switching the Finder extension on.
    private let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)

    @Test("The test host runs with Sparkle's automatic update checks off")
    func automaticUpdateChecksAreOff() {
        #expect(arguments["SUEnableAutomaticChecks"] as? String == "NO")
    }

    @Test("The scheme passes the switch that keeps a launch from asking for notifications or enabling the extension")
    func launchSetupIsSkipped() {
        #expect(arguments[AppDelegate.skipsLaunchSetupKey] as? String == "YES")
    }
}
