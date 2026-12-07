import AVFoundation
import Speech

#if canImport(FluidAudio)
    import FluidAudio
#endif

struct Frame {
    let data: Data
    let end: Double
    var start: Double { max(0, end - Double(data.count) / 32000) }
}
typealias Emit = @MainActor (String, Double, Bool) -> Void
typealias Notice = @MainActor (String) -> Void

enum Recognition {
    static func install(_ code: String) async throws {
        guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: code)) else {
            throw Failure(tr("Apple Speech 不支持该语言", en: "Apple Speech does not support this language", fr: "Apple Speech ne prend pas en charge cette langue", es: "Apple Speech no admite este idioma"))
        }
        _ = try await AssetInventory.reserve(locale: locale)
        let t = SpeechTranscriber(locale: locale, preset: .progressiveTranscription)
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [t]) {
            try await request.downloadAndInstall()
        }
    }
    static func recognizeOnce(
        _ frames: AsyncStream<Frame>, _ settings: Settings, _ src: Source, _ emit: @escaping Emit,
        _ committed: @escaping @MainActor (Double) -> Void
    ) async throws {
        let lang = settings.language(src)
        switch settings.asr {
        case .apple:
            if lang == "auto" {
                try await automaticApple(frames, emit)
            } else {
                try await apple(frames, lang, emit)
            }
        case .qwenSmall, .qwenLarge:
            try await qwen(frames, model: settings.asr == .qwenSmall ? .small : .large, language: lang, emit: emit)
        case .soniox: try await Sockets.soniox(frames, settings, lang, emit, committed)
        case .mlx: try await MLXSpeech.run(frames, lang, emit)
        case .nemo: try await Nemo.run(frames, lang, emit)
        case .google, .groq, .whisper:
            var chunk = Utterance()
            func submit(_ frame: Frame) async throws {
                let text = try await batch(frame.data, settings, lang)
                if !text.clean.isEmpty { await emit(text, frame.start, true) }
                await committed(frame.end)
            }
            for await frame in frames {
                try Task.checkCancellation()
                if let piece = chunk.push(frame) { try await submit(piece) }
            }
            if let tail = chunk.flush() { try await submit(tail) }
        }
    }
    static func apple(_ frames: AsyncStream<Frame>, _ lang: String, _ emit: @escaping Emit) async throws {
        guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: lang)),
            await SpeechTranscriber.installedLocales.contains(locale)
        else { throw Failure(tr("请在设置中下载 Apple Speech 的 \(lang) 语言包", en: "Download the Apple Speech \(lang) pack in Settings", fr: "Télécharge le pack Apple Speech \(lang) dans les Réglages", es: "Descarga el paquete de Apple Speech \(lang) en Ajustes")) }
        let t = SpeechTranscriber(locale: locale, preset: .timeIndexedProgressiveTranscription)
        guard let fmt = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [t]) else {
            throw Failure(tr("语音模型不可用", en: "Speech model unavailable", fr: "Modèle vocal indisponible", es: "Modelo de voz no disponible"))
        }
        let analyzer = SpeechAnalyzer(modules: [t])
        let (inputs, feed) = AsyncStream<AnalyzerInput>.makeStream()
        let converter = Resampler()
        try await analyzer.prepareToAnalyze(in: fmt)
        try await analyzer.start(inputSequence: inputs)
        let results = Task {
            for try await result in t.results {
                let onset =
                    result.text.runs.compactMap { $0.audioTimeRange?.start.seconds }.first
                    ?? result.range.start.seconds
                await emit(String(result.text.characters), onset.isFinite ? max(0, onset) : 0, result.isFinal)
            }
        }
        do {
            var position: Int64 = 0
            for await frame in frames {
                try Task.checkCancellation()
                let b = try converter.convert(.pcm(frame.data), to: fmt)
                guard b.frameLength > 0 else { continue }
                let time = Int64(frame.start * fmt.sampleRate)
                if time - position > Int64(fmt.sampleRate / 10) { position = time }
                feed.yield(
                    AnalyzerInput(
                        buffer: b, bufferStartTime: CMTime(value: position, timescale: Int32(fmt.sampleRate))))
                position += Int64(b.frameLength)
            }
            for tail in try converter.drain() {
                feed.yield(
                    AnalyzerInput(
                        buffer: tail, bufferStartTime: CMTime(value: position, timescale: Int32(fmt.sampleRate))))
                position += Int64(tail.frameLength)
            }
            feed.finish()
            try await analyzer.finalizeAndFinishThroughEndOfInput()
            try await results.value
        } catch { feed.finish(); results.cancel(); await analyzer.cancelAndFinishNow(); throw error }
    }
    static func googleConfig(_ lang: String) -> JSON {
        let code =
            [
                "zh": "cmn-Hans-CN", "zh-CN": "cmn-Hans-CN", "zh-Hans": "cmn-Hans-CN", "en": "en-US", "fr": "fr-FR",
                "auto": "en-US",
            ][lang] ?? lang
        var config: JSON = [
            "encoding": "LINEAR16", "sampleRateHertz": 16000, "languageCode": code,
            "enableAutomaticPunctuation": true,
        ]
        if lang == "auto" {
            config["alternativeLanguageCodes"] = ["fr-FR", "cmn-Hans-CN"]; config["model"] = "default"
        }
        return config
    }
    static func batch(_ pcm: Data, _ s: Settings, _ lang: String) async throws -> String {
        if s.asr == .google {
            let config = googleConfig(lang)
            let result = try await GoogleAuth.shared.request(
                tr("转录", en: "Transcription", fr: "Transcription", es: "Transcripción", in: s.resolvedLanguage), s.primaryAccount,
                "https://speech.googleapis.com/" + (lang == "auto" ? "v1p1beta1" : "v1") + "/speech:recognize",
                ["config": config, "audio": ["content": pcm.base64EncodedString()]], timeout: 10)
            return (result["results"] as? [JSON] ?? []).compactMap {
                (($0["alternatives"] as? [JSON])?.first)?["transcript"] as? String
            }.joined(separator: " ")
        }
        let groq = s.asr == .groq
        let url = groq ? "https://api.groq.com/openai/v1/audio/transcriptions" : s.whisper
        let boundary = UUID().uuidString
        var data = Data()
        var fields = ["response_format": "json", "model": "whisper-large-v3-turbo"]
        if lang != "auto" || !groq { fields["language"] = lang.baseLanguage }
        for (k, v) in fields {
            data.add("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n")
        }
        data.add(
            "--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"speech.wav\"\r\nContent-Type: audio/wav\r\n\r\n"
        )
        data.append(.wavHeader(pcm.count)); data.append(pcm); data.add("\r\n--\(boundary)--\r\n")
        let headers = groq ? try Models.headers(.groq) : [:]
        let result = try await HTTP.send(
            HTTP.request(
                url, headers: headers, body: data, content: "multipart/form-data; boundary=" + boundary, timeout: 16
            ))
        guard let text = result["text"] as? String else { throw Failure(tr("转录响应缺少 text", en: "Transcription response missing text", fr: "Champ text absent de la réponse", es: "Falta el campo text en la respuesta")) }
        return text
    }
}
struct Utterance {
    private var buffer = Data(), end = 0.0, quiet = 0, speech = false
    mutating func push(_ frame: Frame) -> Frame? {
        buffer.append(frame.data); end = frame.end
        if frame.data.level > 0.002 { speech = true; quiet = 0 } else { quiet += frame.data.count }
        if !speech { buffer = Data(buffer.suffix(9600)); return nil }
        return quiet >= 16000 || buffer.count >= 128000 ? flush() : nil
    }
    mutating func flush() -> Frame? {
        defer { self = Utterance() }
        return speech ? Frame(data: buffer, end: end) : nil
    }
}
enum Nemo {
    static let root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Meeting Me/Models")
    static let marker = root.appendingPathComponent("nemotron.json")
    static var installed: Bool {
        guard let dir = try? Store.load(URL.self, marker) else { return false }
        return ["metadata.json", "tokenizer.json", "encoder.mlmodelc"].allSatisfy {
            FileManager.default.fileExists(atPath: dir.appendingPathComponent($0).path)
        }
    }
    static var missing: Failure {
        Failure(tr("此构建未包含 FluidAudio，请运行 scripts/enable-nemotron.sh 后重新构建。", en: "This build does not include FluidAudio. Run scripts/enable-nemotron.sh and rebuild.", fr: "Cette version n'inclut pas FluidAudio. Lance scripts/enable-nemotron.sh puis recompile.", es: "Esta compilación no incluye FluidAudio. Ejecuta scripts/enable-nemotron.sh y vuelve a compilar."))
    }
    #if canImport(FluidAudio)
        static let available = true
        typealias Engine = StreamingNemotronMultilingualAsrManager
        actor Pool {
            static let shared = Pool()
            var loading: Task<SharedNemotronMultilingualModels, Error>?
            func models() async throws -> SharedNemotronMultilingualModels {
                if let loading { return try await loading.value }
                let task = Task {
                    let dir = try Store.load(URL.self, marker)
                    return try await Engine.preloadShared(from: dir)
                }
                loading = task
                do { return try await task.value } catch { loading = nil; throw error }
            }
            func release() { loading = nil }
        }
        static func install(progress: @escaping @Sendable (Double) -> Void = { _ in }) async throws {
            try Store.prepare(root)
            if !installed {
                let dir = try await Engine.downloadVariant(
                    languageCode: "auto", chunkMs: 1120, to: root,
                    progressHandler: { progress($0.fractionCompleted) })
                try Store.save(dir, to: marker)
            }
            progress(1)
        }
        static func warm() async throws {
            _ = try await Pool.shared.models()
        }
        static func release() async { await Pool.shared.release() }
        static func run(_ frames: AsyncStream<Frame>, _ lang: String, _ emit: @escaping Emit) async throws {
            let engine = Engine()
            try await engine.loadFromShared(Pool.shared.models())
            await engine.setLanguage(lang == "auto" ? nil : lang)
            var start: Double?, quiet = 0, last = ""
            for await frame in frames {
                try Task.checkCancellation()
                let voiced = frame.data.level > 0.002
                if start == nil && voiced { start = frame.start }
                guard let time = start else { continue }
                quiet = voiced ? 0 : quiet + frame.data.count
                let samples = frame.data.withUnsafeBytes { $0.bindMemory(to: Int16.self).map { Float($0) / 32768 } }
                _ = try await engine.process(samples: samples)
                if quiet >= 25600 || frame.end - time >= 25 {
                    await emit(try await engine.finish(), time, true)
                    await engine.reset(); await engine.setLanguage(lang == "auto" ? nil : lang)
                    start = nil; last = ""
                } else {
                    let text = await engine.getPartialTranscript()
                    if text != last { await emit(text, time, false); last = text }
                }
            }
            if let start { await emit(try await engine.finish(), start, true) }
        }
    #else
        static let available = false
        static func install(progress: @escaping @Sendable (Double) -> Void = { _ in }) async throws {
            throw missing
        }
        static func warm() async throws { throw missing }
        static func run(_ frames: AsyncStream<Frame>, _ lang: String, _ emit: @escaping Emit) async throws {
            throw missing
        }
        static func release() async {}
    #endif
}
