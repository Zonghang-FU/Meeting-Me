import XCTest
@testable import MeetingMe

final class NonStreamingTests: XCTestCase {
    func testOptInOnly() {
        let enabled = ASR.allCases.filter { $0.nonStreamingProfile != nil }
        XCTAssertEqual(Set(enabled), [.cohereMLX, .cohereMLXNano, .cohere, .cohereNano])
    }

    @MainActor func testFallbackReplaysOnlyUncommittedSamples() async throws {
        try XCTSkipUnless(SystemCapabilities.supportsAppleSpeechAnalyzer)
        var settings = Settings()
        settings.asr = .cohereMLX
        let (frames, feed) = AsyncStream<Frame>.makeStream()
        let tail = Data(repeating: 2, count: 1600)
        feed.yield(Frame(data: Data(repeating: 1, count: 1600) + tail, end: 0.1))
        feed.finish()
        var replay = Data()
        try await Recognition.run(frames, settings, .mic, { _, _, _ in }, { _ in },
            attempt: { input, options, _, emit, commit in
                for await frame in input {
                    if options.asr == .cohereMLX {
                        emit("Merci.", 0, true)
                        commit(0.05)
                        throw Failure("simulate failed decoder")
                    }
                    replay.append(frame.data)
                }
            })
        XCTAssertEqual(replay, tail)
    }

    @MainActor func testOverlayPreservesVisibleSentenceAcrossSplit() {
        let preview = Line(time: 0, speaker: "A", text: "Merci beaucoup. Tout va bien.", partial: true)
        var head = preview
        head.text = "Merci beaucoup."
        head.partial = false
        let tail = Line(time: 2, speaker: "A", text: "Tout va bien.", partial: true)
        let other = Line(time: 4, speaker: "B", text: "Yes.\nThank you.")
        let continuous: Set<UUID> = [head.id, tail.id, other.id]
        let before = Session.overlayTranscript([preview], continuous: continuous)
        XCTAssertEqual(Session.overlayTranscript([head, tail], continuous: continuous), before)
        XCTAssertEqual(Session.overlayTranscript([head, tail, other], continuous: continuous), before + "\nYes. Thank you.")
        XCTAssertEqual(Session.overlayTranscript([head, tail], continuous: [head.id]), head.text + "\n" + tail.text)
        XCTAssertEqual(Session.overlayTranscript([head, tail], continuous: []), head.text + "\n" + tail.text)
        XCTAssertEqual(TranscriptExport.text([head, tail]).split(separator: "\n").count, 2)
    }

    @MainActor func testFileBypassesPreviewsAndAlignment() async throws {
        let frames = AsyncStream<Frame> { feed in
            for i in 1...8 {
                feed.yield(Frame(data: Data(repeating: 12, count: 16000), end: Double(i) / 2))
            }
            feed.finish()
        }
        var events = [String](), offsets = [Double]()
        try await NonStreamingASR.run(frames, profile: nil, automatic: true,
            emit: { text, _, final in
                XCTAssertTrue(final)
                events.append(text)
            }, commit: { offsets.append($0) }) { audio, aligned in
                XCTAssertFalse(aligned)
                XCTAssertEqual(audio.count, 128000)
                return .init(text: "First sentence. Second sentence.")
            }
        XCTAssertEqual(events, ["First sentence. Second sentence."])
        XCTAssertEqual(offsets, [4])
    }

    func testLiveProfileSettingsAndLimits() throws {
        var settings = Settings()
        settings.asr = .cohereMLX
        XCTAssertEqual(settings.liveASRProfile?.segmentSeconds, 20)
        XCTAssertEqual(settings.liveASRProfile?.useVAD, false)
        settings.nonStreamingSegmentSeconds = 13
        settings.nonStreamingVAD = true
        var decoded = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(settings))
        for engine in ASR.allCases {
            decoded.asr = engine
            if engine.nonStreamingProfile == nil {
                XCTAssertNil(decoded.liveASRProfile)
            } else {
                XCTAssertEqual(decoded.liveASRProfile?.segmentSeconds, 13)
                XCTAssertEqual(decoded.liveASRProfile?.useVAD, true)
            }
        }
        settings.nonStreamingSegmentSeconds = 0
        XCTAssertEqual(settings.liveASRProfile?.segmentSeconds, 5)
        settings.nonStreamingSegmentSeconds = Int.max
        XCTAssertEqual(settings.liveASRProfile?.segmentSeconds, 30)
    }

    @MainActor func testSegmentLimitPreservesRemainder() async throws {
        var settings = Settings()
        settings.asr = .cohereMLXNano
        settings.nonStreamingSegmentSeconds = 5
        let frames = AsyncStream<Frame> { feed in
            for i in 1...17 {
                feed.yield(Frame(data: Data(repeating: 12, count: 22400), end: Double(i) * 0.7))
            }
            feed.finish()
        }
        var offsets = [Double](), sizes = [Int]()
        try await NonStreamingASR.run(frames, profile: settings.liveASRProfile, automatic: false,
            emit: { text, _, final in if final { sizes.append(Int(text) ?? -1) } },
            commit: { offsets.append($0) }) { audio, _ in .init(text: String(audio.count)) }
        XCTAssertEqual(sizes, [160000, 160000, 60800])
        XCTAssertEqual(offsets.count, 3)
        for (observed, expected) in zip(offsets, [5.0, 10.0, 11.9]) {
            XCTAssertEqual(observed, expected, accuracy: 0.00001)
        }
    }

    func testBundledDetectorRejectsSteadyNoiseAboveLevelThreshold() throws {
        let detector = try SpeechActivity()
        var seed: UInt32 = 41
        let noise = (0..<32000).map { _ -> Int16 in
            seed = seed &* 1664525 &+ 1013904223
            return Int16(seed >> 22) - 512
        }
        let audio = noise.withUnsafeBytes { Data($0) }
        XCTAssertGreaterThan(audio.level, 0.002)
        for start in stride(from: 0, to: audio.count, by: 3200) {
            let frame = audio.subdata(in: start..<(start + 3200))
            XCTAssertFalse(try detector.containsSpeech(frame))
        }
    }

    func testVoiceDetectorOnRecordings() throws {
        guard let path = ProcessInfo.processInfo.environment["MEETING_TEST_VAD_DIR"] else {
            throw XCTSkip("Set MEETING_TEST_VAD_DIR to a folder of mono speech PCM16 samples")
        }
        let urls = try FileManager.default.contentsOfDirectory(at: URL(fileURLWithPath: path), includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "pcm" }
        XCTAssertFalse(urls.isEmpty)
        var found = 0, total = 0, voiced = 0
        for url in urls {
            let detector = try SpeechActivity()
            let audio = try Data(contentsOf: url)
            var speechFrames = 0
            for start in stride(from: 0, to: audio.count, by: 3200) {
                let frame = audio.subdata(in: start..<min(start + 3200, audio.count))
                if try detector.containsSpeech(frame) { speechFrames += 1 }
                total += 1
            }
            voiced += speechFrames
            if speechFrames > 0 { found += 1 }
        }
        print("VAD clips with speech", found, "of", urls.count, "voiced frames", voiced, "of", total)
        XCTAssertEqual(found, urls.count)
    }
}
