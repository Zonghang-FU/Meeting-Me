import Speech
import SwiftUI
import Translation

enum PrefTab: CaseIterable, Hashable {
    case audio, speech, translation, models, prompts, appearance, shortcuts, secrets, general
    var icon: String {
        switch self {
        case .audio: return "waveform"
        case .speech: return "text.bubble"
        case .translation: return "translate"
        case .models: return "cpu"
        case .prompts: return "text.alignleft"
        case .appearance: return "macwindow"
        case .shortcuts: return "keyboard"
        case .secrets: return "key"
        case .general: return "gearshape"
        }
    }
    func title(in lang: AppLanguage) -> String {
        switch self {
        case .audio: return tr("声音", en: "Audio", in: lang)
        case .speech: return tr("转录", en: "Speech", in: lang)
        case .translation: return tr("翻译", en: "Translate", in: lang)
        case .models: return tr("回答模型", en: "Models", in: lang)
        case .prompts: return tr("提示词", en: "Prompts", in: lang)
        case .appearance: return tr("小窗与截图", en: "Panel", in: lang)
        case .shortcuts: return tr("快捷键", en: "Shortcuts", in: lang)
        case .secrets: return tr("密钥", en: "Keys", in: lang)
        case .general: return tr("通用", en: "General", in: lang)
        }
    }
}

