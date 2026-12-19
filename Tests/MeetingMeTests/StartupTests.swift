import XCTest
@testable import MeetingMe

final class StartupTests: XCTestCase {
    func testSubtitleLinesInheritMissingValuesOnceAndPersistIndependently() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(#"{"lines":6,"translatedLines":4,"translationLineBreaks":false}"#.utf8).write(to: url)
        var (settings, error) = Store.startupSettings(from: url)
        XCTAssertNil(error)
        XCTAssertEqual(settings.subtitleLines, 6)
        XCTAssertEqual(settings.subtitleTranslatedLines, 4)
        XCTAssertEqual(settings.translationLayout, .threeSpaces)
        settings.subtitleLines = 0
        settings.subtitleTranslatedLines = 2
        settings.translationWideSpacing = false
        try Store.save(settings, to: url)
        (settings, error) = Store.startupSettings(from: url)
        XCTAssertNil(error)
        XCTAssertEqual(settings.translationLayout, .natural)
        XCTAssertEqual(settings.lines, 6)
        XCTAssertEqual(settings.translatedLines, 4)
        XCTAssertEqual(settings.subtitleLines, 0)
        XCTAssertEqual(settings.subtitleTranslatedLines, 2)
    }

    func testUpgradePreservesStealthAndShortcuts() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let saved: [String: Any] = [
            "stealth": true, "stealthIcon": "Launch", "subtitles": true,
            "hideSeconds": 8, "hideKey": 5, "hideModifiers": 256, "asr": ASR.mlx.rawValue,
        ]
        try JSONSerialization.data(withJSONObject: saved).write(to: url)
        let (settings, error) = Store.startupSettings(from: url)
        XCTAssertNil(error)
        XCTAssertTrue(settings.stealth)
        XCTAssertEqual(settings.stealthIcon, .launch)
        XCTAssertTrue(settings.subtitles)
        XCTAssertEqual(settings.hideSeconds, 8)
        XCTAssertEqual(settings.hideKey, 5)
        XCTAssertEqual(settings.hideModifiers, 256)
        XCTAssertEqual(settings.asr, .mlx)
        XCTAssertFalse(settings.nonStreamingVAD)
        XCTAssertFalse(settings.useAFMSummary)
    }

    func testUnreadablePreferencesProtectWindowsButFirstLaunchKeepsDefaults() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let fresh = Store.startupSettings(from: url)
        XCTAssertNil(fresh.error)
        XCTAssertEqual(fresh.settings.stealth, Settings().stealth)
        for data in [Data("{".utf8), Data(#"{"stealth":true,"asr":"unknown"}"#.utf8)] {
            try data.write(to: url)
            let failed = Store.startupSettings(from: url)
            XCTAssertNotNil(failed.error)
            XCTAssertTrue(failed.settings.stealth)
            XCTAssertEqual(try Data(contentsOf: url), data)
        }
    }
}
