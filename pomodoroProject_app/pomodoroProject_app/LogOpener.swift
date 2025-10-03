//
//  LogOpener.swift
//  
//
//  Created by Sravani on 20/9/2025.
//

import Foundation
import AppKit

enum LogOpener {
    static func logsDirectory() -> URL {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let folderName =
            Bundle.main.bundleIdentifier ??
            (Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String) ??
            "AppData"
        return base
            .appendingPathComponent(folderName, isDirectory: true)
            .appendingPathComponent("FocusData", isDirectory: true)
    }

    static func open() {
        let fm = FileManager.default
        let dir = logsDirectory()
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)

        let df = DateFormatter()
        df.calendar = .init(identifier: .iso8601)
        df.locale   = .init(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        let today = dir.appendingPathComponent("sessions-\(df.string(from: Date())).jsonl")

        if fm.fileExists(atPath: today.path) {
            NSWorkspace.shared.activateFileViewerSelecting([today])
        } else {
            NSWorkspace.shared.open(dir)
        }
    }
}
