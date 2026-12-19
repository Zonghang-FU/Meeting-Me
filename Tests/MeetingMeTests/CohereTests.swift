import XCTest
@testable import MeetingMe
#if canImport(FluidAudio)
import FluidAudio
import CoreML
#endif

final class CohereTests: XCTestCase {

    func testCohereBoundaries() {
        for text in ["Ask Dr.", "Voir Mme.", "Je propose de.", "Wait...", "The U.S.", "For example, e.g."] {
            XCTAssertFalse(NonStreamingASR.complete(text), text)
        }
        let result = NonStreamingASR.Result(text: "Merci beaucoup. Tout va bien.", words: [
            .init(word: "Merci", start: 0, end: 0.3), .init(word: "beaucoup", start: 0.3, end: 0.8),
            .init(word: "Tout", start: 1.0, end: 1.2), .init(word: "va", start: 1.2, end: 1.3),
            .init(word: "bien", start: 1.3, end: 1.6)])
        XCTAssertEqual(NonStreamingASR.cut(result, previous: "Merci beaucoup. Tout va", duration: 1.6)?.1, 28800)
        XCTAssertNil(NonStreamingASR.cut(result, previous: "Merci bien. Tout va", duration: 1.6))
        XCTAssertNil(NonStreamingASR.cut(result, previous: result.text, duration: 1.2))
    }

    @MainActor func testCohereTentativeTranslations() async throws {
        for (partial, corrected) in [
            ("Nous devrions envisager. De reporter la réunion.", "Nous devrions envisager de reporter la réunion."),
            ("I think we should consider. Moving the launch.", "I think we should consider moving the launch.")
        ] {
            var s = Settings()
            s.asr = .cohereMLX
            s.translator = .apple
            var finals = [String](), previews = [String]()
            let captions = Captions(s, output: { text, _, final in
                if final { finals.append(text) } else { previews.append(text) }
            }, notice: { XCTFail($0) }, local: { text, _ in text }, stitchSentences: true)
            captions.accept(Line(time: 1, speaker: "A", text: partial, partial: true))
            for _ in 0..<100 where previews.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
            XCTAssertEqual(previews, [partial])
            XCTAssertTrue(finals.isEmpty)
            captions.accept(Line(time: 1, speaker: "A", text: corrected, partial: false))
            await captions.finish()
            XCTAssertEqual(finals, [corrected])
        }
    }

    @MainActor func testHesitationDoesNotCommit() async throws {
        let frames = AsyncStream<Frame> { feed in
            for i in 1...23 {
                let signal = (11...16).contains(i) ? UInt8(0) : 12
                feed.yield(Frame(data: Data(repeating: signal, count: 3200), end: Double(i) / 10))
            }
            feed.finish()
        }
        var finals = [String]()
        try await NonStreamingASR.run(frames, profile: ASR.cohereMLXNano.nonStreamingProfile, automatic: false,
            emit: { text, _, final in if final { finals.append(text) } }, commit: { _ in }) { pcm, _ in
                .init(text: pcm.count <= 51200 ? "We should consider." : "We should consider moving.")
            }
        XCTAssertEqual(finals, ["We should consider moving."])
    }

    @MainActor func testLegacyEnginesStillCommitDuringPreview() async throws {
        for engine in [ASR.qwenLarge, .qwenSmall, .nemo, .mlx, .apple, .whisper] {
            var s = Settings()
            s.asr = engine
            s.translator = .apple
            var finals = [String]()
            let captions = Captions(s, output: { text, _, final in
                if final { finals.append(text) }
            }, notice: { XCTFail($0) }, local: { text, _ in text }, stitchSentences: true)
            captions.accept(Line(time: 1, speaker: "A", text: "I think we should consider. Moving the launch.", partial: true))
            for _ in 0..<100 where finals.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
            XCTAssertEqual(finals, ["I think we should consider."], engine.rawValue)
            captions.cancel()
        }
    }

