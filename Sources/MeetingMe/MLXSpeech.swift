import Foundation

enum LocalModel: String, CaseIterable, Identifiable {
    case nemotron = "MLX-Nemotron-3.5-8bit"
    case small = "Qwen3-ASR-0.6B-8bit"
    case large = "Qwen3-ASR-1.7B-8bit"
    var id: String { rawValue }
    var folder: URL { Nemo.root.appendingPathComponent(rawValue) }
    var bytes: Int {
        switch self {
        case .nemotron: return 755598923
        case .small: return 1006229426
        case .large: return 2463307541
        }
    }
    var installed: Bool {
        let files =
            self == .nemotron
            ? ["config.json", "tokenizer.model", "vocab.txt"]
            : [
                "config.json", "merges.txt", "vocab.json", "tokenizer_config.json", "preprocessor_config.json",
                "chat_template.json", "generation_config.json", "model.safetensors.index.json",
            ]
        let weights = folder.appendingPathComponent("model.safetensors")
        return FileManager.default.isExecutableFile(atPath: MLXSpeech.python.path)
            && (try? weights.resourceValues(forKeys: [.fileSizeKey]).fileSize) == bytes
            && files.allSatisfy { FileManager.default.fileExists(atPath: folder.appendingPathComponent($0).path) }
    }
    var downloadFraction: Double {
        let partial = folder.appendingPathComponent("model.safetensors.part")
        let count = (try? partial.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        return min(1, Double(count) / Double(bytes))
    }
}
extension ASR {
    var localModel: LocalModel? {
        switch self {
        case .mlx: return .nemotron
        case .qwenSmall: return .small
        case .qwenLarge: return .large
        default: return nil
        }
    }
}

/// Keep Python and Metal optional. A failed worker cannot terminate the app.
/// Serialize one request and one response per frame across both recognizers.
actor MLXSpeech {
    static let shared = MLXSpeech()
    private static let small = MLXSpeech()
    private static let large = MLXSpeech()
    static func worker(_ model: LocalModel) -> MLXSpeech {
        switch model {
        case .nemotron: return shared
        case .small: return small
        case .large: return large
        }
    }
    static let python = Nemo.root.deletingLastPathComponent().appendingPathComponent("Runtime/mlx/bin/python")
    static var installed: Bool { LocalModel.nemotron.installed }
    private var loaded: LocalModel?
    private var process: Process?
    private var input: FileHandle?, output: FileHandle?

    func unload(_ model: LocalModel? = nil) {
        guard model == nil || model == loaded else { return }
        try? input?.close()
        if process?.isRunning == true { process?.terminate() }
        process = nil; input = nil; output = nil; loaded = nil
    }
    func warm(_ model: LocalModel = .nemotron) throws {
        _ = try call("", "ready", model: model)
    }
    private func start(_ model: LocalModel) throws {
        if loaded == model && process?.isRunning == true { return }
        unload()
        guard model.installed else { throw Failure(tr("请在转录设置中下载 ", en: "Download in Speech Settings: ", fr: "Télécharge dans Dictée : ", es: "Descarga en Voz: ") + model.rawValue) }
        let p = Process(), stdin = Pipe(), stdout = Pipe()
        let script =
            Bundle.main.url(forResource: "mlx_worker", withExtension: "py")
            ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(
                "Resources/mlx_worker.py")
        p.executableURL = Self.python; p.arguments = ["-u", script.path, model.folder.path]
        p.environment = ProcessInfo.processInfo.environment.merging([
            "HF_HUB_OFFLINE": "1", "TRANSFORMERS_OFFLINE": "1", "PYTHONDONTWRITEBYTECODE": "1",
        ]) { _, v in v }
        p.standardInput = stdin; p.standardOutput = stdout; p.standardError = FileHandle.nullDevice
        try p.run()
        input = stdin.fileHandleForWriting; output = stdout.fileHandleForReading
        _ = fcntl(stdin.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
        let fd = stdin.fileHandleForWriting.fileDescriptor
        guard fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK) != -1 else {
            p.terminate()
            throw Failure(tr("无法配置 MLX 通信", en: "Could not configure MLX pipe", fr: "Impossible de configurer la communication MLX", es: "No se pudo configurar la comunicación MLX"))
        }
        process = p; loaded = model
    }
    private func send(_ request: Data, to fd: Int32) throws {
        // An unresponsive worker must not strand both audio tracks on a full pipe.
        let deadline = ProcessInfo.processInfo.systemUptime + 30
        try request.withUnsafeBytes { raw in
            guard let base = raw.baseAddress else { return }
            var sent = 0
            while sent < raw.count {
                try Task.checkCancellation()
                guard ProcessInfo.processInfo.systemUptime < deadline else { throw Failure(tr("MLX 写入超时", en: "MLX write timed out", fr: "Délai d'écriture MLX dépassé", es: "Tiempo de escritura MLX agotado")) }
                var ready = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
                let result = poll(&ready, 1, 250)
                if result == 0 || (result < 0 && errno == EINTR) { continue }
                guard result > 0, ready.revents & Int16(POLLOUT) != 0 else { throw Failure(tr("MLX 连接中断", en: "MLX pipe disconnected", fr: "Connexion MLX interrompue", es: "Conexión MLX interrumpida")) }
                let n = Darwin.write(fd, base.advanced(by: sent), raw.count - sent)
                if n < 0 && (errno == EAGAIN || errno == EINTR) { continue }
                guard n > 0 else { throw Failure(tr("无法向 MLX 发送音频", en: "Could not send audio to MLX", fr: "Impossible d'envoyer l'audio à MLX", es: "No se pudo enviar audio a MLX")) }
                sent += n
            }
        }
    }
    func call(
        _ id: String, _ action: String, _ value: String = "", model: LocalModel = .nemotron, language: String = ""
    ) throws -> String {
        if action == "discard" && (loaded != model || process?.isRunning != true) { return "" }
        try start(model)
        guard let input, let output else { throw Failure(tr("MLX 未启动", en: "MLX worker not running", fr: "Processus MLX non démarré", es: "Proceso MLX no iniciado")) }
        var response = Data()
        do {
            var request = try encoded([
                "id": id, "action": action, "language": action == "open" ? value : language,
                "data": action == "open" ? "" : value,
            ])
            request.append(10)
            try send(request, to: input.fileDescriptor)
            while !response.contains(10) {
                var fd = pollfd(fd: output.fileDescriptor, events: Int16(POLLIN), revents: 0)
                guard poll(&fd, 1, 30000) > 0 else { throw Failure(tr("MLX 响应超时", en: "MLX response timed out", fr: "Délai de réponse MLX dépassé", es: "Tiempo de respuesta MLX agotado")) }
                let part = output.availableData
                guard !part.isEmpty, response.count < 1024 * 1024 else { throw Failure(tr("MLX 进程已停止，请检查运行环境或重新安装", en: "MLX worker stopped. Check the runtime or reinstall.", fr: "Le processus MLX s'est arrêté. Vérifie l'environnement ou réinstalle.", es: "El proceso MLX se detuvo. Revisa el entorno o reinstala.")) }
                response.append(part)
            }
        } catch {
            unload()
            throw error
        }
        let json = try object(response)
        if let error = json["error"] as? String { throw Failure("MLX · " + error) }
        return json["delta"] as? String ?? ""
    }
    static func run(_ frames: AsyncStream<Frame>, _ language: String, _ emit: @escaping Emit) async throws {
        let id = UUID().uuidString
        defer { Task { _ = try? await shared.call(id, "discard") } }
        var start: Double?, text = "", quiet = 0
        _ = try await shared.call(id, "open", language)
        for await frame in frames {
            try Task.checkCancellation()
            let voiced = frame.data.level > 0.0008
            if start == nil && voiced { start = frame.start }
            guard let time = start else { continue }
            quiet = voiced ? 0 : quiet + frame.data.count
            let delta = try await shared.call(id, "audio", frame.data.base64EncodedString())
            text += delta
            if quiet >= 25600 || frame.end - time >= 25 {
                text += try await shared.call(id, "finish")
                await emit(text, time, true)
                _ = try await shared.call(id, "open", language)
                text = ""; quiet = 0; start = nil
            } else if !delta.isEmpty {
                await emit(text, time, false)
            }
        }
        if let start { text += try await shared.call(id, "finish"); await emit(text, start, true) }
    }
    static func install(_ model: LocalModel) async throws {
        guard let script = Bundle.main.url(forResource: "install-mlx", withExtension: "sh") else {
            throw Failure(tr("找不到安装脚本", en: "Install script not found", fr: "Script d'installation introuvable", es: "No se encontró el script de instalación"))
        }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/bash"); p.arguments = [script.path, model.rawValue]
        try p.run(); p.waitUntilExit()
        guard p.terminationStatus == 0, model.installed else {
            throw Failure(tr("安装未完成。请检查 uv 和网络，或在项目中运行 scripts/install-mlx.sh。", en: "Installation incomplete. Check uv and network, or run scripts/install-mlx.sh.", fr: "Installation incomplète. Vérifie uv et le réseau, ou lance scripts/install-mlx.sh.", es: "Instalación incompleta. Revisa uv y la red, o ejecuta scripts/install-mlx.sh."))
        }
    }
}
