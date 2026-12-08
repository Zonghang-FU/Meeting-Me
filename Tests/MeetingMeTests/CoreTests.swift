import AVFoundation
import Carbon.HIToolbox
import XCTest

@testable import MeetingMe

final class CoreTests: XCTestCase {
    func testCustomShortcutsPreserveLegacyAndDetectDuplicates() throws {
        var s = Settings()
        s.hotkeys[Action.question.rawValue] = 9
        s.shortcutStyle = 2
        XCTAssertEqual(Shortcut.label(.question, s), "⌃⌘0")
        XCTAssertEqual(Shortcut.binding(5, s).label, "⇧Esc")
        let grave = KeyBinding(key: kVK_ANSI_Grave, modifiers: shiftKey, name: "`")
        s.bindings["5"] = grave
        XCTAssertEqual(Shortcut.duplicate(.init(key: grave.key, modifiers: shiftKey, name: "~"), for: 10, in: s), 5)
        XCTAssertNil(Shortcut.duplicate(grave, for: 5, in: s))
        s.bindings["10"] = .disabled
        let saved = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(Shortcut.binding(5, saved), grave)
        XCTAssertFalse(Shortcut.binding(10, saved).enabled)
        XCTAssertEqual(Shortcut.label(.answer, saved), "⌃⌘2")
    }
    func testSpeechPacksOnlyShowCommonAndSelectedLanguages() {
        var s = Settings()
        s.speech = "auto"; s.micSpeech = ""; s.appleBackupLanguage = "en-GB"
        XCTAssertEqual(s.speechPacks, ["fr-FR", "en-US", "en-GB", "zh-CN"])
        s.micSpeech = "de-DE"; s.appleBackupLanguage = "de-DE"
        XCTAssertEqual(s.speechPacks, SpeechLanguages.common + ["de-DE"])
        s.appleBackupLanguage = "es-ES"
        XCTAssertEqual(s.speechPacks, SpeechLanguages.common + ["de-DE", "es-ES"])
        s.micSpeech = ""
        XCTAssertEqual(s.speechPacks, SpeechLanguages.common + ["es-ES"])
    }
    func testCompleteChronologyAndContext() throws {
        var s = Settings()
        s.uiLanguage = .zh
        s.prompts[Action.recap.rawValue] = "解释指代"
        let m = Meeting(context: "背景资料", files: [Attachment(name: "agenda.txt", text: "预算上限")])
        let lines = [
            Line(time: 1807.312, speaker: "我", text: "追问", partial: true),
            Line(time: 0, speaker: "对方", text: "最早的问题"),
        ]
        let prompt = try Prompt(.recap, settings: s, meeting: m, lines: lines, history: [], question: "")
        let data = try object(Data(prompt.user.utf8))
        let transcript = try XCTUnwrap(data["完整转录"] as? [String])
        XCTAssertEqual(transcript.count, 2)
        XCTAssertTrue(transcript[0].contains("对方  最早的问题"))
        XCTAssertTrue(transcript[1].contains("00:30:07.312] 我（转录中）"))
        XCTAssertTrue(prompt.user.contains("预算上限") && prompt.user.contains("背景资料"))
        XCTAssertTrue(prompt.user.contains("解释指代") && prompt.system.contains("简体中文"))
        XCTAssertTrue(
            try Prompt(.bilingual, settings: s, meeting: m, lines: [], history: [], question: "").system.contains(
                "英文版"))
    }
    func testMultilingualPromptsAndDefaults() throws {
        let m = Meeting(context: "Context note")
        let lines = [Line(time: 12, speaker: "Other · System", text: "What is the timeline?", partial: true)]
        let expectations: [(AppLanguage, String, String, String, String)] = [
            (.zh, "简体中文", "完整转录", "## 会议总结", "将输入忠实翻译成"),
            (.en, "Answer and explain in English".lowercased(), "full_transcript", "## Meeting Summary", "Translate the input faithfully"),
            (.fr, "en français", "transcription_complete", "## Compte rendu", "Traduis fidèlement"),
            (.es, "en español", "transcripcion_completa", "## Resumen detallado", "Traduce fielmente"),
        ]
        for (lang, policyToken, transcriptKey, summaryHeading, translatePrefix) in expectations {
            var s = Settings()
            s.uiLanguage = lang
            let prompt = try Prompt(.answer, settings: s, meeting: m, lines: lines, history: [], question: "")
            XCTAssertTrue(prompt.system.lowercased().contains(policyToken), lang.rawValue)
            XCTAssertTrue(prompt.user.lowercased().contains(policyToken.components(separatedBy: " ").last ?? policyToken), lang.rawValue)
            let data = try object(Data(prompt.user.utf8))
            XCTAssertNotNil(data[transcriptKey] as? [String], lang.rawValue)
            let summary = try Prompt(.summary, settings: s, meeting: m, lines: lines, history: [], question: "")
            XCTAssertTrue(summary.system.contains(summaryHeading), lang.rawValue)
            XCTAssertTrue(s.effectiveTranslationPrompt.contains(translatePrefix), lang.rawValue)
            for action in Action.allCases {
                XCTAssertFalse(action.title(in: lang).isEmpty)
                XCTAssertFalse(action.instruction(in: lang).isEmpty)
            }
            // Even with a custom prompt, both standard actions and summary must still enforce the UI language.
            s.prompts[Action.chat.rawValue] = "List key risks."
            s.prompts[Action.summary.rawValue] = "Summarize briefly."
            let customChat = try Prompt(.chat, settings: s, meeting: m, lines: lines, history: [], question: "Risks?")
            let customSummary = try Prompt(.summary, settings: s, meeting: m, lines: lines, history: [], question: "")
            XCTAssertTrue(customChat.system.lowercased().contains(policyToken), lang.rawValue)
            XCTAssertTrue(customChat.user.contains("List key risks."), lang.rawValue)
            XCTAssertTrue(customSummary.system.contains(summaryHeading), lang.rawValue)
            XCTAssertTrue(customSummary.system.contains("Summarize briefly."), lang.rawValue)
        }
        // A stored built-in default from another language or blank draft must not block switching UI language,
        // while a genuine custom prompt is preserved and still receives the UI-language enforcement rule.
        var switched = Settings()
        switched.uiLanguage = .en
        switched.prompts[Action.answer.rawValue] = Action.answer.instruction(in: .zh)
        XCTAssertEqual(switched.prompt(.answer), Action.answer.instruction(in: .en))
        switched.prompts[Action.custom.rawValue] = "   "
        XCTAssertEqual(switched.prompt(.custom), Action.custom.instruction(in: .en))
        switched.prompts[Action.custom.rawValue] = "Focus only on pricing terms."
        XCTAssertEqual(switched.prompt(.custom), "Focus only on pricing terms.")
        switched.uiLanguage = .zh
        XCTAssertTrue(switched.prompt(.answer).contains("简体中文"))
        XCTAssertEqual(switched.prompt(.custom), "Focus only on pricing terms.")
        let customZh = try Prompt(.custom, settings: switched, meeting: m, lines: lines, history: [], question: "")
        XCTAssertTrue(customZh.system.contains("简体中文"))
        XCTAssertTrue(customZh.user.contains("请务必使用简体中文回答"))
        XCTAssertTrue(customZh.user.contains("Focus only on pricing terms."))
        var custom = Settings()
        custom.uiLanguage = .fr
        custom.translationPrompt = "Custom prompt {target}"
        XCTAssertEqual(custom.effectiveTranslationPrompt, "Custom prompt {target}")
        XCTAssertTrue(L10n.isSwitchMessage("Switched to Apple offline translation"))
        XCTAssertTrue(L10n.isSwitchMessage("Basculé vers la traduction hors ligne Apple"))
        XCTAssertTrue(L10n.isSwitchMessage("Cambiado a traducción sin conexión de Apple"))
        XCTAssertTrue(L10n.isSwitchMessage("已切换至 Apple 离线翻译"))
    }
    func testModes() {
        XCTAssertEqual(Mode.room.sources, [.mic]); XCTAssertEqual(Mode.listen.sources, [.system])
        XCTAssertEqual(Mode.both.sources, [.system, .mic])
        XCTAssertFalse(Mode.room.speaker(.mic).contains("我"))
    }
    func testCodeIsCopyable() {
        let blocks = Block.parse("解释\n```python\n    return x\n```\n英文版\n```text\nBuild it.")
        XCTAssertEqual(blocks.count, 4); XCTAssertEqual(blocks[1].text, "    return x")
        XCTAssertEqual(blocks[1].language, "python"); XCTAssertEqual(blocks[3].text, "Build it.")
    }
    func testWavGapAndTail() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let writer = try Track(url)
        try writer.write(Data(repeating: 48, count: 3200), through: 1.1)
        try writer.close(at: 2)
        let audio = try AVAudioFile(forReading: url)
        XCTAssertEqual(audio.length, 32000)
        let file = try Data(contentsOf: url)
        XCTAssertEqual(file.count, 64044); XCTAssertEqual(file[44], 0); XCTAssertEqual(file[32044], 48)
    }
    func testStereoInputAndMeter() throws {
        let fmt = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2))
        let b = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: 4800))
        b.frameLength = 4800
        for i in 0..<4800 { b.floatChannelData![0][i] = 0.25; b.floatChannelData![1][i] = 0.25 }
        let mono = try Resampler().convert(b, to: pcmFormat)
        let data = Data(bytes: mono.int16ChannelData![0], count: Int(mono.frameLength) * 2)
        XCTAssertGreaterThan(data.level, 0.2); XCTAssertLessThan(data.level, 0.3)
        XCTAssertEqual(Data(count: 3200).level, 0)
    }
    func testBatchKeepsShortLastUtterance() {
        var u = Utterance()
        XCTAssertNil(u.push(Frame(data: Data(count: 3200), end: 0.1)))
        XCTAssertNil(u.flush())
        _ = u.push(Frame(data: Data(repeating: 25, count: 3200), end: 2))
        XCTAssertEqual(u.flush()?.data.count, 3200)
    }
    func testSonioxRevisions() {
        var parser = SonioxText()
        let first: [JSON] = [
            ["text": "hello ", "is_final": true, "start_ms": 1200], ["text": "there", "is_final": false],
        ]
        XCTAssertEqual(parser.receive(first, finished: false).first?.0, "hello there")
        let end = parser.receive([["text": "world", "is_final": true], ["text": "<end>"]], finished: false)
        XCTAssertEqual(end.first?.0, "hello world"); XCTAssertEqual(end.first?.1, 1.2);
        XCTAssertEqual(end.first?.2, true)
    }
    @MainActor func testTranslationFallbackReplaysAndStaysOffline() async {
        var s = Settings(); s.translator = .deepl
        var output = [String](), calls = 0, alerts = [String]()
        let captions = Captions(
            s, output: { text, _, _ in output.append(text) }, notice: { alerts.append($0) },
            local: { text, _ in "离线" + text },
            remote: { _, _ in
                calls += 1; throw Failure("断线")
            })
        for i in 1...3 { captions.accept(Line(time: Double(i), speaker: "系统", text: String(i))) }
        await captions.finish()
        XCTAssertEqual(calls, 1); XCTAssertEqual(output, ["离线1", "离线2", "离线3"]); XCTAssertEqual(alerts.count, 1)
    }
    @MainActor func testHiddenTranslationCancelsWithoutStartingFallback() async {
        var settings = Settings(); settings.translator = .deepl
        var requests = 0
        let started = expectation(description: "已开始翻译")
        let captions = Captions(
            settings, output: { _, _, _ in XCTFail("关闭后不应输出译文") },
            notice: { XCTFail($0) },
            local: { _, _ in
                XCTFail("取消不应触发离线请求"); return ""
            },
            remote: { _, _ in
                requests += 1; started.fulfill()
                try await Task.sleep(for: .seconds(2))
                return "迟到的译文"
            })
        captions.accept(Line(time: 0, speaker: "系统", text: "one"))
        captions.accept(Line(time: 1, speaker: "系统", text: "two"))
        await fulfillment(of: [started], timeout: 1)
        captions.cancel()
        await captions.finish()
        XCTAssertEqual(requests, 1)
    }
    func testModelFallbackPreservesImageAndEvidence() async throws {
        var s = Settings()
        s.routes = [
            .init(provider: .groq, model: "skip"), .init(provider: .gemini, model: "first", enabled: true),
            .init(provider: .custom, model: "second", enabled: true),
        ]
        let p = try Prompt(.solve, settings: s, meeting: Meeting(), lines: [], history: [], question: "")
        var tried = [String]()
        let result = try await Models.answer(
            s, p, Data([42]),
            call: { r, _, prompt, image in
                tried.append(r.model); XCTAssertEqual(prompt.user, p.user); XCTAssertEqual(image, Data([42]))
                if r.model == "first" { throw Failure("503") }
                return "成功"
            }, progress: { _ in })
        XCTAssertEqual(tried, ["first", "second"]); XCTAssertEqual(result.0, "成功")
    }
    func testLocalSpeechIntegration() async throws {
        guard let path = ProcessInfo.processInfo.environment["MEETING_TEST_PCM"] else {
            throw XCTSkip("需要本机语音包和测试 PCM")
        }
        var s = Settings()
        if ProcessInfo.processInfo.environment["MEETING_TEST_NEMO"] == "1" {
            s.asr = .nemo
            try await Nemo.install()
        }
        let pcm = try Data(contentsOf: URL(fileURLWithPath: path)) + Data(count: 40000)
        let (stream, feed) = AsyncStream<Frame>.makeStream()
        for i in stride(from: 0, to: pcm.count, by: 3200) {
            let stop = min(i + 3200, pcm.count)
            feed.yield(Frame(data: pcm.subdata(in: i..<stop), end: Double(stop) / 32000))
        }
        feed.finish()
        var final = ""
        try await Recognition.run(stream, s, .system, { text, _, done in if done { final += text } }, { _ in })
        print("Recognized", final)
        XCTAssertTrue(final.lowercased().contains("project"))
    }
    func testOfflineTranslationIntegration() async throws {
        guard ProcessInfo.processInfo.environment["MEETING_TEST_PCM"] != nil else { throw XCTSkip("需要英中离线包") }
        let result = try await Offline.shared.translate("Good morning. What is the next step?", Settings())
        print("Translated", result)
        XCTAssertTrue(result.unicodeScalars.contains { (0x4e00...0x9fff).contains($0.value) })
    }
}

