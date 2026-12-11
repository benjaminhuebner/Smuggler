//
//  FinderExtensionActivation.swift
//  Smuggler
//
//  Created by Benjamin Hübner on 28.11.26.
//

import Foundation
import os

nonisolated private let logger = Logger(subsystem: "com.benjaminhuebner.Smuggler", category: "FinderExtension")

// macOS leaves a Finder extension off until someone finds its switch in System
// Settings. The app turns its own on only while nobody has decided: a switch-off
// there is recorded as a decision, so it sticks.
nonisolated enum FinderExtensionActivation {
    static let extensionIdentifier = "com.benjaminhuebner.Smuggler.FinderExtension"

    @concurrent
    static func activateIfUndecided() async {
        guard let listing = pluginkit("-m", "-i", extensionIdentifier), isUndecided(listing: listing) else { return }
        if pluginkit("-e", "use", "-i", extensionIdentifier) != nil {
            logger.info("Turned the Finder extension on")
        }
    }

    // pluginkit leads each match with the election: "+" or "!" in use, "-" switched
    // off, blank while undecided. No match means the extension isn't registered yet.
    static func isUndecided(listing: String) -> Bool {
        let elections = listing.split(separator: "\n").compactMap(\.first)
        return !elections.isEmpty && !elections.contains(where: { "+-!".contains($0) })
    }

    private static func pluginkit(_ arguments: String...) -> String? {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/pluginkit")
        process.arguments = arguments
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            logger.error("Could not run pluginkit: \(error.localizedDescription, privacy: .public)")
            return nil
        }
        let listing = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        return String(decoding: listing, as: UTF8.self)
    }
}