struct Preferences: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                ForEach(PrefTab.allCases, id: \.self) { item in
                    Button {
                        s.prefTab = item
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: item.icon).font(.title3)
                            Text(item.title(in: l)).font(.callout.weight(.medium)).lineLimit(1).minimumScaleFactor(0.75)
                        }.frame(maxWidth: .infinity).padding(.vertical, 10)
                            .foregroundStyle(s.prefTab == item ? Color.jade : Color.secondary)
                            .background(
                                s.prefTab == item ? Color.jade.opacity(0.12) : .clear,
                                in: RoundedRectangle(cornerRadius: 10)
                            ).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 20).padding(.vertical, 12)
            Divider()
            switch s.prefTab {
            case .audio: AudioSettings(s: s)
            case .speech: SpeechSettings(s: s).disabled(s.active || s.changing || s.importing)
            case .translation: TranslationSettings(s: s).disabled(s.active || s.changing)
            case .models: ModelSettings(s: s, onOpenSecrets: { s.prefTab = .secrets })
            case .shortcuts: if let keys = s.windows?.keys { ShortcutEditor(s: s, keys: keys) }
            case .prompts: PromptSettings(s: s)
            case .appearance: Form { AppearanceSettings(s: s) }.formStyle(.grouped)
            case .general:
                Form {
                    Section(tr("界面语言", en: "Interface Language", in: l)) {
                        Picker(tr("应用界面语言", en: "App Interface Language", in: l), selection: $s.settings.uiLanguage) {
                            ForEach(AppLanguage.allCases) { choice in
                                Text(choice.pickerLabel(in: l)).tag(choice)
                            }
                        }
                        Text(tr(
                            "仅控制界面文案与默认提示词模板语言，不影响单独设置的 AI 回答语言。",
                            en: "Controls app interface labels and default prompt templates independently of your AI reply language.",
                            in: l)).font(.caption).foregroundStyle(.secondary)
                    }
                    Section(tr("AI 默认回答语言", en: "Default AI Reply Language", in: l)) {
                        ReplyLanguagePicker(replyLanguage: $s.settings.replyLanguage, uiLanguage: l)
                        Text(tr(
                            "通过 {targetlanguage} 变量传入提示词；手动修改某条提示词并去掉 {targetlanguage} 时，可直接覆盖此设置。",
                            en: "Passed to prompts via {targetlanguage}. Editing a prompt without {targetlanguage} overrides this setting.",
                            in: l)).font(.caption).foregroundStyle(.secondary)
                    }
                    Section(tr("自动结束", en: "Auto-Stop", in: l)) {
                        Toggle(
                            tr("长时间无转录和操作时自动结束会议", en: "Auto-end meeting after inactivity", in: l),
                            isOn: Binding(
                                get: { s.settings.autoStopMinutes > 0 },
                                set: { s.settings.autoStopMinutes = $0 ? 5 : 0 }
                            )
                        )
                        if s.settings.autoStopMinutes > 0 {
                            Stepper(
                                tr(
                                    "无活动 \(s.settings.autoStopMinutes) 分钟后开始 1 分钟倒计时",
                                    en: "Start 1-min countdown after \(s.settings.autoStopMinutes) min of inactivity",
                                    in: l),
                                value: $s.settings.autoStopMinutes, in: 1...60)
                        }
                        Text(tr(
                            "倒计时期间可随时取消并重置计时；隐身模式下自动结束后静默保存，不会弹出主窗口。",
                            en: "You can cancel and reset the timer during the countdown. In Stealth Mode, auto-stop saves silently without popping up the main window.",
                            in: l)).font(.caption).foregroundStyle(.secondary)
                    }
                    Section(tr("会议记录", en: "Meeting History", in: l)) {
                        Toggle(tr("删除记录时将会议文件夹一起移到废纸篓", en: "Move meeting folder to Trash when deleting a record", in: l), isOn: $s.settings.trashMeetingFiles)
                        Text(tr(
                            "默认仅从历史中移除。开启后会同时移走录音、转录、截图和会议资料。导入前的源文件保留。",
                            en: "By default, records are only hidden from history. Enabling this also trashes recordings, transcripts, screenshots, and notes. Original imported files remain untouched.",
                            in: l))
                    }
                    IconSettings(s: s)
                    Section(tr("本地文档知识库（RAG）", en: "Knowledge Base (RAG)", in: l)) {
                        Toggle(
                            tr("启用 RAG 知识库模块", en: "Enable RAG Knowledge Module", in: l),
                            isOn: $s.settings.ragModuleEnabled
                        )
                        if !s.settings.ragModuleEnabled {
                            Toggle(
                                tr("在侧边栏显示「文档」", en: "Show \"Documents\" in Sidebar", in: l),
                                isOn: $s.settings.showDocumentsWhenRAGDisabled
                            )
                            Text(tr(
                                "关闭后将从左侧栏完全隐藏「文档」入口，彻底隐藏 RAG 功能。",
                                en: "Turn off to completely hide the Documents tab from the sidebar.",
                                in: l)).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    UpdateSettingsSection(s: s)
                    Section(tr("关于", en: "About", in: l)) {
                        LabeledContent("Meeting Me", value: "v\(s.updater.currentVersion)")
                        Text(verbatim: "Zonghang FU · Made with love in Paris ❤️").bold()
                        LabeledContent(tr("Glose · Meeting Me 的 iOS 姐妹项目", en: "Glose · Meeting Me’s sister project for iOS", in: l == .zh ? .zh : .en)) {
                            HStack(spacing: 12) {
                                Link("App Store", destination: URL(string: "https://apps.apple.com/app/id6845801950")!)
                                Link("GitHub", destination: URL(string: "https://github.com/Zonghang-FU/Glose")!)
                            }
                        }
                    }
                    OpenSourceNotices(language: l)
                }.formStyle(.grouped)
            case .secrets: Secrets(s: s)
            }
        }.onChange(of: s.prefTab) { _, _ in if s.preview { Task { await s.stop() } } }
    }
}
struct AudioSettings: View {
    @ObservedObject var s: Session
    @State private var inputs = [Device]()
    @State private var outputs = [Device]()
    private func refreshDevices() async {
        let pair = await Task.detached { (Device.list(.mic), Device.list(.system)) }.value
        inputs = pair.0; outputs = pair.1
    }
    var body: some View {
        let l = s.lang
        Form {
            Section(tr("采集范围", en: "Capture Sources", in: l)) {
                Picker(tr("会议模式", en: "Meeting Mode", key: "Meeting Mode.selector", in: l), selection: $s.settings.mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.title(in: l)).tag($0) }
                }.disabled(s.active || s.changing)
                Text(s.settings.mode.detail(in: l)).foregroundStyle(.secondary)
                if s.settings.mode != .listen {
                    Picker(tr("输入设备", en: "Input Device", in: l), selection: $s.settings.mic) {
                        Text(tr("系统默认麦克风", en: "System Default Microphone", in: l)).tag("")
                        ForEach(inputs) { Text($0.name).tag($0.id) }
                    }.disabled(s.changing)
                    Toggle(tr("开始时优先从 Core Audio 直接读取麦克风", en: "Prefer direct Core Audio microphone input on start", in: l), isOn: $s.settings.directMic).disabled(
                        s.changing || s.active)
                    if s.active {
                        HStack {
                            Text(
                                s.directMic
                                    ? tr("采集方式 · Core Audio 直接输入", en: "Capture · Core Audio Direct", in: l)
                                    : tr("采集方式 · 共享输入", en: "Capture · Shared Input", in: l))
                            Spacer()
                            Button(tr("切换采集方式", en: "Switch Mode", in: l)) { s.switchMicrophone() }
                            Button(tr("重新连接麦克风", en: "Reconnect Mic", in: l)) { s.restart(.mic) }
                        }.disabled(s.changing)
                    }
                }
                if s.settings.mode != .room {
                    Picker(tr("输出设备", en: "Output Device", in: l), selection: $s.settings.output) {
                        Text(tr("所有系统输出", en: "All System Output", in: l)).tag("")
                        ForEach(outputs) { Text($0.name).tag($0.id) }
                    }.disabled(s.active || s.changing)
                    if s.settings.output.isEmpty {
                        Toggle(tr("使用 ScreenCaptureKit 采集系统声音", en: "Capture system audio with ScreenCaptureKit", in: l), isOn: $s.settings.useScreenAudio).disabled(
                            s.active || s.changing)
                    }
                }
                Button(tr("刷新设备", en: "Refresh Devices", in: l)) {
                    Task { await refreshDevices() }
                }
            }
            Section(tr("实时电平", en: "Live Levels", in: l)) {
                ForEach(s.settings.mode.sources, id: \.self) { src in
                    Meter(s: s, src: src)
                    if s.recording {
                        LabeledContent(
                            src.label(in: l) + tr("转录", en: " ASR", in: l),
                            value: s.currentASR[src]?.title(in: l) ?? tr("未连接", en: "Disconnected", in: l))
                    }
                }
                if !s.recording {
                    Button(
                        s.preview
                            ? tr("停止测试", en: "Stop Test", in: l)
                            : tr("测试声音", en: "Test Audio", in: l)
                    ) {
                        Task { if s.preview { await s.stop() } else { await s.start(test: true) } }
                    }.disabled(s.changing)
                    Text(tr("测试期间不录音、不上传。", en: "Nothing is recorded or uploaded during testing.", in: l)).font(.caption)
                }
                Stepper(
                    tr("连续 \(s.settings.silence) 秒无声时提醒", en: "Warn after \(s.settings.silence)s of silence", in: l),
                    value: $s.settings.silence, in: 5...180, step: 5)
            }
        }.formStyle(.grouped).task { await refreshDevices() }
    }
}
struct SpeechSettings: View {
    @ObservedObject var s: Session
    @State private var reserved = Set<String>()
    @State private var installed = Set<String>()
    @State private var resolved = [String: Locale]()
    @State private var checked = Set<String>()
    @State private var status = ""
    @State private var working = false
    @State private var configuringSecret: SecretTarget?
    @State private var secretRevision = 0
    func refresh() async {
        let choices = s.settings.speechPacks
        guard #available(macOS 26.0, *) else {
            resolved = [:]
            installed = []
            reserved = []
            checked = Set(choices)
            return
        }
        var locales = [String: Locale]()
        for code in choices {
            locales[code] = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: code))
        }
        let local = await SpeechTranscriber.installedLocales
        let kept = await AssetInventory.reservedLocales
        guard !Task.isCancelled, choices == s.settings.speechPacks else { return }
        resolved = locales
        installed = Set(choices.filter { code in locales[code].map { local.contains($0) } ?? false })
        reserved = Set(choices.filter { code in locales[code].map { kept.contains($0) } ?? false })
        checked = Set(choices)
    }
    func release(_ code: String) {
        guard #available(macOS 26.0, *) else { return }
        let l = s.lang
        guard let locale = resolved[code] else { return }
        working = true
        Task {
            let removed = await AssetInventory.release(reservedLocale: locale)
            status = removed
                ? tr("已取消保留，macOS 将按需清理。", en: "Reservation released; macOS will reclaim space as needed.", in: l)
                : tr("未能取消保留，请刷新后重试。", en: "Could not release reservation. Refresh and try again.", in: l)
            await refresh()
            working = false
        }
    }
    func install(_ code: String) {
        let l = s.lang
        working = true; status = tr("正在安装 ", en: "Installing ", in: l) + code
        Task {
            do {
                try await Recognition.install(code)
                status = tr("安装完成", en: "Installed", in: l)
            } catch {
                status = error.localizedDescription
            }
            await refresh(); working = false
        }
    }
    var body: some View {
        let l = s.lang
        let _ = secretRevision
        let selectable = s.settings.selectableASRChoices()
        let configuredOnline = ASR.onlineChoices.filter { s.settings.isOnlineASRConfigured($0) }
        Form {
            Section(tr("语音识别", en: "Speech Recognition", in: l)) {
                Picker(tr("转录服务", en: "Transcription Engine", in: l), selection: $s.settings.asr) {
                    ForEach(selectable, id: \.self) { Text($0.title(in: l)).tag($0) }
                }
                LanguageChoice(
                    title: tr("主要语言", en: "Primary Language", in: l),
                    code: $s.settings.speech, apple: s.settings.asr == .apple,
                    installed: installed, lang: l)
                LanguageChoice(
                    title: tr("麦克风语言", en: "Microphone Language", in: l),
                    code: $s.settings.micSpeech, apple: s.settings.asr == .apple,
                    installed: installed, inherit: true, lang: l)
                switch s.settings.asr {
                case .whisper:
                    TextField(tr("whisper.cpp 服务地址", en: "whisper.cpp Server URL", in: l), text: $s.settings.whisper)
                case .mlx, .qwenSmall, .qwenLarge, .cohereMLX, .cohereMLXNano:
                    if let model = s.settings.asr.localModel { MLXControls(s: s, model: model) }
                case .cohere, .cohereNano:
                    CohereControls(engine: s.settings.asr, lang: l).id(s.settings.asr)
                case .nemo:
                    PreparationView(model: s.preparation, controls: true, lang: l)
                case .soniox:
                    TextField(tr("流式模型", en: "Streaming Model", in: l), text: $s.settings.sonioxModel)
                case .deepgram:
                    TextField(tr("Deepgram 模型", en: "Deepgram Model", in: l), text: $s.settings.deepgramModel)
                    HStack(spacing: 6) {
                        Text(tr("实时流式 WebSocket（自动识别使用 language=multi）", en: "Real-time streaming WebSocket (uses language=multi on Auto)", in: l))
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        ForEach(["nova-3", "nova-2"], id: \.self) { m in
                            Button(m) { s.settings.deepgramModel = m }.controlSize(.mini)
                        }
                    }
                case .openai:
                    TextField(tr("OpenAI 转录模型", en: "OpenAI STT Model", in: l), text: $s.settings.openaiSTTModel)
                    HStack(spacing: 6) {
                        Text(tr("复用「密钥」页中的 OpenAI API Key", en: "Shares the OpenAI API key configured in Keys", in: l))
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        ForEach(["gpt-4o-mini-transcribe", "gpt-4o-transcribe", "whisper-1"], id: \.self) { m in
                            Button(m) { s.settings.openaiSTTModel = m }.controlSize(.mini)
                        }
                    }
                case .elevenlabs:
                    TextField(tr("ElevenLabs 模型", en: "ElevenLabs Model", in: l), text: $s.settings.elevenlabsModel)
                    Text(tr("使用 Scribe API（/v1/speech-to-text），请在「密钥」页配置 ElevenLabs API Key。", en: "Uses Scribe API (/v1/speech-to-text). Set ElevenLabs key in Keys.", in: l))
                        .font(.caption).foregroundStyle(.secondary)
                case .azure:
                    TextField(tr("Azure 服务区域（如 eastus）", en: "Azure Region (e.g. eastus)", in: l), text: $s.settings.azureSpeechRegion)
                    HStack(spacing: 6) {
                        Text(tr("使用 Azure Fast Transcription API，密钥在「密钥」页配置", en: "Uses Azure Fast Transcription API; set key in Keys", in: l))
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        ForEach(["eastus", "westeurope", "eastasia", "japaneast"], id: \.self) { r in
                            Button(r) { s.settings.azureSpeechRegion = r }.controlSize(.mini)
                        }
                    }
                case .ibmWatson:
                    TextField(tr("IBM Watson 实例地址", en: "IBM Watson Instance URL", in: l), text: $s.settings.ibmWatsonURL)
                    TextField(tr("语言模型（留空自动匹配）", en: "Language Model (blank = auto)", in: l), text: $s.settings.ibmWatsonModel)
                    Text(tr("例：https://api.us-south.speech-to-text.watson.cloud.ibm.com/instances/<id>，密钥在「密钥」页配置。", en: "e.g. https://api.us-south.speech-to-text.watson.cloud.ibm.com/instances/<id>. Set IAM key in Keys.", in: l))
                        .font(.caption).foregroundStyle(.secondary)
                case .nvidiaRiva:
                    TextField(tr("NVIDIA Riva / NIM 地址", en: "NVIDIA Riva / NIM Endpoint", in: l), text: $s.settings.nvidiaRivaURL)
                    TextField(tr("模型名称（可选）", en: "Model Name (optional)", in: l), text: $s.settings.nvidiaRivaModel)
                    Text(tr("支持本地 Riva/NIM HTTP 端点（默认 http://127.0.0.1:9000/v1/audio/transcriptions），如已配置 NVIDIA 密钥会自动携带。", en: "Supports local Riva/NIM HTTP REST endpoints (default http://127.0.0.1:9000/v1/audio/transcriptions) and reuses the NVIDIA key if set.", in: l))
                        .font(.caption).foregroundStyle(.secondary)
                default: EmptyView()
                }
            }
            Section {
                if configuredOnline.isEmpty {
                    Text(tr(
                        "尚未配置任何联网转录服务。点击右上角「添加联网转录」按需配置，打开后才会出现在上方转录服务菜单中。",
                        en: "No online STT services configured yet. Click Add Online STT to configure one; only configured & enabled engines appear in the engine picker above.",
                        in: l))
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    ForEach(configuredOnline, id: \.self) { engine in
                        HStack {
                            Toggle(
                                engine.title(in: l),
                                isOn: Binding(
                                    get: { s.settings.enabledOnlineASR.contains(engine) },
                                    set: { s.settings.setOnlineASR(engine, enabled: $0) }
                                )
                            )
                            Spacer()
                            if let target = SecretTarget.forOnlineASR(engine) {
                                Button(tr("配置", en: "Edit", in: l)) {
                                    configuringSecret = target
                                }
                                .buttonStyle(.link)
                                .font(.caption)
                            }
                        }
                    }
                }
            } header: {
                HStack {
                    Text(tr("联网转录服务（仅已配置且打开项可选）", en: "Online STT Services (Configured & Enabled Only)", in: l))
                    Spacer()
                    Menu {
                        ForEach(ASR.onlineChoices, id: \.self) { engine in
                            let configured = s.settings.isOnlineASRConfigured(engine)
                            Button {
                                if engine == .whisper || (engine == .nvidiaRiva && configured) {
                                    s.settings.setOnlineASR(engine, enabled: true)
                                    s.settings.asr = engine
                                } else if configured {
                                    s.settings.setOnlineASR(engine, enabled: true)
                                    s.settings.asr = engine
                                } else if engine == .nvidiaRiva {
                                    s.settings.setOnlineASR(.nvidiaRiva, enabled: true)
                                    s.settings.asr = .nvidiaRiva
                                } else if let target = SecretTarget.forOnlineASR(engine) {
                                    configuringSecret = target
                                }
                            } label: {
                                Text((configured ? "✓ " : "") + engine.title(in: l))
                            }
                        }
                    } label: {
                        Label(tr("添加联网转录", en: "Add Online STT", in: l), systemImage: "plus")
                            .font(.caption)
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
            }
            if s.settings.recognitionOrder.contains(where: { $0.nonStreamingProfile != nil }) {
                LiveSegmentationControls(s: s)
            }
            if (SystemCapabilities.supportsAppleSpeechAnalyzer && s.settings.asr != .apple) || !s.settings.asr.isLocal {
                Section(tr("备用转录", en: "Fallback Transcription", in: l)) {
                    if !s.settings.asr.isLocal {
                        Picker(tr("联网失败时", en: "On Cloud Failure", in: l), selection: $s.settings.backupASR) {
                            ForEach(ASR.availableLocalChoices, id: \.self) { Text($0.title(in: l)).tag($0) }
                        }
                        if let model = s.settings.backupASR.localModel { MLXControls(s: s, model: model) }
                        if s.settings.backupASR.isCohereCoreML {
                            CohereControls(engine: s.settings.backupASR, lang: l).id(s.settings.backupASR)
                        }
                        if s.settings.backupASR == .nemo { PreparationView(model: s.preparation, controls: true, lang: l) }
                    }
                    if SystemCapabilities.supportsAppleSpeechAnalyzer {
                        LanguageChoice(
                            title: tr("Apple 备用语言", en: "Apple Fallback Language", in: l),
                            code: $s.settings.appleBackupLanguage,
                            apple: true, installed: installed, inherit: true, backup: true, lang: l)
                    }
                }
            }
            if SystemCapabilities.supportsAppleSpeechAnalyzer && s.settings.asr == .apple && [s.settings.speech, s.settings.micSpeech].contains("auto") {
                Section(tr("自动识别所需模型", en: "Model Required for Auto-Detect", in: l)) {
                    MLXControls(s: s, model: .small)
                }
            }
            if SystemCapabilities.supportsAppleSpeechAnalyzer {
                Section {
                    ForEach(s.settings.speechPacks, id: \.self) { code in
                        HStack {
                            Text(SpeechLanguages.name(code, in: l))
                            Spacer()
                            if !checked.contains(code) {
                                ProgressView().controlSize(.small)
                            } else if resolved[code] == nil {
                                Text(tr("不支持此语言", en: "Unsupported", in: l)).foregroundStyle(.secondary)
                            } else if installed.contains(code) {
                                Text(tr("已离线", en: "Offline Ready", in: l)).foregroundStyle(.secondary)
                                Menu {
                                    if reserved.contains(code) {
                                        Button(tr("取消保留，由系统按需清理", en: "Release Reservation", in: l)) { release(code) }
                                    } else {
                                        Button(tr("保持离线可用", en: "Keep Available Offline", in: l)) { install(code) }
                                    }
                                } label: {
                                    Image(systemName: "ellipsis.circle")
                                }
                                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().disabled(working)
                            } else {
                                Button(tr("下载", en: "Download", in: l)) { install(code) }.disabled(working)
                            }
                        }
                    }
                    if !status.isEmpty { Text(status).font(.callout) }
                } header: {
                    HStack {
                        Text(tr("Apple Speech 离线语言", en: "Apple Speech Offline Languages", in: l))
                        Spacer()
                        Button {
                            Task { await refresh() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        .buttonStyle(.plain).accessibilityLabel(tr("刷新语言包", en: "Refresh Language Packs", in: l))
                    }
                }
            } else {
                Section("Apple Speech") {
                    Text(tr(
                        "Apple Speech 离线转录需要 macOS 26 及以上版本。在 macOS 15 上可使用 Nemotron 3.5（Core ML / MLX）、Qwen3-ASR（MLX）、本地 Whisper 或云端转录服务。",
                        en: "Apple Speech offline transcription requires macOS 26 or later. On macOS 15, use Nemotron 3.5 (Core ML / MLX), Qwen3-ASR (MLX), Local Whisper, or a cloud transcription engine.",
                        in: l)).font(.caption).foregroundStyle(.secondary)
                }
            }
        }.formStyle(.grouped).task(id: s.settings.speechPacks) { await refresh() }
            .sheet(item: $configuringSecret) { target in
                SecretEditorSheet(s: s, target: target, lang: l, enableSTTOnSave: true) {
                    secretRevision += 1
                    if let asr = target.associatedOnlineASR, s.settings.isOnlineASRConfigured(asr) {
                        s.settings.setOnlineASR(asr, enabled: true)
                    }
                }
            }
    }
}
private struct LiveSegmentationControls: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        let seconds = s.settings.nonStreamingSegmentSeconds
        Section(tr("非流式模型 · 实时断句", en: "Live Segmentation · Non-streaming Models", in: l)) {
            Toggle(tr("人声检测（Silero VAD）", en: "Voice activity detection (Silero VAD)", in: l),
                   isOn: $s.settings.nonStreamingVAD)
            Text(tr("开启后在本机结合人声、转录变化和句末标点判断停顿。关闭时按音量检测停顿。",
                    en: "Uses on-device speech detection, transcript changes and punctuation. When off, pauses are detected by volume.", in: l))
                .font(.caption).foregroundStyle(.secondary)
            Stepper(tr("最长片段 \(seconds) 秒", en: "Maximum segment length \(seconds) s", in: l),
                    value: $s.settings.nonStreamingSegmentSeconds, in: NonStreamingASR.segmentRange)
            Text(tr("连续讲话时优先在句末切段，达到上限后强制切段。仅用于非流式模型的实时转录，不影响导入录音。",
                    en: "Prefers sentence boundaries and splits at the limit. Only applies to live use of non-streaming models. Imported audio is unaffected.", in: l))
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct MLXControls: View {
    @ObservedObject var s: Session
    let model: LocalModel
    @State private var confirming = false
    var body: some View {
        let l = s.lang
        HStack {
            Text(model.rawValue)
            Spacer()
            Text(ByteCountFormatter.string(fromByteCount: Int64(model.bytes), countStyle: .file)).foregroundStyle(
                .secondary)
            if model.installed {
                Text(tr("已安装", en: "Installed", in: l))
                Button(tr("删除模型", en: "Remove", in: l)) { confirming = true }
            } else if model.weightsInstalled || MLXSpeech.needsUpgrade(at: MLXSpeech.runtime) {
                Button(tr("更新共享 MLX 环境", en: "Update shared MLX runtime", in: l)) {
                    s.upgradeMLX()
                }
            } else {
                Button(tr("下载模型", en: "Download", in: l)) { s.manage(model, remove: false) }
            }
        }.disabled(s.managingModel != nil || s.upgradingMLX)
            .alert(
                tr(
                    "将 \(model.rawValue) 移到废纸篓？",
                    en: "Move \(model.rawValue) to Trash?",
                    in: l),
                isPresented: $confirming
            ) {
                Button(tr("删除", en: "Remove", in: l), role: .destructive) { s.manage(model, remove: true) }
                Button(tr("取消", en: "Cancel", in: l), role: .cancel) {}
            }
        if s.managingModel == model {
            TimelineView(.periodic(from: .now, by: 0.4)) { _ in
                let fraction = model.downloadFraction
                let downloaded = model.downloadedBytes
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text(s.modelStage.isEmpty ? tr("正在准备下载…", en: "Preparing download...", in: l) : s.modelStage)
                            .font(.caption).lineLimit(2)
                        Spacer()
                        if fraction > 0 {
                            Text("\(ByteCountFormatter.string(fromByteCount: Int64(downloaded), countStyle: .file)) / \(ByteCountFormatter.string(fromByteCount: Int64(model.bytes), countStyle: .file)) (\(Int(fraction * 100))%)")
                                .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                    if fraction > 0 {
                        ProgressView(value: fraction).tint(.jade)
                    } else {
                        ProgressView().progressViewStyle(.linear).tint(.jade)
                    }
                }
                .padding(10)
                .background(Color.jade.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        if !s.modelMessage.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(s.modelMessage).font(.caption).textSelection(.enabled)
                if !model.installed {
                    HStack(spacing: 10) {
                        Button(tr("复制 uv 安装命令", en: "Copy uv Install Cmd", in: l)) {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString("curl -LsSf https://astral.sh/uv/install.sh | sh", forType: .string)
                        }.controlSize(.small)
                        Button(tr("查看 GitHub 排查文档", en: "Open GitHub Guide", in: l)) {
                            NSWorkspace.shared.open(MLXSpeech.guideURL(in: l))
                        }.buttonStyle(.link).font(.caption)
                    }
                }
            }
        }
        if !s.mlxStatus.isEmpty { Text(s.mlxStatus) }
    }
}
struct HyMTControls: View {
    @ObservedObject var s: Session
    @State private var confirming = false
    var body: some View {
        let l = s.lang
        let spec = HyMTLocal.spec
        let modelExists = HyMTLocal.isModelFileInstalled
        let ready = s.hyMTInstalled && HyMTLocal.ready
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(spec.displayName)
                Text(tr(
                    "本地 Metal GPU 推理 · 支持 102 语种",
                    en: "Local Metal GPU · 102 languages",
                    in: l))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(ByteCountFormatter.string(fromByteCount: spec.expectedBytes, countStyle: .file))
                .foregroundStyle(.secondary)
            if ready {
                Text(tr("已安装", en: "Installed", in: l))
                Button(tr("删除模型", en: "Remove", in: l)) { confirming = true }
            } else {
                Button(
                    modelExists
                        ? tr("补全运行时", en: "Install Runtime", in: l)
                        : tr("下载模型", en: "Download", in: l)
                ) { s.manageHyMT(remove: false) }
                if modelExists {
                    Button(tr("删除模型", en: "Remove", in: l)) { confirming = true }
                }
            }
            if modelExists {
                Button(tr("目录", en: "Folder", in: l)) {
                    try? Store.prepare(HyMTLocal.modelsRoot)
                    NSWorkspace.shared.open(HyMTLocal.modelsRoot)
                }.controlSize(.small)
            }
        }
        .disabled(s.managingAnyModel || s.active)
        .onAppear { s.refreshHyMTState() }
        .alert(
            tr(
                "将 \(spec.displayName) 移到废纸篓？",
                en: "Move \(spec.displayName) to Trash?",
                in: l),
            isPresented: $confirming
        ) {
            Button(tr("删除", en: "Remove", in: l), role: .destructive) { s.manageHyMT(remove: true) }
            Button(tr("取消", en: "Cancel", in: l), role: .cancel) {}
        }
        if s.managingHyMT {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text(s.hyMTStage.isEmpty ? tr("正在准备下载…", en: "Preparing download...", in: l) : s.hyMTStage)
                        .font(.caption).lineLimit(2)
                    Spacer()
                    if let frac = s.hyMTProgress, frac > 0 {
                        Text("\(Int(min(100, frac * 100)))%")
                            .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    Button(tr("取消", en: "Cancel", in: l)) { s.cancelHyMTDownload() }
                        .controlSize(.small)
                }
                if let frac = s.hyMTProgress, frac > 0 {
                    ProgressView(value: min(1.0, frac)).tint(.jade)
                } else {
                    ProgressView().progressViewStyle(.linear).tint(.jade)
                }
            }
            .padding(10)
            .background(Color.jade.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
        }
        if !s.hyMTMessage.isEmpty {
            Text(s.hyMTMessage).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
        }
        if !s.hyMTStatus.isEmpty {
            Text(s.hyMTStatus).font(.caption).foregroundStyle(.secondary)
        }
    }
}
struct TranslationSettings: View {
    @ObservedObject var s: Session
    @State private var languages = [String]()
    @State private var installed = Set<String>()
    @State private var status = ""
    @State private var models = [String]()
    @State private var download: TranslationSession.Configuration?
    @State private var fallbackDownloadSource = "en"
    @State private var promptDraft = ""
    func refresh() async {
        let list = await Offline.languages(s.settings.target)
        languages = list.map { $0.0 }; installed = Set(list.filter { $0.1 }.map { $0.0 })
    }
    var body: some View {
        let l = s.lang
        Form {
            Section(tr("实时字幕", en: "Live Captions", in: l)) {
                Picker(tr("翻译方式", en: "Translation Engine", in: l), selection: $s.settings.translator) {
                    ForEach(Translator.availableCases, id: \.self) { Text($0.title(in: l)).tag($0) }
                }
                if s.settings.translator == .afm || (s.settings.translator == .live && s.settings.micTranslator == .afm && (s.settings.translateMic || s.settings.mode == .room)) {
                    AFMStatus(language: l, target: s.settings.target)
                }
                Toggle(tr("同时翻译麦克风转录", en: "Also translate microphone transcript", in: l), isOn: $s.settings.translateMic)
                if (s.settings.translateMic || s.settings.mode == .room) && s.settings.translator == .live {
                    Picker(tr("麦克风文本翻译", en: "Microphone Text Translation", in: l), selection: $s.settings.micTranslator) {
                        ForEach(Translator.availableMicChoices, id: \.self) { Text($0.title(in: l)).tag($0) }
                    }
                }
                if s.settings.translator.usesSourceLanguage {
                    Picker(tr("原文语言", en: "Source Language", in: l), selection: $s.settings.source) {
                        Text(tr("自动识别", en: "Auto-Detect", in: l)).tag("auto")
                        ForEach(Array(Set(languages + ["en", "fr", "es", "zh-Hans"])).sorted(), id: \.self) {
                            Text(L10n.languageName($0, in: l))
                        }
                    }
                }
                Picker(tr("译文语言", en: "Target Language", in: l), selection: $s.settings.target) {
                    ForEach(Array(Set(languages + ["zh-Hans", "en", "fr", "es"])).sorted(), id: \.self) {
                        Text(L10n.languageName($0, in: l))
                    }
                }
                TranslationLayoutControls(s: s)
                if s.settings.translator.isLocalEngine
                    || (s.settings.translator == .live && (s.settings.translateMic || s.settings.mode == .room)
                        && s.settings.micTranslator.isLocalEngine)
                {
                    Stepper(
                        tr(
                            "本地翻译无句号切分阈值：\(s.settings.localTranslationSoftLimit) 字符",
                            en: "Local translation clause split threshold: \(s.settings.localTranslationSoftLimit) chars",
                            in: l),
                        value: $s.settings.localTranslationSoftLimit, in: 160...400, step: 10)
                    Text(tr(
                        "本地转录出现超长无句号文本时，超过该长度即在逗号/分号（, ， ; ；）处切出前段并保留残尾继续粘合；建议 260–300。",
                        en: "When local ASR outputs long text without periods, splits at a comma/semicolon (, ， ; ；) past this limit and keeps the tail to stitch with the next chunk (recommended: 260–300).",
                        in: l))
                        .font(.caption).foregroundStyle(.secondary)
                }
                if s.usesHyMTTranslator {
                    HyMTControls(s: s)
                }
                if s.settings.translator == .live {
                    Accounts(s: s)
                    TextField(tr("Vertex AI 模型", en: "Vertex AI Model", in: l), text: $s.settings.liveModel)
                }
                if s.settings.translator == .ollama
                    || (s.settings.translator == .live && (s.settings.translateMic || s.settings.mode == .room)
                        && s.settings.micTranslator == .ollama)
                {
                    TextField(tr("Ollama 地址", en: "Ollama URL", in: l), text: $s.settings.ollama)
                    TextField(tr("翻译模型", en: "Translation Model", in: l), text: $s.settings.translationModel)
                    HStack {
                        Button(tr("获取模型", en: "Fetch Models", in: l)) {
                            Task {
                                do {
                                    let json = try await HTTP.json(s.settings.ollama + "/api/tags")
                                    models = (json["models"] as? [JSON] ?? []).compactMap { $0["name"] as? String }
                                    if s.settings.translationModel.isEmpty {
                                        s.settings.translationModel = models.first ?? ""
                                    }
                                } catch { status = error.localizedDescription }
                            }
                        }
                        Menu(tr("选择模型", en: "Select Model", in: l)) {
                            ForEach(models, id: \.self) { name in
                                Button(name) { s.settings.translationModel = name }
                            }
                        }.disabled(models.isEmpty)
                    }
                }
                if [.ollama, .afm].contains(s.settings.translator)
                    || (s.settings.translator == .live && (s.settings.translateMic || s.settings.mode == .room)
                        && [.ollama, .afm].contains(s.settings.micTranslator))
                {
                    HStack {
                        Text(tr("翻译提示词 · {target} 会替换成目标语言", en: "Translation prompt · {target} is replaced with the target language", in: l))
                        Spacer()
                        Button(tr("恢复默认", en: "Reset", in: l)) {
                            s.settings.translationPrompt = ""
                            promptDraft = s.settings.effectiveTranslationPrompt
                        }.buttonStyle(.link)
                    }
                    TextEditor(
                        text: Binding(
                            get: { promptDraft },
                            set: { value in
                                promptDraft = value
                                s.settings.translationPrompt =
                                    L10n.allDefaultTranslationPrompts.contains(value.clean) ? "" : value
                            })
                    ).frame(height: 82)
                    .onAppear { promptDraft = s.settings.effectiveTranslationPrompt }
                    .onChange(of: s.lang) { _, _ in
                        let trimmed = s.settings.translationPrompt.clean
                        if trimmed.isEmpty || L10n.allDefaultTranslationPrompts.contains(trimmed) {
                            promptDraft = s.settings.effectiveTranslationPrompt
                        }
                    }
                }
            }
            if !s.usesHyMTTranslator {
                Section(tr("本地翻译模型", en: "Local Translation Model", in: l)) {
                    HyMTControls(s: s)
                }
            }
            Section(tr("Apple 离线备用", en: "Apple Offline Fallback", in: l)) {
                if SystemCapabilities.supportsHeadlessAppleTranslation {
                    Text(tr(
                        "已安装且能译为 \(s.settings.target) 的语言",
                        en: "Installed languages that can translate to \(s.settings.target)",
                        in: l))
                    Text(
                        installed.isEmpty
                            ? tr("未检测到可用语言对", en: "No installed language pairs found", in: l)
                            : installed.sorted().map { L10n.languageName($0, in: l) }.joined(separator: tr("、", en: ", ", in: l)))
                    let pairSource = s.settings.translator.usesSourceLanguage ? s.settings.source : fallbackDownloadSource
                    if !s.settings.translator.usesSourceLanguage {
                        Picker(tr("下载语言包原文", en: "Pack Source Language", in: l), selection: $fallbackDownloadSource) {
                            ForEach(Array(Set(languages + ["en", "fr", "es", "zh-Hans"])).sorted(), id: \.self) {
                                Text(L10n.languageName($0, in: l))
                            }
                        }
                    }
                    HStack {
                        Button(tr("下载所选语言对", en: "Download Language Pair", in: l)) {
                            if #available(macOS 26.4, *) {
                                download = .init(
                                    source: .init(identifier: pairSource),
                                    target: .init(identifier: s.settings.target), preferredStrategy: .lowLatency)
                            } else {
                                download = .init(
                                    source: .init(identifier: pairSource),
                                    target: .init(identifier: s.settings.target))
                            }
                            download?.invalidate()
                        }.disabled(pairSource == "auto" || pairSource == s.settings.target)
                        Button(tr("刷新", en: "Refresh", in: l)) { Task { await refresh() } }
                    }
                    if s.settings.translator.usesSourceLanguage {
                        Text(tr(
                            "下载时先指定原文语言，完成后可切回自动识别。",
                            en: "Pick a specific source language to download; you can switch back to Auto-Detect afterward.",
                            in: l)).font(.caption)
                    }
                } else {
                    Text(tr(
                        "Apple 离线翻译需要 macOS 26 及以上版本。在 macOS 15 上可使用 Hy-MT3 1.8B、Google Live Translate、Google 翻译、DeepL 或本地 Ollama 翻译。",
                        en: "Apple offline translation requires macOS 26 or later. On macOS 15, use Hy-MT3 1.8B, Google Live Translate, Google Translate, DeepL, or local Ollama.",
                        in: l)).font(.caption).foregroundStyle(.secondary)
                }
                if !status.isEmpty { Text(status) }
            }
        }.formStyle(.grouped).task(id: s.settings.target) { await refresh() }
            .translationTask(download) { session in
                do {
                    try await session.prepareTranslation()
                    status = tr("离线语言已就绪", en: "Offline language pack ready", in: s.lang)
                } catch {
                    status = error.localizedDescription
                }
                await refresh()
            }
    }
}
struct PromptSettings: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label(
                            tr("回答语言变量 · {targetlanguage}", en: "Reply Language Variable · {targetlanguage}", in: l),
                            systemImage: "globe.badge.chevron.backward"
                        )
                        .font(.headline)
                        Spacer()
                        BadgePill(
                            text: s.settings.effectiveReplyLanguage,
                            tint: Color.jade, filled: true)
                    }
                    ReplyLanguagePicker(replyLanguage: $s.settings.replyLanguage, uiLanguage: l, compact: true)
                    Text(tr(
                        "在下方任意提示词中使用 {targetlanguage} 即可自动替换为当前回答语言；若手动改写提示词并去掉 {targetlanguage}（例如指定特定语言或双语格式），将优先以你的自定义提示词为准。",
                        en: "Use {targetlanguage} in any prompt below to inject your reply language dynamically. If you customize a prompt without {targetlanguage} (e.g. requesting a specific language or bilingual output), your custom prompt overrides this variable.",
                        in: l))
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(14)
                .background(Color.jade.opacity(0.065), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.jade.opacity(0.22)))

                DisclosureGroup {
                    Text(Prompt.policy(in: l, targetLanguage: s.settings.effectiveReplyLanguage))
                        .font(.callout)
                        .textSelection(.enabled)
                        .padding(.top, 6)
                } label: {
                    Text(tr("查看基础系统策略（默认使用 \(s.settings.effectiveReplyLanguage)，可被单条提示词覆盖）", en: "View Base System Policy (defaults to \(s.settings.effectiveReplyLanguage), overridable per prompt)", in: l))
                        .font(.callout.weight(.medium))
                }
                .padding(12)
                .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 10))

                ForEach(Action.allCases, id: \.self) { action in
                    let customized = s.settings.hasCustomPrompt(action)
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(spacing: 8) {
                            Text(action.title(in: l)).font(.headline)
                            if customized {
                                BadgePill(text: tr("已自定义", en: "Custom", key: "Custom.modified", in: l), tint: Color.jade, filled: true)
                            }
                            Spacer()
                            Button {
                                let current = s.settings.promptTemplate(action)
                                s.settings.prompts[action.rawValue] = current + " " + ReplyLanguages.token
                            } label: {
                                Text("+ \(ReplyLanguages.token)")
                                    .font(.system(.caption, design: .monospaced))
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                            Button(tr("恢复默认", en: "Restore Default", in: l)) {
                                s.settings.prompts[action.rawValue] = nil
                            }.buttonStyle(.link)
                        }
                        TextField(
                            tr("系统提示词", en: "Prompt instruction", in: l),
                            text: Binding(
                                get: {
                                    if let stored = s.settings.prompts[action.rawValue] {
                                        if stored.isEmpty || !Action.isBuiltInDefault(stored, for: action) {
                                            return stored
                                        }
                                    }
                                    return action.instruction(in: l)
                                },
                                set: { value in
                                    s.settings.prompts[action.rawValue] =
                                        Action.isBuiltInDefault(value, for: action)
                                        ? nil : value
                                }), axis: .vertical
                        )
                        .textFieldStyle(.plain).lineLimit(2...).padding(12).background(
                            .background, in: RoundedRectangle(cornerRadius: 9)
                        )
                        .overlay(RoundedRectangle(cornerRadius: 9).stroke(.secondary.opacity(0.2)))
                    }
                }
            }.padding(24)
        }
    }
}
struct IconSettings: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        Section(tr("Dock 图标", en: "Dock Icon", in: l)) {
            Picker(tr("普通模式", en: "Normal Mode", in: l), selection: $s.settings.normalIcon) {
                ForEach(DockIcon.allCases, id: \.self) { Text($0.title(in: l)).tag($0) }
            }
            Picker(tr("隐身模式", en: "Stealth Mode", in: l), selection: $s.settings.stealthIcon) {
                ForEach([DockIcon.launch, .activity, .finder], id: \.self) { Text($0.title(in: l)).tag($0) }
            }
        }
    }
}
struct AppearanceSettings: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        Section(tr("通用悬浮显示", en: "Shared Floating Display", in: l)) {
            PanelSharedControls(s: s)
        }
        Section(tr("会议模式", en: "Meeting Mode", in: l)) {
            PanelModeControls(s: s, scope: .meeting)
            Stepper(
                tr(
                    "小窗最窄 \(s.settings.minimumPanelWidth) 点",
                    en: "Minimum width \(s.settings.minimumPanelWidth) pt",
                    in: l),
                value: $s.settings.minimumPanelWidth, in: 620...1000, step: 20)
        }
        Section(tr("字幕模式", en: "Captions Mode", in: l)) {
            PanelModeControls(s: s, scope: .subtitles)
        }
        Section(tr("截图发送范围", en: "Screenshot Capture", in: l)) {
            Picker(tr("显示器", en: "Display", in: l), selection: $s.settings.display) {
                Text(tr("跟随会议小窗所在显示器", en: "Follow Display with Floating Panel", in: l)).tag(ScreenShot.follow)
                Text(tr("主显示器", en: "Main Display", in: l)).tag(UInt32(0))
                ForEach(NSScreen.screens, id: \.self) { screen in Text(screen.localizedName).tag(screen.displayID) }
            }
            Picker(tr("发送尺寸", en: "Image Size", in: l), selection: $s.settings.originalImage) {
                Text(tr("原始像素", en: "Original Resolution", in: l)).tag(true)
                Text(tr("压缩 · 长边最多 1920 像素", en: "Compressed · Max 1920 px", in: l)).tag(false)
            }
        }
        IconSettings(s: s)
    }
}
extension NSScreen {
    var displayID: UInt32 {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
}
struct LanguageChoice: View {
    let title: String
    @Binding var code: String
    let apple: Bool, installed: Set<String>
    var inherit = false, backup = false
    var lang: AppLanguage = L10n.current
    @State private var custom = false
    var body: some View {
        let choices = SpeechLanguages.common
        let manual = (custom || (!choices.contains(code) && !["", "auto"].contains(code)))
        Picker(
            title,
            selection: Binding(
                get: { manual ? "other" : code },
                set: { value in
                    custom = value == "other"
                    if !custom { code = value }
                })
        ) {
            if inherit {
                Text(
                    backup
                        ? tr("跟随声道（自动时用美国英语）", en: "Follow Track (en-US when Auto)", in: lang)
                        : tr("跟随主要语言", en: "Follow Primary Language", in: lang)
                ).tag("")
            }
            if !backup {
                Text(tr("自动识别", en: "Auto-Detect", in: lang)).tag("auto")
            }
            ForEach(choices, id: \.self) { id in
                Text((apple && installed.contains(id) ? "✓ " : "") + SpeechLanguages.name(id, in: lang)).tag(id)
            }
            Text(tr("其他…", en: "Other...", in: lang)).tag("other")
        }
        if manual { TextField(tr("语言代码，例如 de-DE", en: "Language code, e.g. es-ES or de-DE", in: lang), text: $code) }
    }
}
struct PreparationView: View {
    @ObservedObject var model: ModelPreparation
    var controls = false
    var lang: AppLanguage = L10n.current
    @State private var confirming = false
    var body: some View {
        if controls {
            HStack {
                Button(
                    model.installed
                        ? (model.ready
                            ? tr("已加载", en: "Loaded", in: lang)
                            : tr("提前加载模型", en: "Preload Model", in: lang))
                        : tr("下载 Nemotron 3.5", en: "Download Nemotron 3.5", in: lang)
                ) {
                    model.prepare(download: true)
                }.disabled(model.loading || model.ready)
                if model.installed {
                    Button(tr("删除模型", en: "Remove", in: lang)) { confirming = true }.disabled(model.loading)
                        .alert(
                            tr("将 Nemotron Core ML 模型移到废纸篓？", en: "Move Nemotron Core ML model to Trash?", in: lang),
                            isPresented: $confirming
                        ) {
                            Button(tr("删除", en: "Remove", in: lang), role: .destructive) { Task { await model.remove() } }
                            Button(tr("取消", en: "Cancel", in: lang), role: .cancel) {}
                        }
                }
                Button(tr("打开模型目录", en: "Open Models Folder", in: lang)) {
                    do { try Store.prepare(Nemo.root); NSWorkspace.shared.open(Nemo.root) } catch {
                        model.message = error.localizedDescription
                    }
                }
            }
        }
        if let fraction = model.progress {
            ProgressView(value: fraction) {
                Text(tr("下载进度 \(Int(fraction*100))%", en: "Downloading \(Int(fraction*100))%", in: lang))
            }
        }
        if controls || model.loading {
            HStack {
                if model.loading && model.progress == nil { ProgressView().controlSize(.small) }
                Text(model.message).font(.callout)
            }
        }
    }
}
struct Accounts: View {
    @ObservedObject var s: Session
    @State private var projects = [Int: String]()
    @State private var message = ""
    func refresh() { for slot in 0...1 { projects[slot] = try? GoogleAuth.project(slot) } }
    var body: some View {
        let l = s.lang
        Picker(tr("首选服务账号", en: "Primary Service Account", in: l), selection: $s.settings.primaryAccount) {
            Text(tr("账号 1", en: "Account 1", in: l)).tag(0)
            Text(tr("账号 2", en: "Account 2", in: l)).tag(1)
        }.disabled(s.active).onAppear { refresh() }
        ForEach(0...1, id: \.self) { slot in
            HStack {
                Text(
                    slot == s.settings.primaryAccount
                        ? tr("主用", en: "Primary", in: l)
                        : tr("备用", en: "Backup", in: l)
                ).foregroundStyle(.secondary)
                Text(projects[slot] ?? tr("未导入", en: "Not imported", in: l)).lineLimit(1)
                Spacer()
                Button(tr("导入 JSON", en: "Import JSON", in: l)) { importAccount(slot) }
                Button(tr("移除", en: "Remove", key: "Remove.unlink", in: l)) {
                    do {
                        try Vault.put(GoogleAuth.slots[slot], ""); refresh()
                        Task { await GoogleAuth.shared.reset() }
                    } catch { message = error.localizedDescription }
                }.disabled(projects[slot] == nil)
            }.disabled(s.active)
        }
        if !message.isEmpty { Text(message).font(.callout) }
    }
    func importAccount(_ slot: Int) {
        let l = s.lang
        let panel = NSOpenPanel(); panel.allowedContentTypes = [.json]
        if s.settings.stealth { panel.sharingType = .none }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try Data(contentsOf: url), json = try object(data)
            guard let id = json["project_id"] as? String, json["private_key"] is String,
                json["client_email"] is String
            else {
                throw Failure(tr("不是 Google Cloud 服务账号 JSON", en: "Not a valid Google Cloud service account JSON", in: l))
            }
            try Vault.put(GoogleAuth.slots[slot], String(decoding: data, as: UTF8.self))
            message = tr("已导入 ", en: "Imported ", in: l) + id
            refresh(); Task { await GoogleAuth.shared.reset() }
        } catch { message = error.localizedDescription }
    }
}
enum PanelSettingsScope { case meeting, subtitles }

