import XCTest
@testable import MeetingMe

final class AFMTests: XCTestCase {
    func testIndependentPreferencesAndTranscript() throws {
        var s = Settings()
        s.routes = []
        XCTAssertFalse(s.hasSummaryModel)
        s.translator = .afm
        XCTAssertTrue(s.translator.isLocalEngine)
        let lines = (0..<500).map { Line(time: Double($0), speaker: "A", text: "Item-\($0)!") }
        func prompt() throws -> Prompt {
            try Prompt(.summary, settings: s, meeting: Meeting(context: "private context"), lines: lines, history: [], question: "")
        }
        let original = try prompt()
        XCTAssertTrue(original.user.hasPrefix("{"))
        XCTAssertTrue(original.user.contains("Item-499!"))
        s.useAFMSummary = true
        XCTAssertTrue(s.hasSummaryModel)
        let local = try prompt()
        XCTAssertFalse(local.user.contains("private context"))
        XCTAssertEqual(local.user.split(separator: "\n").count, lines.count)
        XCTAssertEqual(local.system, original.system)
        let saved = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(saved.useAFMSummary, true)
        XCTAssertEqual(saved.translator, .afm)
        s.useAFMSummary = false
        XCTAssertEqual(try prompt().user, original.user)
    }

    func testSplitPreservesInput() {
        for text in ["会议\n明天再讨论\nOK", String(repeating: "👩‍💻测试", count: 3000), "ab"] {
            let (a,b) = AFM.halves(text)
            XCTAssertFalse(a.isEmpty)
            XCTAssertFalse(b.isEmpty)
            XCTAssertEqual(a+b, text)
        }
    }

    func testDeviceInference() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["MEETING_TEST_AFM"] == "1")
        var s = Settings()
        s.routes = []
        s.useAFMSummary = true
        s.translator = .afm
        s.target = "zh-Hans"
        s.replyLanguage = "English"
        let translation = try await Translate.remote("The meeting starts at 10.", s)
        XCTAssertFalse(translation.isEmpty)
        var lines = (0..<160).map { Line(time: Double($0), speaker: "Sam", text: "We reviewed delivery item \($0) and agreed to keep the current schedule.") }
        lines[0].text = "The team approved a budget of 7500 euros for the project."
        lines[159].text = "The final decision is to delay launch to Friday. Mei will inform the client."
        let prompt = try Prompt(.summary, settings: s, meeting: Meeting(), lines: lines, history: [], question: "")
        let split = expectation(description: "multi-part summary")
        split.assertForOverFulfill = false
        let result = try await AFM.summary(prompt, settings: s) { status in
            if status.contains("/") { split.fulfill() }
        }
        await fulfillment(of: [split], timeout: 1)
        XCTAssertTrue(result.replacingOccurrences(of: ",", with: "").contains("7500"))
        XCTAssertTrue(result.contains("Friday"))
        XCTAssertTrue(result.contains("Mei"))
        print(translation, result.prefix(800))
    }
}