final class RevisionTests: XCTestCase {
    func testDeltaCarriesStableHistoryAndCorrectedInterim() throws {
        var s = Settings()
        s.uiLanguage = .zh
        let m = Meeting(context: "PRIVATE_CONTEXT")
        let old = Line(time: 1, speaker: "我", text: "OLD")
        var interim = Line(time: 2, speaker: "对方", text: "DRAFT", partial: true)
        let first = try Prompt(
            .question, settings: s, meeting: m, lines: [old, interim], history: [], question: "")
        let reply = Reply(question: "问题", answer: "回答", model: "mock", turn: first.turn)
        interim.partial = false; interim.text = "CORRECTION"
        let late = Line(time: 0.5, speaker: "我", text: "LATE")
        let second = try Prompt(
            .answer, settings: s, meeting: m, lines: [old, interim, late], history: [reply], question: "")
        XCTAssertEqual(first.system, second.system)
        XCTAssertEqual(second.prior.first?.text, first.user)
        XCTAssertFalse(second.user.contains("PRIVATE_CONTEXT")); XCTAssertFalse(second.user.contains("OLD"))
        XCTAssertTrue(second.user.contains("CORRECTION")); XCTAssertTrue(second.user.contains("LATE"))
        XCTAssertTrue(second.user.contains("当前时间"))
        XCTAssertEqual(
            second.openAI(nil).compactMap { $0["role"] as? String }, ["system", "user", "assistant", "user"])
        XCTAssertEqual(second.gemini(nil).compactMap { $0["role"] as? String }, ["user", "model", "user"])
    }
    func testSummaryIsTranscriptOnlyAndExtractsTitle() throws {
        var m = Meeting(context: "PRIVATE_CONTEXT", files: [Attachment(name: "secret", text: "PRIVATE_FILE")])
        let reply = Reply(
            question: "PRIVATE_QUESTION", answer: "PRIVATE_ANSWER", model: "mock", image: "missing.jpg")
        let p = try Prompt(
            .summary, settings: Settings(), meeting: m, lines: [Line(time: 3, speaker: "我", text: "事实")],
            history: [reply], question: "PRIVATE_QUESTION")
        XCTAssertFalse(p.user.contains("PRIVATE")); XCTAssertTrue(p.user.contains("事实"))
        XCTAssertEqual(p.openAI(nil).count, 2)
        m.applySummary("# 项目计划\n\n## 摘要\n讨论里程碑")
        XCTAssertEqual(m.generatedTitle, "项目计划"); XCTAssertTrue(m.displayTitle.hasPrefix("项目计划"))
        XCTAssertEqual(Meeting.folderName(m.start).count, 23)
    }
    func testImageHistoryPreservesPrefix() throws {
        var m = Meeting()
        m.directory = "test-" + UUID().uuidString
        try Store.prepare(m.folder)
        defer { try? FileManager.default.removeItem(at: m.folder) }
        let first = try Prompt(.image, settings: Settings(), meeting: m, lines: [], history: [], question: "")
        let data = Data([0, 1, 2])
        try data.write(to: m.folder.appendingPathComponent("image.jpg"))
        let reply = Reply(question: "图", answer: "答", model: "mock", turn: first.turn, image: "image.jpg")
        let next = try Prompt(.chat, settings: Settings(), meeting: m, lines: [], history: [reply], question: "继续")
        XCTAssertEqual(
            try JSONSerialization.data(withJSONObject: first.openAI(data), options: .sortedKeys),
            try JSONSerialization.data(withJSONObject: Array(next.openAI(nil).prefix(2)), options: .sortedKeys))
        XCTAssertEqual(next.prior.first?.image, data)
    }
    func testGoogleLanguageConfig() {
        let config = Recognition.googleConfig("auto")
        XCTAssertEqual(config["alternativeLanguageCodes"] as? [String], ["fr-FR", "cmn-Hans-CN"])
        XCTAssertEqual(Recognition.googleConfig("zh-CN")["languageCode"] as? String, "cmn-Hans-CN")
        XCTAssertEqual(GoogleAuth.order(1), [1, 0])
    }
    func testCropRetinaAndEdges() {
        XCTAssertEqual(
            ScreenShot.crop(
                CGRect(x: 10, y: 20, width: 100, height: 80), screen: CGSize(width: 1000, height: 800),
                pixels: CGSize(width: 2000, height: 1600)), CGRect(x: 20, y: 1400, width: 200, height: 160))
    }
    @MainActor func testDrainDeadlineIsBounded() async {
        let task = Task {
            try? await Task.sleep(for: .seconds(5)); return ()
        }
        let complete = await waitForDrain(task, seconds: 0.03)
        XCTAssertFalse(complete); task.cancel()
    }
    func testDualAppleStreamsWithFormatChanges() async throws {
        guard let path = ProcessInfo.processInfo.environment["MEETING_TEST_PCM"] else { throw XCTSkip("需要测试 PCM") }
        let input = try Data(contentsOf: URL(fileURLWithPath: path))
        @Sendable func feed(_ src: Source) async throws -> String {
            let (stream, pipe) = AsyncStream<Frame>.makeStream()
            let back = Resampler(), forward = Resampler()
            for i in stride(from: 0, to: input.count, by: 3200) {
                let stop = min(i + 3200, input.count)
                let format = AVAudioFormat(
                    standardFormatWithSampleRate: i < input.count / 2 ? 48000 : 24000,
                    channels: i < input.count / 2 ? 2 : 1)!
                let original = try AVAudioPCMBuffer.pcm(input.subdata(in: i..<stop))
                let device = try forward.convert(original, to: format)
                let normalized = try back.convert(device, to: pcmFormat)
                let data = Data(bytes: normalized.int16ChannelData![0], count: Int(normalized.frameLength) * 2)
                pipe.yield(Frame(data: data, end: Double(stop) / 32000))
            }
            pipe.finish()
            var result = ""
            try await Recognition.run(
                stream, Settings(), src, { text, _, done in if done { result += text } }, { _ in })
            return result
        }
        async let system = feed(.system)
        async let mic = feed(.mic)
        let results = try await [system, mic]
        XCTAssertTrue(results.allSatisfy { $0.lowercased().contains("project") }, results.joined(separator: " / "))
    }
}

