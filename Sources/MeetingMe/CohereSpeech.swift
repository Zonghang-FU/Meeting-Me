import SwiftUI
import CryptoKit
#if canImport(FluidAudio)
import FluidAudio
import CoreML
#endif

struct CohereFiles: Decodable {
    struct Asset: Decodable {
        let path: String
        let size: Int
        let sha256: String
    }
    let base: URL
    let files: [Asset]

    static func name(_ engine: ASR) -> String {
        engine == .cohereNano ? "cohere-transcribe-2.0-nano-coreml" : "cohere-transcribe-2.0-coreml"
    }

    static func folder(_ engine: ASR) -> URL { Nemo.root.appendingPathComponent(name(engine)) }

    static func manifest(_ engine: ASR) throws -> Self {
        guard let url = Bundle.main.url(forResource: name(engine), withExtension: "json") else {
            #if DEBUG
            let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            return try Store.load(Self.self, root.appendingPathComponent("Resources/\(name(engine)).json"))
            #else
            throw Failure("Missing \(name(engine)).json")
            #endif
        }
        return try Store.load(Self.self, url)
    }

    func installed(at folder: URL) -> Bool {
        !files.isEmpty && files.allSatisfy {
            (try? folder.appendingPathComponent($0.path).resourceValues(forKeys: [.fileSizeKey]).fileSize) == $0.size
        }
    }

    func install(at folder: URL, progress: @escaping @MainActor (String) -> Void) async throws {
        let fm = FileManager.default
        for (index, asset) in files.enumerated() {
            try Task.checkCancellation()
            await progress("\(index+1)/\(files.count) · \(asset.size / 1_000_000) MB")
            let destination = folder.appendingPathComponent(asset.path)
            func verify(_ url: URL) throws -> Bool {
                guard (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) == asset.size else { return false }
                let handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                var hash = SHA256()
                while let data = try handle.read(upToCount: 1024 * 1024), !data.isEmpty {
                    try Task.checkCancellation()
                    hash.update(data: data)
                }
                return hash.finalize().map { String(format: "%02x", $0) }.joined() == asset.sha256
            }
            if try verify(destination) { continue }
            let (temp, response) = try await URLSession.shared.download(from: base.appendingPathComponent(asset.path))
            defer { try? fm.removeItem(at: temp) }
            guard (response as? HTTPURLResponse)?.statusCode == 200, try verify(temp) else {
                throw Failure("Cohere · SHA-256 · \(asset.path)")
            }
            try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            if fm.fileExists(atPath: destination.path) { _ = try fm.replaceItemAt(destination, withItemAt: temp) }
            else { try fm.moveItem(at: temp, to: destination) }
        }
    }
}

@MainActor final class CohereDownload: ObservableObject {
    static let shared = CohereDownload()
    @Published var status = [ASR: String]()
    @Published var running = Set<ASR>()
    private var tasks = [ASR: Task<Void, Never>]()
    private var selected: ASR?
    @Published private(set) var warming: ASR?
    @Published private(set) var prepared: ASR?
    private var warmTask: Task<Void, Never>?

    func select(_ engine: ASR) {
        #if canImport(FluidAudio)
        selected = engine
        warmTask?.cancel()
        prepared = nil
        warming = nil
        CohereSpeech.retainOnly(engine)
        guard engine.isCohereCoreML,
              (try? CohereFiles.manifest(engine).installed(at: CohereFiles.folder(engine))) == true else { return }
        warming = engine
        warmTask = Task {
            do {
                try Task.checkCancellation()
                try await CohereSpeech.warm(engine)
                guard !Task.isCancelled else { return }
                prepared = engine
                status[engine] = nil
            } catch {
                guard !Task.isCancelled else { return }
                status[engine] = error.localizedDescription
            }
            warming = nil
        }
        #endif
    }

    func cancel(_ engine: ASR) { tasks[engine]?.cancel() }
    func start(_ engine: ASR) {
        guard running.insert(engine).inserted else { return }
        tasks[engine] = Task {
            defer { running.remove(engine); tasks[engine] = nil }
            do {
                try await CohereFiles.manifest(engine).install(at: CohereFiles.folder(engine)) { self.status[engine] = $0 }
                status[engine] = nil
                if selected == engine { select(engine) }
            } catch { status[engine] = Task.isCancelled ? nil : error.localizedDescription }
        }
    }
}

struct CohereControls: View {
    let engine: ASR
    let lang: AppLanguage
    @ObservedObject private var download = CohereDownload.shared

