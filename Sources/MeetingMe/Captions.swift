import Foundation

/// Each source has its own queue. Only the system source may open a live socket.
/// Keep final segments in order and coalesce superseded previews.
@MainActor final class Captions {
    typealias TranslateCall = (String, Settings) async throws -> String
    private let settings: Settings, output: Emit, notice: Notice
    private let local: TranslateCall, remote: TranslateCall
    private let allowOfflineFallback: Bool
    private var offline = false, liveFailed = false, closing = false
    private var queue = [Line](), preview: Line?, livePending = [Line]()
    private var worker: Task<Void, Never>?, socket: Task<Void, Never>?
    private var feed: AsyncStream<Frame>.Continuation?
    private var deadline: Date?, liveStart: Double?, now = 0.0, lastPreview = Date.distantPast
    private var liveReady = false
    private var lastLiveAudio = -Double.infinity
    private var lastVoiced = -Double.infinity
    private var accounts = [Int](), replay = [Frame](), attempt = UUID()
    init(
        _ settings: Settings, output: @escaping Emit, notice: @escaping Notice,
        local: @escaping TranslateCall = { try await Offline.shared.translate($0, $1) },
        remote: @escaping TranslateCall = Translate.remote,
        allowOfflineFallback: Bool = SystemCapabilities.supportsHeadlessAppleTranslation
    ) {
        self.settings = settings; self.output = output; self.notice = notice
        self.local = local; self.remote = remote
        self.allowOfflineFallback = allowOfflineFallback
        offline = settings.translator == .apple
    }
    func start() {
        guard settings.translator == .live else { return }
        accounts = GoogleAuth.installed(settings.primaryAccount)
        connect()
    }
    private func connect() {
        guard !accounts.isEmpty else {
            fallback(tr("请导入 Google 服务账号 JSON", en: "Please import a Google service account JSON", fr: "Importe un fichier JSON de compte de service Google", es: "Importa un JSON de cuenta de servicio de Google", in: settings.resolvedLanguage))
            return
        }
        let slot = accounts.removeFirst(), token = UUID()
        attempt = token; liveReady = false
        let (stream, continuation) = AsyncStream<Frame>.makeStream(bufferingPolicy: .bufferingNewest(100))
        feed = continuation; deadline = Date().addingTimeInterval(7)
        replay.forEach { _ = continuation.yield($0) }
        let s = settings
        socket = Task { [weak self] in
            do {
                try await Sockets.live(
                    stream, s, slot,
                    {
                        guard self?.attempt == token else { return }
                        self?.liveReady = true
                        self?.deadline = self?.livePending.isEmpty == true ? nil : Date().addingTimeInterval(7)
                    }, { text, _, final in if self?.attempt == token { self?.liveResult(text, final) } })
            } catch {
                if self?.closing == false, self?.attempt == token { self?.retry(error.localizedDescription) }
            }
        }
    }
    private func retry(_ reason: String) {
        guard !offline else { return }
        guard let next = accounts.first else { fallback(reason); return }
        feed?.finish(); socket?.cancel()
        notice(tr("实时翻译切换到 Google 账号 ", en: "Live translation switched to Google account ", fr: "Traduction en direct basculée vers le compte Google ", es: "Traducción en vivo cambiada a la cuenta de Google ", in: settings.resolvedLanguage) + String(next + 1) + " · " + reason)
        connect()
    }
    private func liveResult(_ text: String, _ final: Bool) {
        guard !offline else { return }
        let time = liveStart ?? livePending.first?.time ?? now
        liveStart = final ? nil : time
        deadline = nil; lastLiveAudio = now
        livePending.removeAll(); replay.removeAll()
        output(text, time, final)
    }
    func audio(_ frame: Frame) {
        now = frame.end
        if feed != nil {
            if frame.data.level > 0.002 {
                lastVoiced = frame.end
                if liveReady && deadline == nil { deadline = Date().addingTimeInterval(9) }
            }
            replay.append(frame)
            while replay.count > 75 { replay.removeFirst() }
            feed?.yield(frame)
        }
    }
    func tick() {
        if let deadline, Date() >= deadline {
            retry(
                liveReady
                    ? tr("Google Live 未返回译文", en: "Google Live returned no translation", fr: "Google Live n'a renvoyé aucune traduction", es: "Google Live no devolvió traducción", in: settings.resolvedLanguage)
                    : tr("Google Live 连接超时", en: "Google Live connection timed out", fr: "Délai de connexion Google Live dépassé", es: "Tiempo de conexión agotado con Google Live", in: settings.resolvedLanguage))
        }
    }
    private func fallback(_ reason: String) {
        guard !offline, !liveFailed else { return }
        deadline = nil; feed?.finish(); feed = nil; socket?.cancel()
        guard allowOfflineFallback else {
            liveFailed = true
            livePending.removeAll()
            notice(tr("实时翻译不可用 · ", en: "Live translation unavailable · ", fr: "Traduction en direct indisponible · ", es: "Traducción en vivo no disponible · ", in: settings.resolvedLanguage) + reason)
            return
        }
        offline = true
        notice(tr("已切换至 Apple 离线翻译 · ", en: "Switched to Apple offline translation · ", fr: "Basculé vers la traduction hors ligne Apple · ", es: "Cambiado a traducción sin conexión de Apple · ", in: settings.resolvedLanguage) + reason)
        queue += livePending; livePending.removeAll(); pump()
    }
    func accept(_ line: Line) {
        guard settings.translator != .off else { return }
        if line.partial { preview = line } else { preview = nil }
        if settings.translator == .live && !offline {
            guard !liveFailed else { return }
            // A final ASR result can arrive well after its live caption.
            // Do not trigger failover just because the speaker stopped.
            if line.time <= lastLiveAudio && lastVoiced <= lastLiveAudio { return }
            if !line.partial { livePending.append(line) }
            if deadline == nil { deadline = Date().addingTimeInterval(7) }
            return
        }
        if !line.partial { queue.append(line) }
        pump()
    }
    private func pump() {
        guard worker == nil else { return }
        worker = Task {
            defer { worker = nil }
            while !Task.isCancelled {
                let item: Line
                if !queue.isEmpty {
                    item = queue.removeFirst()
                } else if let next = preview, !closing {
                    let delay = 0.75 + lastPreview.timeIntervalSinceNow
                    if delay > 0 { try? await Task.sleep(for: .seconds(delay)); continue }
                    item = next; preview = nil; lastPreview = Date()
                } else {
                    break
                }
                do {
                    let text: String
                    if offline {
                        text = try await local(item.text, settings)
                    } else {
                        do { text = try await remote(item.text, settings) } catch {
                            guard !Task.isCancelled else { return }
                            guard allowOfflineFallback else { throw error }
                            fallback(error.localizedDescription)
                            text = try await local(item.text, settings)
                        }
                    }
                    if !Task.isCancelled && (!item.partial || queue.isEmpty) {
                        output(text, item.time, !item.partial)
                    }
                } catch { if !Task.isCancelled { notice(tr("翻译不可用 · ", en: "Translation unavailable · ", fr: "Traduction indisponible · ", es: "Traducción no disponible · ", in: settings.resolvedLanguage) + error.localizedDescription) } }
            }
        }
    }
    func finish() async {
        closing = true; feed?.finish()
        await socket?.value
        if !livePending.isEmpty && allowOfflineFallback { fallback(tr("补译剩余转录", en: "Finishing remaining translations", fr: "Finalisation des traductions restantes", es: "Completando traducciones restantes", in: settings.resolvedLanguage)) }
        await worker?.value
    }
    func cancel() {
        closing = true; attempt = UUID(); deadline = nil
        queue.removeAll(); preview = nil; livePending.removeAll(); replay.removeAll()
        feed?.finish(); feed = nil; socket?.cancel(); worker?.cancel()
    }
}