final class PerformanceTests: XCTestCase {
    func testCoreMLBenchmark() async throws { try await benchmark(mlx: false) }
    func testMLXBenchmark() async throws { try await benchmark(mlx: true) }
    private func benchmark(mlx: Bool) async throws {
        guard let file = ProcessInfo.processInfo.environment["MEETING_BENCH_PCM"] else {
            throw XCTSkip("本机推理性能测试")
        }
        let data = try Data(contentsOf: URL(fileURLWithPath: file))
        let load = Date()
        let name = mlx ? "MLX" : "CoreML"
        if mlx {
            guard MLXSpeech.installed else { throw XCTSkip("MLX 未安装") }
            _ = try await MLXSpeech.shared.call("benchmark", "open", "en-US")
            _ = try await MLXSpeech.shared.call("benchmark", "discard")
        } else {
            try await Nemo.warm()
        }
        print(name, "load", -load.timeIntervalSinceNow)
        for i in 0..<4 {
            let (frames, input) = AsyncStream<Frame>.makeStream()
            for start in stride(from: 0, to: data.count, by: 3200) {
                let end = min(start + 3200, data.count)
                input.yield(Frame(data: data.subdata(in: start..<end), end: Double(end) / 32000))
            }
            input.finish()
            let t = Date()
            var first: Double?, chars = 0
            let collect: Emit = { text, _, _ in
                if first == nil && !text.isEmpty { first = -t.timeIntervalSinceNow }
                chars = text.count
            }
            if mlx {
                try await MLXSpeech.run(frames, "en-US", collect)
            } else {
                try await Nemo.run(frames, "en-US", collect)
            }
            print(name, "run", i, -t.timeIntervalSinceNow, first ?? -1, chars)
            XCTAssertGreaterThan(chars, 0)
        }
    }
}