private struct TranslationLayoutControls: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        Toggle(
            tr("译文按句换行", en: "Line breaks in translation", in: l),
            isOn: $s.settings.translationLineBreaks)
        Picker(tr("同行句间距", en: "Spacing", in: l), selection: $s.settings.translationWideSpacing) {
            Text(tr("三个空格", en: "Three spaces", in: l)).tag(true)
            Text(tr("自然间距", en: "Natural", in: l)).tag(false)
        }
        .pickerStyle(.segmented)
        .disabled(s.settings.translationLineBreaks)
    }
}

struct PanelSharedControls: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        Toggle(tr("字幕模式", en: "Captions Mode", in: l), isOn: $s.settings.subtitles)
        Toggle(
            tr("显示翻译", en: "Show Translation", in: l),
            isOn: Binding(
                get: { s.settings.translationVisible },
                set: { if $0 != s.settings.translationVisible { s.toggleTranslation() } }))
        TranslationLayoutControls(s: s)
        Picker(tr("主题", en: "Theme", in: l), selection: $s.settings.light) {
            Text(tr("深色", en: "Dark", in: l)).tag(false)
            Text(tr("浅色", en: "Light", in: l)).tag(true)
        }.pickerStyle(.segmented)
        Toggle(tr("线上会议显示麦克风转录", en: "Show mic transcript in online meetings", in: l), isOn: $s.settings.showMic)
        Slider(value: $s.settings.opacity, in: 0...1) {
            Text(tr("背景不透明度 \(Int(s.settings.opacity*100))%", en: "Background Opacity \(Int(s.settings.opacity*100))%", in: l))
        }
    }
}