    var body: some View {
        let files = try? CohereFiles.manifest(engine)
        let ready = files?.installed(at: CohereFiles.folder(engine)) == true
        HStack {
            Text(engine == .cohereNano ? "Core ML · INT8 · 454 MB" : "Core ML · FP16 · 4.26 GB")
            Spacer()
            if download.running.contains(engine) {
                ProgressView().controlSize(.small)
                Button(tr("取消", en: "Cancel", fr: "Annuler", es: "Cancelar", in: lang)) { download.cancel(engine) }
            } else if download.warming == engine {
                ProgressView().controlSize(.small)
                Text(tr("正在预热", en: "Warming up", fr: "Préchauffage", es: "Preparando", in: lang))
            } else if download.prepared == engine {
                Label(tr("已就绪", en: "Ready", fr: "Prêt", es: "Listo", in: lang), systemImage: "checkmark.circle.fill")
            } else if ready {
                Label(tr("已下载", en: "Installed", fr: "Installé", es: "Instalado", in: lang), systemImage: "checkmark.circle")
            } else {
                Button(tr("下载模型", en: "Download model", fr: "Télécharger", es: "Descargar", in: lang)) { download.start(engine) }
            }
        }
        if let message = download.status[engine] { Text(message).font(.caption) }
        Text(tr("支持自动识别 · 首次加载需要编译模型", en: "Auto-detection supported · Core ML compiles on first use",
                fr: "Détection automatique · Compilation au premier lancement", es: "Detección automática · Compilación en el primer uso", in: lang)
            + "\nEN · ZH · FR · ES · DE · IT · PT · NL · PL · EL · AR · JA · VI · KO")
            .font(.caption).foregroundStyle(.secondary)
    }
}

enum CohereSpeech {
    #if canImport(FluidAudio)
    // Share model loading between microphone and system audio. Keep decoder state per stream.
    @MainActor private enum Cache {
        static var selected: ASR?
        static var loaded: (engine: ASR, models: CoherePipeline.LoadedModels)?
        static var pending = [ASR: Task<CoherePipeline.LoadedModels, Error>]()
        static func load(_ engine: ASR) async throws -> CoherePipeline.LoadedModels {
            if let loaded, loaded.engine == engine { return loaded.models }
            if let task = pending[engine] { return try await task.value }
            let folder = CohereFiles.folder(engine)
            let task = Task.detached(priority: .userInitiated) {
                let models = try await CoherePipeline.loadModels(encoderDir: folder, decoderDir: folder, vocabDir: folder,
                    model: engine == .cohereNano ? .transcribe2Nano : .transcribe2,
                    encoderComputeUnits: .cpuAndNeuralEngine,
                    decoderComputeUnits: engine == .cohereNano ? .cpuOnly : .cpuAndGPU, wordTimestamps: false)
                // Exercise both encoder and decoder before the first live frame.
                _ = try await CoherePipeline().transcribe(audio: [Float](repeating: 0, count: 16000),
                                                           models: models, language: .english, maxNewTokens: 4)
                return models
            }
            pending[engine] = task
            defer { pending[engine] = nil }
            let result = try await task.value
            if selected == engine { loaded = (engine, result) }
            return result
        }
    }

    @MainActor static func retainOnly(_ engine: ASR) {
        Cache.selected = engine
        // A rapid switch back can reuse a load that is still in flight.
        if Cache.loaded?.engine != engine { Cache.loaded = nil }
    }

    static func warm(_ engine: ASR) async throws { _ = try await Cache.load(engine) }
    #endif

    static func run(_ frames: AsyncStream<Frame>, engine: ASR, language: String,
                    profile: NonStreamingASR.Profile?, warn: @escaping Notice = { _ in },
                    commit: @escaping @MainActor (Double) -> Void = { _ in }, emit: @escaping Emit) async throws {
        let automatic = language == "auto"
        let code = language.baseLanguage.lowercased()
        if !automatic && !["en","fr","de","es","it","pt","nl","pl","el","ar","ja","zh","vi","ko"].contains(code) {
            throw Failure("Cohere · \(language) · " + tr("语言不支持", en: "Unsupported language", fr: "Langue non prise en charge", es: "Idioma no compatible"))
        }
        if let model = engine.localModel, model.isCohere {
            let worker = MLXSpeech.worker(model)
            try await worker.warm(model)
            try await NonStreamingASR.run(frames, profile: profile, automatic: automatic, emit: emit, commit: commit, warn: warn) { pcm, align in
                let value = try await worker.call("", align ? "aligned" : "transcribe", pcm.base64EncodedString(),
                                                  model: model, language: automatic ? "auto" : code)
                if align { return try JSONDecoder().decode(NonStreamingASR.Result.self, from: Data(value.utf8)) }
                return NonStreamingASR.Result(text: value)
            }
            return
        }
        #if canImport(FluidAudio)
        guard try CohereFiles.manifest(engine).installed(at: CohereFiles.folder(engine)) else {
            throw Failure(engine.rawValue + " · " + tr("请先在转录设置中下载模型", en: "Download in Speech settings first", fr: "Téléchargez le modèle dans Dictée", es: "Descarga el modelo en Voz"))
        }
        let models = try await Cache.load(engine)
        try Task.checkCancellation()
        let pipeline = CoherePipeline()
        try await NonStreamingASR.run(frames, profile: profile, automatic: automatic, emit: emit, commit: commit, warn: warn) { pcm, _ in
            let samples = pcm.withUnsafeBytes { $0.bindMemory(to: Int16.self).map { Float($0) / 32768 } }
            let result = try await pipeline.transcribe(audio: samples, models: models, language: CohereAsrConfig.Language(rawValue: code))
            return NonStreamingASR.Result(text: result.text)
        }
        #else
        throw Nemo.missing
        #endif
    }
}
