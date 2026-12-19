import Foundation
import XCTest
@testable import MeetingMe

final class LanguagePackTests: XCTestCase {
    func testCoverageAndPlaceholders() throws {
        let keys = Set(LanguagePacks.messages(.fr).keys)
        XCTAssertFalse(keys.isEmpty)
        let token = try NSRegularExpression(pattern: #"\{(?:[0-9]+|target|targetlanguage)\}"#)
        func tokens(_ text: String) -> [String] {
            let source = text as NSString
            return token.matches(in: text, range: NSRange(location: 0, length: source.length))
                .map { source.substring(with: $0.range) }.sorted()
        }
        for language in AppLanguage.supported where language != .zh && language != .en {
            let messages = LanguagePacks.messages(language)
            XCTAssertEqual(Set(messages.keys), keys, language.rawValue)
            for (key, translation) in messages {
                XCTAssertFalse(translation.clean.isEmpty, key)
                XCTAssertEqual(tokens(key), tokens(translation), "\(language.rawValue) — \(key)")
            }
        }
    }

    func testInterpolationAndFallback() {
        let message: EnglishMessage = "From \("file{1}") to \("B")"
        XCTAssertEqual(message.render("{1} ← {0}"), "B ← file{1}")
        XCTAssertEqual(message.render("Bad {3}"), "From file{1} to B")
        XCTAssertEqual(message.render("Missing {1}"), "From file{1} to B")
        XCTAssertEqual(tr("测试", en: "Unknown \(42)", in: .ja), "Unknown 42")
    }

    func testLanguageSwitchPreservesPrivacyAndPromptStructure() throws {
        for language in AppLanguage.supported {
            XCTAssertEqual(AppLanguage.resolveSystem(preferredLanguages: [language.rawValue]), language)
            var settings = Settings()
            settings.stealth = true
            settings.uiLanguage = language
            let restored = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(settings))
            XCTAssertTrue(restored.stealth)
            XCTAssertEqual(restored.resolvedLanguage, language)
            XCTAssertTrue(Mode.allBothMicSpeakers.contains(Mode.both.speaker(.mic, in: language)))
            XCTAssertTrue(L10n.isMicTranslationSpeaker(L10n.micTranslationSpeaker(in: language)))
            let prompt = try Prompt(.answer, settings: restored, meeting: Meeting(), lines: [], history: [], question: "Test")
            XCTAssertTrue(prompt.system.contains(language.nativeName))
            XCTAssertFalse(prompt.user.contains(ReplyLanguages.token))
        }
    }
}