struct PanelModeControls: View {
    @ObservedObject var s: Session
    let scope: PanelSettingsScope
    var body: some View {
        let l = s.lang
        if scope == .subtitles {
            Stepper(tr("字幕字号 \(Int(s.settings.subtitleFontSize))", en: "Captions Font Size \(Int(s.settings.subtitleFontSize))", in: l), value: $s.settings.subtitleFontSize, in: 12...36)
            Stepper(tr("转录显示 \(s.settings.subtitleLines) 行", en: "Transcript Lines \(s.settings.subtitleLines)", in: l), value: $s.settings.subtitleLines, in: 0...12)
            Stepper(tr("译文显示 \(s.settings.subtitleTranslatedLines) 行", en: "Translation Lines \(s.settings.subtitleTranslatedLines)", in: l), value: $s.settings.subtitleTranslatedLines, in: 0...12)
        } else {
            Stepper(tr("会议字号 \(Int(s.settings.fontSize))", en: "Meeting Font Size \(Int(s.settings.fontSize))", in: l), value: $s.settings.fontSize, in: 12...24)
            Stepper(tr("转录显示 \(s.settings.lines) 行", en: "Transcript Lines \(s.settings.lines)", in: l), value: $s.settings.lines, in: 0...12)
            Stepper(tr("译文显示 \(s.settings.translatedLines) 行", en: "Translation Lines \(s.settings.translatedLines)", in: l), value: $s.settings.translatedLines, in: 0...12)
        }
    }
}

struct PanelControls: View {
    @ObservedObject var s: Session
    let scope: PanelSettingsScope
    var body: some View {
        PanelSharedControls(s: s)
        Divider()
        PanelModeControls(s: s, scope: scope)
    }
}