    @MainActor func testRevisedCoherePreviewDiscardsSlowTranslation() async throws {
        var s = Settings()
        s.asr = .cohereNano
        s.translator = .apple
        var output = [String]()
        let (gate, feed) = AsyncStream<Void>.makeStream()
        var started = false
        let captions = Captions(s, output: { text, _, _ in output.append(text) },
            notice: { XCTFail($0) }, local: { text, _ in
                started = true
                for await _ in gate { break }
                return text
            }, stitchSentences: true)
        captions.accept(Line(time: 1, speaker: "A", text: "Mardi.", partial: true))
        for _ in 0..<100 where !started { try await Task.sleep(for: .milliseconds(5)) }
        XCTAssertTrue(started)
        captions.accept(Line(time: 1, speaker: "A", text: "Mercredi.", partial: true))
        feed.finish()
        for _ in 0..<200 where output.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
        XCTAssertEqual(output, ["Mercredi."])
        captions.cancel()
    }

    @MainActor func testWithdrawnPreviewCannotReappearAfterTranslation() async throws {
        var settings = Settings()
        settings.asr = .cohereMLX
        settings.translator = .apple
        let (gate, feed) = AsyncStream<Void>.makeStream()
        var started = false
        let captions = Captions(settings, output: { _, _, _ in XCTFail("Withdrawn translation") },
            notice: { XCTFail($0) }, local: { text, _ in
                started = true
                for await _ in gate { break }
                return text
            }, stitchSentences: true)
        captions.accept(Line(time: 1, speaker: "A", text: "Lundi.", partial: true))
        for _ in 0..<100 where !started { try await Task.sleep(for: .milliseconds(5)) }
        XCTAssertTrue(started)
        XCTAssertTrue(captions.withdrawPreview())
        feed.finish()
        await captions.finish()
    }