final class ReliabilityTests: XCTestCase {
    func testTranslationPolicyAndRouteSelection() {
        var s = Settings()
        XCTAssertNil(s.translation(for: .mic))
        s.mode = .room; s.translator = .live
        XCTAssertEqual(s.translation(for: .mic)?.translator, .apple)
        XCTAssertNil(s.translation(for: .system))
        s.translatedLines = 0; XCTAssertNil(s.translation(for: .mic))
        s.translatedLines = 2; s.windowTranslation = false; XCTAssertNil(s.translation(for: .mic))
        s.routes = [
            .init(provider: .groq, model: "A", enabled: true), .init(provider: .custom, model: "B", enabled: true),
        ]
        s.preferredRoute = s.routes[1].id
        XCTAssertEqual(s.prioritized.enabledRoutes.map(\.model), ["B", "A"])
        XCTAssertEqual(s.routes.map(\.model), ["A", "B"])
    }
    func testCallInterruptionMarkersBetweenRealSamples() throws {
        var delivered = Data()
        let pipe = try AudioPipe(
            url: nil, origin: ProcessInfo.processInfo.systemUptime,
            deliver: { data, _ in delivered.append(data) }, error: { XCTFail($0) })
        var d = pcmFormat.streamDescription.pointee
        d.mSampleRate = .nan
        XCTAssertNil(CapturePCM(d))
        d = pcmFormat.streamDescription.pointee
        d.mBytesPerFrame = 0
        XCTAssertNil(CapturePCM(d))
        XCTAssertNil(CapturePCM(AudioStreamBasicDescription()))
        var marker: CMSampleBuffer?
        XCTAssertEqual(
            CMSampleBufferCreateReady(
                allocator: nil, dataBuffer: nil, formatDescription: nil,
                sampleCount: 0, sampleTimingEntryCount: 0, sampleTimingArray: nil, sampleSizeEntryCount: 0,
                sampleSizeArray: nil, sampleBufferOut: &marker), noErr)
        let interruption = try XCTUnwrap(marker)
        // A nonempty marker with a description also passed the old validation.
        var metadata: CMFormatDescription?
        XCTAssertEqual(
            CMFormatDescriptionCreate(
                allocator: nil, mediaType: kCMMediaType_Metadata,
                mediaSubType: 0, extensions: nil, formatDescriptionOut: &metadata), noErr)
        var nonAudio: CMSampleBuffer?
        XCTAssertEqual(
            CMSampleBufferCreateReady(
                allocator: nil, dataBuffer: nil, formatDescription: metadata,
                sampleCount: 1, sampleTimingEntryCount: 0, sampleTimingArray: nil, sampleSizeEntryCount: 0,
                sampleSizeArray: nil, sampleBufferOut: &nonAudio), noErr)
        let event = try XCTUnwrap(nonAudio)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: pcmFormat, frameCapacity: 1600))
        buffer.frameLength = 1600
        buffer.int16ChannelData![0].update(repeating: 8192, count: 1600)
        for i in 0..<20 {
            var sample: CMSampleBuffer?
            var timing = CMSampleTimingInfo(
                duration: CMTime(value: 1, timescale: 16000),
                presentationTimeStamp: CMTime(value: Int64(i * 1600), timescale: 16000), decodeTimeStamp: .invalid)
            var size = 2
            XCTAssertEqual(
                CMSampleBufferCreate(
                    allocator: nil, dataBuffer: nil, dataReady: false,
                    makeDataReadyCallback: nil, refcon: nil, formatDescription: pcmFormat.formatDescription,
                    sampleCount: 1600, sampleTimingEntryCount: 1, sampleTimingArray: &timing,
                    sampleSizeEntryCount: 1,
                    sampleSizeArray: &size, sampleBufferOut: &sample), noErr)
            let valid = try XCTUnwrap(sample)
            pipe.accept(valid)  // not ready
            XCTAssertEqual(
                CMSampleBufferSetDataBufferFromAudioBufferList(
                    valid, blockBufferAllocator: nil, blockBufferMemoryAllocator: nil, flags: 0,
                    bufferList: buffer.audioBufferList), noErr)
            XCTAssertEqual(CMSampleBufferSetDataReady(valid), noErr)
            pipe.accept(valid)
            pipe.accept(interruption)
            pipe.accept(event)
            CMSampleBufferInvalidate(valid)
            pipe.accept(valid)
        }
        try pipe.close(2)
        XCTAssertEqual(delivered.count, 64000)
        XCTAssertGreaterThan(delivered.level, 0.2)
    }
    func testHardwareBuffersAcrossRepeatedRouteChanges() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        var delivered = Data()
        let pipe = try AudioPipe(
            url: url, origin: ProcessInfo.processInfo.systemUptime,
            deliver: { samples, _ in delivered.append(samples) }, error: { XCTFail($0) })
        for i in 0..<80 {
            let stereo = i.isMultiple(of: 2)
            let rate = stereo ? 48000 : 16000
            let fmt = try XCTUnwrap(
                AVAudioFormat(standardFormatWithSampleRate: Double(rate), channels: stereo ? 2 : 1))
            let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: UInt32(rate / 10)))
            buffer.frameLength = buffer.frameCapacity
            for c in 0..<Int(fmt.channelCount) {
                buffer.floatChannelData![c].update(repeating: 0.25, count: Int(buffer.frameLength))
            }
            // A late buffer carrying the old layout must be rejected safely.
            let wrong = try XCTUnwrap(
                AVAudioFormat(standardFormatWithSampleRate: Double(rate), channels: stereo ? 1 : 2))
            pipe.accept(buffer.audioBufferList, try XCTUnwrap(CapturePCM(wrong.streamDescription.pointee)))
            pipe.accept(buffer.audioBufferList, try XCTUnwrap(CapturePCM(fmt.streamDescription.pointee)))
        }
        try pipe.close(8)
        XCTAssertGreaterThan(delivered.level, 0.2)
        XCTAssertEqual(delivered.count, 8 * 32000)
        XCTAssertEqual(try AVAudioFile(forReading: url).length, 128000)
    }
    func testDeviceDeadlineAndLateCompletion() async throws {
        let t = Date()
        do {
            try await connectWithDeadline(seconds: 0.04) { try await Task.sleep(for: .seconds(2)) }
            XCTFail("Expected timeout")
        } catch { XCTAssertLessThan(-t.timeIntervalSinceNow, 1) }
        try await connectWithDeadline(seconds: 1) {}
    }
    func testImportWaveformAndExport() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Store.prepare(dir); defer { try? FileManager.default.removeItem(at: dir) }
        let src = dir.appendingPathComponent("input.wav"), dest = dir.appendingPathComponent("output.wav")
        let track = try Track(src)
        try track.write(Data(repeating: 45, count: 16000), through: 1)
        try track.close(at: 2)
        let duration = try await AudioImport.normalize(src, to: dest) { _ in }
        XCTAssertEqual(duration, 2, accuracy: 0.02)
        let peaks = try Peaks.read([dest], bins: 8)
        XCTAssertEqual(peaks.count, 8); XCTAssertEqual(peaks[0], 0); XCTAssertGreaterThan(peaks[3], 0)
        let export = TranscriptExport.text([
            .init(time: 61.25, speaker: "我", text: "后"), .init(time: 0, speaker: "对方", text: "前"),
        ])
        XCTAssertEqual(export, "[00:00:00.000] 对方  前\n[00:01:01.250] 我  后")
    }
    func testStorageSeparatesSettingsAndMeetings() {
        XCTAssertEqual(Store.preferences.deletingLastPathComponent().lastPathComponent, "Settings")
        XCTAssertEqual(Store.draft.deletingLastPathComponent().lastPathComponent, "Settings")
        XCTAssertEqual(Meeting().folder.deletingLastPathComponent().lastPathComponent, "Meetings")
        XCTAssertNotEqual(Store.settingsDirectory.standardizedFileURL, Store.meetingsDirectory.standardizedFileURL)
    }
    func testLyricsActiveLineSelectionAndAutoScrollRules() {
        let l1 = Line(time: 5.0, speaker: "Other", text: "First")
        let l2 = Line(time: 12.5, speaker: "Me", text: "Second")
        let l3 = Line(time: 20.0, speaker: "Other", text: "Third")
        let l4 = Line(time: 30.0, speaker: "Me", text: "Fourth")
        let lines = [l1, l2, l3, l4]

        XCTAssertNil(LyricsSync.activeLineID(in: [], at: 10))
        XCTAssertNil(LyricsSync.activeLineID(in: lines, at: 0))
        XCTAssertEqual(LyricsSync.activeLineID(in: lines, at: 5.0), l1.id)
        XCTAssertEqual(LyricsSync.activeLineID(in: lines, at: 12.46), l2.id)
        XCTAssertEqual(LyricsSync.activeLineID(in: lines, at: 19.0), l2.id)
        XCTAssertEqual(LyricsSync.activeLineID(in: lines, at: 20.0), l3.id)
        XCTAssertEqual(LyricsSync.activeLineID(in: lines, at: 99.0), l4.id)

        // Viewport height 300: l1 (0..80), l2 (90..170), l3 (220..295 = last visible row), l4 off-screen.
        let frames: [UUID: CGRect] = [
            l1.id: CGRect(x: 0, y: 10, width: 500, height: 70),
            l2.id: CGRect(x: 0, y: 90, width: 500, height: 70),
            l3.id: CGRect(x: 0, y: 220, width: 500, height: 75),
        ]
        // Inside viewport and above last visible row -> stay still (no scroll).
        XCTAssertFalse(LyricsSync.shouldAutoScroll(activeID: l1.id, lines: lines, rowFrames: frames, viewportHeight: 300))
        XCTAssertFalse(LyricsSync.shouldAutoScroll(activeID: l2.id, lines: lines, rowFrames: frames, viewportHeight: 300))
        // On last visible row with more lines below (l4) -> auto-scroll!
        XCTAssertTrue(LyricsSync.shouldAutoScroll(activeID: l3.id, lines: lines, rowFrames: frames, viewportHeight: 300))
        // Off-screen row -> auto-scroll!
        XCTAssertTrue(LyricsSync.shouldAutoScroll(activeID: l4.id, lines: lines, rowFrames: frames, viewportHeight: 300))

        // If l4 is the final line of the transcript and fully visible at bottom -> no need to scroll further.
        let bottomFrames: [UUID: CGRect] = [
            l3.id: CGRect(x: 0, y: 120, width: 500, height: 70),
            l4.id: CGRect(x: 0, y: 210, width: 500, height: 70),
        ]
        XCTAssertFalse(
            LyricsSync.shouldAutoScroll(activeID: l4.id, lines: lines, rowFrames: bottomFrames, viewportHeight: 300))

        // Clipped row at top or bottom -> auto-scroll!
        let clippedFrames: [UUID: CGRect] = [
            l1.id: CGRect(x: 0, y: -20, width: 500, height: 70),
            l2.id: CGRect(x: 0, y: 60, width: 500, height: 70),
        ]
        XCTAssertTrue(
            LyricsSync.shouldAutoScroll(activeID: l1.id, lines: lines, rowFrames: clippedFrames, viewportHeight: 300))
    }
    func testOnlyLiveTranslateCanDisableHistorySaving() {
        var s = Settings()
        XCTAssertTrue(s.saveListenHistory)
        XCTAssertTrue(s.shouldSaveCurrentMeeting)
        s.saveListenHistory = false
        s.mode = .both
        XCTAssertTrue(s.shouldSaveCurrentMeeting)
        s.mode = .room
        XCTAssertTrue(s.shouldSaveCurrentMeeting)
        s.mode = .listen
        XCTAssertFalse(s.shouldSaveCurrentMeeting)
        s.saveListenHistory = true
        XCTAssertTrue(s.shouldSaveCurrentMeeting)
    }
    func testInactivityAutoStopCountdownCancelBusyAndDisable() {
        var guardState = InactivityAutoStop()
        guardState.start(at: 100)

        // Still within 5-minute inactivity window.
        var res = guardState.evaluate(at: 399, timeoutMinutes: 5, busy: false)
        XCTAssertNil(res.remaining); XCTAssertFalse(res.shouldStop)

        // Exactly 5 minutes of inactivity -> starts 60-second countdown.
        res = guardState.evaluate(at: 400, timeoutMinutes: 5, busy: false)
        XCTAssertEqual(res.remaining, 60); XCTAssertFalse(res.shouldStop)

        res = guardState.evaluate(at: 430, timeoutMinutes: 5, busy: false)
        XCTAssertEqual(res.remaining, 30); XCTAssertFalse(res.shouldStop)

        // User cancels / activity occurs -> clears countdown and resets 5-minute clock.
        guardState.noteActivity(at: 435)
        res = guardState.evaluate(at: 734, timeoutMinutes: 5, busy: false)
        XCTAssertNil(res.remaining); XCTAssertFalse(res.shouldStop)

        // Busy waiting on LLM keeps meeting alive and prevents countdown.
        res = guardState.evaluate(at: 750, timeoutMinutes: 5, busy: true)
        XCTAssertNil(res.remaining); XCTAssertFalse(res.shouldStop)

        // Custom 2-minute timeout reaches countdown and completes after 60s.
        res = guardState.evaluate(at: 870, timeoutMinutes: 2, busy: false)
        XCTAssertEqual(res.remaining, 60); XCTAssertFalse(res.shouldStop)
        res = guardState.evaluate(at: 929.5, timeoutMinutes: 2, busy: false)
        XCTAssertEqual(res.remaining, 1); XCTAssertFalse(res.shouldStop)
        res = guardState.evaluate(at: 930, timeoutMinutes: 2, busy: false)
        XCTAssertNil(res.remaining); XCTAssertTrue(res.shouldStop)

        // Setting timeoutMinutes = 0 disables auto-stop even mid-countdown.
        guardState.start(at: 1000)
        res = guardState.evaluate(at: 1300, timeoutMinutes: 5, busy: false)
        XCTAssertEqual(res.remaining, 60)
        res = guardState.evaluate(at: 1310, timeoutMinutes: 0, busy: false)
        XCTAssertNil(res.remaining); XCTAssertFalse(res.shouldStop)
    }
    func testEchoCancellerSuppressesDelayedEchoAndPreservesNearEndSpeech() throws {
        guard EchoCanceller.available else { throw XCTSkip("MeetingMeAEC3 not linked in this build") }
        let aec = EchoCanceller(enableNoiseSuppression: true)
        let sampleRate = 16_000
        let totalSeconds = 4
        let totalSamples = sampleRate * totalSeconds
        let delaySamples = 640  // 40 ms acoustic speaker-to-mic delay

        // Deterministic speech-band broadband signal for far-end speaker playback.
        var rng: UInt64 = 0x1234_5678_9ABC_DEF0
        func nextUnit() -> Double {
            rng = rng &* 6364136223846793005 &+ 1442695040888963407
            let val = Double((rng >> 33) & 0x7FFF_FFFF) / Double(0x7FFF_FFFF)
            return val * 2.0 - 1.0
        }
        var farEnd = [Int16](repeating: 0, count: totalSamples)
        var lp = 0.0
        for i in 0..<totalSamples {
            let t = Double(i) / Double(sampleRate)
            // Speech-like amplitude envelope + filtered broadband excitation.
            let env = 0.55 + 0.45 * sin(2.0 * .pi * 3.2 * t)
            lp = 0.72 * lp + 0.28 * nextUnit()
            let sample = (lp * 18_000.0 + sin(2.0 * .pi * 410.0 * t) * 4_000.0) * env
            farEnd[i] = Int16(max(-32767.0, min(32767.0, sample)))
        }

        // Mic captures 55% delayed echo for 0..4s, plus strong near-end speech during 3..4s.
        var micRaw = [Int16](repeating: 0, count: totalSamples)
        var nearLp = 0.0
        for i in 0..<totalSamples {
            let echo = i >= delaySamples ? Double(farEnd[i - delaySamples]) * 0.55 : 0.0
            var near = 0.0
            if i >= sampleRate * 3 {
                let t = Double(i) / Double(sampleRate)
                nearLp = 0.65 * nearLp + 0.35 * nextUnit()
                near = nearLp * 14_000.0 + sin(2.0 * .pi * 260.0 * t) * 8_000.0
            }
            micRaw[i] = Int16(max(-32767.0, min(32767.0, echo + near)))
        }

        // Stream in 20 ms chunks (320 samples) matching real Core Audio callbacks.
        let chunkSamples = 320
        var cleaned = [Int16]()
        cleaned.reserveCapacity(totalSamples)
        for start in stride(from: 0, to: totalSamples, by: chunkSamples) {
            let end = min(start + chunkSamples, totalSamples)
            let time = Double(end) / Double(sampleRate)
            let renderData = farEnd[start..<end].withUnsafeBytes { Data($0) }
            let micData = micRaw[start..<end].withUnsafeBytes { Data($0) }
            aec.feedRender(renderData, endTime: time)
            let out = aec.processCapture(micData, endTime: time)
            out.withUnsafeBytes { raw in
                cleaned.append(contentsOf: raw.bindMemory(to: Int16.self))
            }
        }
        let tail = aec.flushCapture(endTime: Double(totalSeconds))
        tail.withUnsafeBytes { raw in
            cleaned.append(contentsOf: raw.bindMemory(to: Int16.self))
        }
        XCTAssertEqual(cleaned.count, totalSamples)

        func rms(_ slice: ArraySlice<Int16>) -> Double {
            let sum = slice.reduce(0.0) { $0 + Double($1) * Double($1) }
            return sqrt(sum / Double(max(1, slice.count)))
        }
        // Converged pure-echo segment (1.5s .. 2.9s): echo must be heavily suppressed (>12 dB).
        let rawEchoRMS = rms(micRaw[(sampleRate * 3 / 2)..<(sampleRate * 29 / 10)])
        let cleanEchoRMS = rms(cleaned[(sampleRate * 3 / 2)..<(sampleRate * 29 / 10)])
        XCTAssertLessThan(cleanEchoRMS, rawEchoRMS * 0.25, "Expected >12 dB AEC3 echo suppression; raw=\(rawEchoRMS), clean=\(cleanEchoRMS)")

        // Double-talk segment (3.1s .. 3.9s): near-end speech must remain clearly audible.
        let doubleTalkRMS = rms(cleaned[(sampleRate * 31 / 10)..<(sampleRate * 39 / 10)])
        XCTAssertGreaterThan(doubleTalkRMS, cleanEchoRMS * 3.0, "Expected near-end speech preserved during double-talk")
    }
    func testWebSearchRoutingPriorityAndRequestPayloads() throws {
        var s = Settings()
        let groq = ModelRoute(provider: .groq, model: "llama-3.3-70b", enabled: true)
        let gemini = ModelRoute(provider: .gemini, model: "gemini-2.5-flash", enabled: true)
        let deepseek = ModelRoute(provider: .deepseek, model: "deepseek-flash", enabled: true)
        let custom = ModelRoute(provider: .custom, model: "qwen3", enabled: true)
        s.routes = [groq, gemini, deepseek, custom]

        // When current route is Groq (no web search), DeepSeek is prioritized over Gemini.
        s.preferredRoute = groq.id
        XCTAssertEqual(s.webSearchPreferredRoute?.id, deepseek.id)
        XCTAssertEqual(s.prioritized(webSearch: true).routes.map(\.provider), [.deepseek, .gemini])

        // When current route is already Gemini, keep Gemini first and fall back to DeepSeek.
        s.preferredRoute = gemini.id
        XCTAssertEqual(s.webSearchPreferredRoute?.id, gemini.id)
        XCTAssertEqual(s.prioritized(webSearch: true).routes.map(\.provider), [.gemini, .deepseek])

        // When neither DeepSeek nor Gemini is enabled, no web-search route exists.
        s.routes = [groq, custom]
        XCTAssertNil(s.webSearchPreferredRoute)
        XCTAssertTrue(s.prioritized(webSearch: true).enabledRoutes.isEmpty)

        // Verify official REST payload schemas for Gemini and DeepSeek.
        let prompt = try Prompt(.chat, settings: s, meeting: Meeting(), lines: [], history: [], question: "Latest news?")
        let geminiOff = Models.requestBody(gemini, prompt, nil, webSearch: false)
        XCTAssertNil(geminiOff["tools"])
        let geminiOn = Models.requestBody(gemini, prompt, nil, webSearch: true)
        let geminiTools = try XCTUnwrap(geminiOn["tools"] as? [JSON])
        XCTAssertEqual(geminiTools.count, 1)
        XCTAssertNotNil(geminiTools[0]["google_search"] as? JSON)

        let deepseekOff = Models.requestBody(deepseek, prompt, nil, webSearch: false)
        XCTAssertNil(deepseekOff["tools"])
        let deepseekOn = Models.requestBody(deepseek, prompt, nil, webSearch: true)
        let deepseekTools = try XCTUnwrap(deepseekOn["tools"] as? [JSON])
        XCTAssertEqual(deepseekTools.compactMap { $0["type"] as? String }, ["deepseek_web_search", "deepseek_read_url"])
    }
    func testMultiModelTogglePerProvider() {
        var s = Settings()
        // Default routes have one empty placeholder per provider.
        s.toggleModel("gemini-2.5-flash", for: .gemini)
        XCTAssertEqual(s.selectedModels(for: .gemini), ["gemini-2.5-flash"])
        XCTAssertEqual(s.routes.filter { $0.provider == .gemini }.count, 1)
        XCTAssertTrue(s.routes.first { $0.provider == .gemini }?.enabled == true)

        // Adding a second and third model for the same provider creates enabled routes without overwriting.
        s.toggleModel("gemini-2.5-pro", for: .gemini)
        s.toggleModel("gemini-2.0-flash", for: .gemini)
        XCTAssertEqual(s.selectedModels(for: .gemini), ["gemini-2.5-flash", "gemini-2.5-pro", "gemini-2.0-flash"])
        XCTAssertEqual(s.routes.filter { $0.provider == .gemini }.count, 3)

        // Unchecking one removes only that route.
        s.toggleModel("gemini-2.5-pro", for: .gemini)
        XCTAssertEqual(s.selectedModels(for: .gemini), ["gemini-2.5-flash", "gemini-2.0-flash"])
        XCTAssertEqual(s.routes.filter { $0.provider == .gemini }.count, 2)

        // Unchecking down to zero leaves one disabled placeholder row for that provider.
        s.toggleModel("gemini-2.5-flash", for: .gemini)
        s.toggleModel("gemini-2.0-flash", for: .gemini)
        XCTAssertTrue(s.selectedModels(for: .gemini).isEmpty)
        XCTAssertEqual(s.routes.filter { $0.provider == .gemini }.count, 1)
        XCTAssertEqual(s.routes.first { $0.provider == .gemini }?.enabled, false)
    }
    func testIndependentFontSizesAndProportionalCodeSize() {
        var s = Settings()
        s.fontSize = 15
        s.subtitleFontSize = 24
        XCTAssertEqual(s.effectiveFontSize(subtitles: false), 15)
        XCTAssertEqual(s.effectiveFontSize(subtitles: true), 24)
        XCTAssertGreaterThan(
            CaptionMetrics.height(s, subtitles: true),
            CaptionMetrics.height(s, subtitles: false))
        XCTAssertEqual(RichAnswer.codeFontSize(for: 15), 12)
        XCTAssertEqual(RichAnswer.codeFontSize(for: 20), 16)
        XCTAssertEqual(RichAnswer.codeFontSize(for: 12), 10)
        XCTAssertLessThan(RichAnswer.codeFontSize(for: 15), 15)
    }
    func testRealFileRecognitionAndMLX() async throws {
        guard let path = ProcessInfo.processInfo.environment["MEETING_TEST_PCM"] else { throw XCTSkip("需要测试 PCM") }
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        try (Data.wavHeader(data.count) + data).write(to: url)
        for backend in MLXSpeech.installed ? [ASR.apple, .mlx] : [.apple] {
            var s = Settings(); s.asr = backend
            var output = ""
            try await AudioImport.transcribe(
                url, settings: s, progress: { _ in }, emit: { text, _, done in if done { output += text } },
                warn: { XCTFail($0) })
            XCTAssertTrue(output.lowercased().contains("project"), backend.rawValue)
        }
    }
}