    func testLocalSelection() throws {
        for engine in [ASR.cohereNano, .cohere] {
            var s = Settings()
            s.asr = engine
            XCTAssertTrue(engine.isLocal)
            XCTAssertEqual(ASR.availableLocalChoices.contains(engine), Nemo.available)
            XCTAssertFalse(ASR.onlineChoices.contains(engine))
            XCTAssertEqual(s.recognitionOrder.first, engine)
            XCTAssertEqual(s.selectableASRChoices(hasSecret: { _ in false }, hasGoogleServiceAccount: false).contains(engine), Nemo.available)
            let files = try Store.load(CohereFiles.self, URL(fileURLWithPath: #filePath).deletingLastPathComponent()
                .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources/\(CohereFiles.name(engine)).json"))
            XCTAssertEqual(files.files.count, 16)
            XCTAssertTrue(files.files.allSatisfy { $0.sha256.count == 64 && $0.size > 0 })
        }
    }

    #if DEBUG && canImport(FluidAudio)
    @MainActor func testDevicePipeline() async throws {
        guard let path = ProcessInfo.processInfo.environment["MEETING_COHERE_SAMPLE"] else { throw XCTSkip("Set MEETING_COHERE_SAMPLE to a spoken PCM16 clip") }
        let audio = try Data(contentsOf: URL(fileURLWithPath: path))
        for engine in [ASR.cohereNano, .cohere] {
            func frames() -> AsyncStream<Frame> {
                AsyncStream<Frame> { continuation in
                    for index in stride(from: 0, to: audio.count, by: 3200) {
                        let end = min(index + 3200, audio.count)
                        continuation.yield(Frame(data: audio.subdata(in: index..<end), end: Double(end) / 32000))
                    }
                    continuation.finish()
                }
            }
            var output = [String]()
            try await CohereSpeech.run(frames(), engine: engine, language: "auto", profile: nil) { text, _, final in
                if final { output.append(text) }
            }
            print("Cohere integration", engine, output)
            XCTAssertFalse(output.joined().isEmpty)
            var settings = Settings()
            settings.asr = engine
            settings.speech = "en-US"
            var live = [String]()
            try await Recognition.recognizeOnce(frames(), settings, .system, { text, _, final in
                if final { live.append(text) }
            }, { _ in })
            print("Cohere live", engine, live)
            XCTAssertFalse(live.joined().isEmpty)
        }
    }
    #endif

    @MainActor func testMLXRecordingImport() async throws {
        guard let path = ProcessInfo.processInfo.environment["MEETING_TEST_IMPORT_PCM"] else {
            throw XCTSkip("Set MEETING_TEST_IMPORT_PCM to mono PCM16 speech")
        }
        let audio = try Data(contentsOf: URL(fileURLWithPath: path))
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".wav")
        try (Data.wavHeader(audio.count) + audio).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        for engine in [ASR.cohereMLXNano, .cohereMLX] {
            var s = Settings()
            s.asr = engine
            s.speech = "en-US"
            var output = [String]()
            s.nonStreamingVAD = true
            s.nonStreamingSegmentSeconds = 5
            try await AudioImport.transcribe(file, settings: s, progress: { _ in }, emit: { text, _, final in
                XCTAssertTrue(final)
                output.append(text)
            }, warn: { XCTFail($0) })
            XCTAssertFalse(output.joined().isEmpty)
        }
    }

    #if canImport(FluidAudio)
    @MainActor func testPacedDualChannel() async throws {
        guard let path = ProcessInfo.processInfo.environment["MEETING_COHERE_STREAM"] else { throw XCTSkip("Set MEETING_COHERE_STREAM to a 5+ second speech clip") }
        let audio = try Data(contentsOf: URL(fileURLWithPath: path))
        let env = ProcessInfo.processInfo.environment
        let engines: [ASR] = env["MEETING_TEST_MLX"] == "1" ? [.cohereMLXNano, .cohereMLX] : [.cohereNano, .cohere]
        for engine in engines {
            if let model = engine.localModel {
                try await MLXSpeech.worker(model).warm(model)
            } else {
                CohereSpeech.retainOnly(engine)
                try await CohereSpeech.warm(engine)
            }
            let start = Date()
            @MainActor @Sendable func channel(_ id: String) async throws {
                let (stream, feed) = AsyncStream<Frame>.makeStream()
                let source = Task {
                    defer { feed.finish() }
                    for i in stride(from: 0, to: audio.count, by: 3200) {
                        let end = min(i+3200, audio.count)
                        let seconds = Double(end) / 32000
                        try await Task.sleep(for: .seconds(max(0, seconds + start.timeIntervalSinceNow)))
                        feed.yield(Frame(data: audio.subdata(in: i..<end), end: seconds))
                    }
                }
                defer { source.cancel() }
                var previews = 0, finals = 0
                var settings = Settings()
                settings.asr = engine
                settings.nonStreamingVAD = env["MEETING_TEST_VAD"] == "1"
                try await CohereSpeech.run(stream, engine: engine, language: env["MEETING_TEST_LANG"] ?? "en-US",
                                           profile: settings.liveASRProfile, warn: { XCTFail($0) }) { text, _, final in
                    print("NonStreamingASR", engine, id, Date().timeIntervalSince(start), final, text)
                    if final { finals += 1 } else if !text.isEmpty { previews += 1 }
                }
                XCTAssertGreaterThan(previews, 0)
                XCTAssertGreaterThan(finals, 0)
            }
            async let mic: Void = channel("mic")
            async let system: Void = channel("system")
            _ = try await (mic, system)
        }
    }

    func testBenchmark() async throws {
        guard let path = ProcessInfo.processInfo.environment["MEETING_COHERE_PCM"] else { throw XCTSkip("Set MEETING_COHERE_PCM to 16 kHz mono PCM16") }
        let audio = try Data(contentsOf: URL(fileURLWithPath: path)).withUnsafeBytes { $0.bindMemory(to: Int16.self).map { Float($0) / 32768 } }
        for nano in [true, false] {
            let folder = Nemo.root.appendingPathComponent(nano ? "cohere-transcribe-2.0-nano-coreml" : "cohere-transcribe-2.0-coreml")
            for units in [MLComputeUnits.cpuAndNeuralEngine, .cpuAndGPU, .cpuOnly] {
                let pipeline = CoherePipeline()
                let models = try await CoherePipeline.loadModels(encoderDir: folder, decoderDir: folder, vocabDir: folder, model: nano ? .transcribe2Nano : .transcribe2, encoderComputeUnits: .cpuAndNeuralEngine, decoderComputeUnits: units, wordTimestamps: false)
                for i in 0..<4 {
                    let start = Date()
                    let result = try await pipeline.transcribe(audio: audio, models: models, language: .english)
                    print("CohereBench", nano, units.rawValue, i, Date().timeIntervalSince(start), result.text)
                    XCTAssertFalse(result.text.isEmpty)
                }
            }
        }
    }
    #endif
}
