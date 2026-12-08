import Speech
import SwiftUI
import Translation

private enum PrefTab: CaseIterable, Hashable {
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
        case .audio: return tr("声音", en: "Audio", fr: "Audio", es: "Audio", in: lang)
        case .speech: return tr("转录", en: "Speech", fr: "Dictée", es: "Voz", in: lang)
        case .translation: return tr("翻译", en: "Translate", fr: "Traduire", es: "Traducir", in: lang)
        case .models: return tr("回答模型", en: "Models", fr: "Modèles", es: "Modelos", in: lang)
        case .prompts: return tr("提示词", en: "Prompts", fr: "Prompts", es: "Prompts", in: lang)
        case .appearance: return tr("小窗与截图", en: "Panel", fr: "Fenêtre", es: "Panel", in: lang)
        case .shortcuts: return tr("快捷键", en: "Shortcuts", fr: "Raccourcis", es: "Atajos", in: lang)
        case .secrets: return tr("密钥", en: "Keys", fr: "Clés", es: "Claves", in: lang)
        case .general: return tr("通用", en: "General", fr: "Général", es: "General", in: lang)
        }
    }
}

struct Preferences: View {
    @ObservedObject var s: Session
    @State private var tab: PrefTab = .audio
    var body: some View {
        let l = s.lang
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                ForEach(PrefTab.allCases, id: \.self) { item in
                    Button {
                        tab = item
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: item.icon).font(.title3)
                            Text(item.title(in: l)).font(.callout.weight(.medium)).lineLimit(1)
                        }.frame(maxWidth: .infinity).padding(.vertical, 10)
                            .foregroundStyle(tab == item ? Color.jade : Color.secondary)
                            .background(
                                tab == item ? Color.jade.opacity(0.12) : .clear,
                                in: RoundedRectangle(cornerRadius: 10)
                            ).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 20).padding(.vertical, 12)
            Divider()
            switch tab {
            case .audio: AudioSettings(s: s)
            case .speech: SpeechSettings(s: s).disabled(s.active || s.changing || s.importing)
            case .translation: TranslationSettings(s: s).disabled(s.active || s.changing)
            case .models: ModelSettings(s: s)
            case .shortcuts: if let keys = s.windows?.keys { ShortcutEditor(s: s, keys: keys) }
            case .prompts: PromptSettings(s: s)
            case .appearance: Form { AppearanceSettings(s: s) }.formStyle(.grouped)
            case .general:
                Form {
                    Section(tr("语言", en: "Language", fr: "Langue", es: "Idioma", in: l)) {
                        Picker(tr("界面与默认回答语言", en: "Interface & Default Reply Language", fr: "Langue de l'interface et des réponses", es: "Idioma de la interfaz y respuestas", in: l), selection: $s.settings.uiLanguage) {
                            ForEach(AppLanguage.allCases) { choice in
                                Text(choice.pickerLabel(in: l)).tag(choice)
                            }
                        }
                        Text(tr(
                            "切换后立即更新界面文案，以及所有未自定义的预设提示词与回答语言。",
                            en: "Immediately updates the UI as well as all non-customized default prompts and AI reply language.",
                            fr: "Met immédiatement à jour l'interface, les prompts par défaut non modifiés et la langue des réponses IA.",
                            es: "Actualiza de inmediato la interfaz, los prompts predeterminados sin personalizar y el idioma de respuesta de la IA.",
                            in: l)).font(.caption).foregroundStyle(.secondary)
                    }
                    Section(tr("自动结束", en: "Auto-Stop", fr: "Arrêt automatique", es: "Cierre automático", in: l)) {
                        Toggle(
                            tr("长时间无转录和操作时自动结束会议", en: "Auto-end meeting after inactivity", fr: "Terminer automatiquement après inactivité", es: "Finalizar reunión automáticamente por inactividad", in: l),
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
                                    fr: "Compte à rebours d'1 min après \(s.settings.autoStopMinutes) min d'inactivité",
                                    es: "Cuenta regresiva de 1 min tras \(s.settings.autoStopMinutes) min sin actividad",
                                    in: l),
                                value: $s.settings.autoStopMinutes, in: 1...60)
                        }
                        Text(tr(
                            "倒计时期间可随时取消并重置计时；隐身模式下自动结束后静默保存，不会弹出主窗口。",
                            en: "You can cancel and reset the timer during the countdown. In Stealth Mode, auto-stop saves silently without popping up the main window.",
                            fr: "Tu peux annuler et réinitialiser pendant le compte à rebours. En mode discret, l'arrêt automatique enregistre sans ouvrir la fenêtre principale.",
                            es: "Puedes cancelar y reiniciar durante la cuenta regresiva. En modo oculto, el cierre automático guarda en silencio sin abrir la ventana principal.",
                            in: l)).font(.caption).foregroundStyle(.secondary)
                    }
                    Section(tr("会议记录", en: "Meeting History", fr: "Historique des réunions", es: "Historial de reuniones", in: l)) {
                        Toggle(tr("删除记录时将会议文件夹一起移到废纸篓", en: "Move meeting folder to Trash when deleting a record", fr: "Déplacer le dossier dans la Corbeille lors de la suppression", es: "Mover la carpeta de la reunión a la Papelera al eliminar", in: l), isOn: $s.settings.trashMeetingFiles)
                        Text(tr(
                            "默认仅从历史中移除。开启后会同时移走录音、转录、截图和会议资料。导入前的源文件保留。",
                            en: "By default, records are only hidden from history. Enabling this also trashes recordings, transcripts, screenshots, and notes. Original imported files remain untouched.",
                            fr: "Par défaut, la réunion est seulement retirée de l'historique. Cette option déplace aussi l'audio, la transcription, les captures et notes. Les fichiers importés d'origine sont conservés.",
                            es: "Por defecto solo se oculta del historial. Si lo activas, también se envían a la Papelera el audio, la transcripción, las capturas y notas. Los archivos importados originales se conservan.",
                            in: l))
                    }
                    IconSettings(s: s)
                }.formStyle(.grouped)
            case .secrets: Secrets(s: s)
            }
        }.onChange(of: tab) { _, _ in if s.preview { Task { await s.stop() } } }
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
            Section(tr("采集范围", en: "Capture Sources", fr: "Sources audio", es: "Fuentes de captura", in: l)) {
                Picker(tr("会议模式", en: "Meeting Mode", fr: "Mode de réunion", es: "Modo de reunión", in: l), selection: $s.settings.mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.title(in: l)).tag($0) }
                }.disabled(s.active || s.changing)
                Text(s.settings.mode.detail(in: l)).foregroundStyle(.secondary)
                if s.settings.mode != .listen {
                    Picker(tr("输入设备", en: "Input Device", fr: "Périphérique d'entrée", es: "Dispositivo de entrada", in: l), selection: $s.settings.mic) {
                        Text(tr("系统默认麦克风", en: "System Default Microphone", fr: "Micro système par défaut", es: "Micrófono predeterminado del sistema", in: l)).tag("")
                        ForEach(inputs) { Text($0.name).tag($0.id) }
                    }.disabled(s.changing)
                    Toggle(tr("开始时优先从 Core Audio 直接读取麦克风", en: "Prefer direct Core Audio microphone input on start", fr: "Préférer l'entrée micro directe Core Audio au démarrage", es: "Preferir entrada directa de micrófono Core Audio al iniciar", in: l), isOn: $s.settings.directMic).disabled(
                        s.changing || s.active)
                    if s.active {
                        HStack {
                            Text(
                                s.directMic
                                    ? tr("采集方式 · Core Audio 直接输入", en: "Capture · Core Audio Direct", fr: "Capture · Core Audio directe", es: "Captura · Core Audio directa", in: l)
                                    : tr("采集方式 · 共享输入", en: "Capture · Shared Input", fr: "Capture · Entrée partagée", es: "Captura · Entrada compartida", in: l))
                            Spacer()
                            Button(tr("切换采集方式", en: "Switch Mode", fr: "Changer de mode", es: "Cambiar modo", in: l)) { s.switchMicrophone() }
                            Button(tr("重新连接麦克风", en: "Reconnect Mic", fr: "Reconnecter le micro", es: "Reconectar mic", in: l)) { s.restart(.mic) }
                        }.disabled(s.changing)
                    }
                }
                if s.settings.mode != .room {
                    Picker(tr("输出设备", en: "Output Device", fr: "Périphérique de sortie", es: "Dispositivo de salida", in: l), selection: $s.settings.output) {
                        Text(tr("所有系统输出", en: "All System Output", fr: "Toute la sortie système", es: "Toda la salida del sistema", in: l)).tag("")
                        ForEach(outputs) { Text($0.name).tag($0.id) }
                    }.disabled(s.active || s.changing)
                    if s.settings.output.isEmpty {
                        Toggle(tr("使用 ScreenCaptureKit 采集系统声音", en: "Capture system audio with ScreenCaptureKit", fr: "Capturer l'audio système avec ScreenCaptureKit", es: "Capturar audio del sistema con ScreenCaptureKit", in: l), isOn: $s.settings.useScreenAudio).disabled(
                            s.active || s.changing)
                    }
                }
                Button(tr("刷新设备", en: "Refresh Devices", fr: "Actualiser les périphériques", es: "Actualizar dispositivos", in: l)) {
                    Task { await refreshDevices() }
                }
            }
            Section(tr("实时电平", en: "Live Levels", fr: "Niveaux en direct", es: "Niveles en vivo", in: l)) {
                ForEach(s.settings.mode.sources, id: \.self) { src in
                    Meter(s: s, src: src)
                    if s.recording {
                        LabeledContent(
                            src.label(in: l) + tr("转录", en: " ASR", fr: " · Transcription", es: " · Transcripción", in: l),
                            value: s.currentASR[src]?.title(in: l) ?? tr("未连接", en: "Disconnected", fr: "Déconnecté", es: "Desconectado", in: l))
                    }
                }
                if !s.recording {
                    Button(
                        s.preview
                            ? tr("停止测试", en: "Stop Test", fr: "Arrêter le test", es: "Detener prueba", in: l)
                            : tr("测试声音", en: "Test Audio", fr: "Tester l'audio", es: "Probar audio", in: l)
                    ) {
                        Task { if s.preview { await s.stop() } else { await s.start(test: true) } }
                    }.disabled(s.changing)
                    Text(tr("测试期间不录音、不上传。", en: "Nothing is recorded or uploaded during testing.", fr: "Aucun enregistrement ni envoi pendant le test.", es: "No se graba ni se sube nada durante la prueba.", in: l)).font(.caption)
                }
                Stepper(
                    tr("连续 \(s.settings.silence) 秒无声时提醒", en: "Warn after \(s.settings.silence)s of silence", fr: "Alerter après \(s.settings.silence) s de silence", es: "Avisar tras \(s.settings.silence) s de silencio", in: l),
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
    func refresh() async {
        let choices = s.settings.speechPacks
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
        let l = s.lang
        guard let locale = resolved[code] else { return }
        working = true
        Task {
            let removed = await AssetInventory.release(reservedLocale: locale)
            status = removed
                ? tr("已取消保留，macOS 将按需清理。", en: "Reservation released; macOS will reclaim space as needed.", fr: "Réservation libérée ; macOS nettoiera au besoin.", es: "Reserva liberada; macOS limpiará el espacio si lo necesita.", in: l)
                : tr("未能取消保留，请刷新后重试。", en: "Could not release reservation. Refresh and try again.", fr: "Impossible de libérer la réservation. Actualise et réessaie.", es: "No se pudo liberar la reserva. Actualiza e inténtalo de nuevo.", in: l)
            await refresh()
            working = false
        }
    }
    func install(_ code: String) {
        let l = s.lang
        working = true; status = tr("正在安装 ", en: "Installing ", fr: "Installation de ", es: "Instalando ", in: l) + code
        Task {
            do {
                try await Recognition.install(code)
                status = tr("安装完成", en: "Installed", fr: "Installé", es: "Instalado", in: l)
            } catch {
                status = error.localizedDescription
            }
            await refresh(); working = false
        }
    }
    var body: some View {
        let l = s.lang
        Form {
            Section(tr("语音识别", en: "Speech Recognition", fr: "Reconnaissance vocale", es: "Reconocimiento de voz", in: l)) {
                Picker(tr("转录服务", en: "Transcription Engine", fr: "Moteur de transcription", es: "Motor de transcripción", in: l), selection: $s.settings.asr) {
                    ForEach(ASR.allCases, id: \.self) { Text($0.title(in: l)).tag($0) }
                }
                LanguageChoice(
                    title: tr("主要语言", en: "Primary Language", fr: "Langue principale", es: "Idioma principal", in: l),
                    code: $s.settings.speech, apple: s.settings.asr == .apple,
                    installed: installed, lang: l)
                LanguageChoice(
                    title: tr("麦克风语言", en: "Microphone Language", fr: "Langue du micro", es: "Idioma del micrófono", in: l),
                    code: $s.settings.micSpeech, apple: s.settings.asr == .apple,
                    installed: installed, inherit: true, lang: l)
                switch s.settings.asr {
                case .whisper:
                    TextField(tr("whisper.cpp 服务地址", en: "whisper.cpp Server URL", fr: "URL du serveur whisper.cpp", es: "URL del servidor whisper.cpp", in: l), text: $s.settings.whisper)
                case .mlx, .qwenSmall, .qwenLarge:
                    if let model = s.settings.asr.localModel { MLXControls(s: s, model: model) }
                case .nemo:
                    PreparationView(model: s.preparation, controls: true, lang: l)
                case .soniox:
                    TextField(tr("流式模型", en: "Streaming Model", fr: "Modèle streaming", es: "Modelo en streaming", in: l), text: $s.settings.sonioxModel)
                default: EmptyView()
                }
            }
            if s.settings.asr != .apple {
                Section(tr("备用转录", en: "Fallback Transcription", fr: "Transcription de secours", es: "Transcripción de respaldo", in: l)) {
                    if !s.settings.asr.isLocal {
                        Picker(tr("联网失败时", en: "On Cloud Failure", fr: "En cas d'erreur cloud", es: "Si falla la nube", in: l), selection: $s.settings.backupASR) {
                            ForEach(ASR.localChoices, id: \.self) { Text($0.title(in: l)).tag($0) }
                        }
                        if let model = s.settings.backupASR.localModel { MLXControls(s: s, model: model) }
                        if s.settings.backupASR == .nemo { PreparationView(model: s.preparation, controls: true, lang: l) }
                    }
                    LanguageChoice(
                        title: tr("Apple 备用语言", en: "Apple Fallback Language", fr: "Langue de secours Apple", es: "Idioma de respaldo Apple", in: l),
                        code: $s.settings.appleBackupLanguage,
                        apple: true, installed: installed, inherit: true, backup: true, lang: l)
                }
            }
            if s.settings.asr == .apple && [s.settings.speech, s.settings.micSpeech].contains("auto") {
                Section(tr("自动识别所需模型", en: "Model Required for Auto-Detect", fr: "Modèle requis pour l'auto-détection", es: "Modelo necesario para detección automática", in: l)) {
                    MLXControls(s: s, model: .small)
                }
            }
            Section {
                ForEach(s.settings.speechPacks, id: \.self) { code in
                    HStack {
                        Text(SpeechLanguages.name(code, in: l))
                        Spacer()
                        if !checked.contains(code) {
                            ProgressView().controlSize(.small)
                        } else if resolved[code] == nil {
                            Text(tr("不支持此语言", en: "Unsupported", fr: "Non pris en charge", es: "No compatible", in: l)).foregroundStyle(.secondary)
                        } else if installed.contains(code) {
                            Text(tr("已离线", en: "Offline Ready", fr: "Hors ligne", es: "Sin conexión", in: l)).foregroundStyle(.secondary)
                            Menu {
                                if reserved.contains(code) {
                                    Button(tr("取消保留，由系统按需清理", en: "Release Reservation", fr: "Libérer la réservation", es: "Liberar reserva", in: l)) { release(code) }
                                } else {
                                    Button(tr("保持离线可用", en: "Keep Available Offline", fr: "Garder hors ligne", es: "Mantener sin conexión", in: l)) { install(code) }
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                            }
                            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().disabled(working)
                        } else {
                            Button(tr("下载", en: "Download", fr: "Télécharger", es: "Descargar", in: l)) { install(code) }.disabled(working)
                        }
                    }
                }
                if !status.isEmpty { Text(status).font(.callout) }
            } header: {
                HStack {
                    Text(tr("Apple Speech 离线语言", en: "Apple Speech Offline Languages", fr: "Langues hors ligne Apple Speech", es: "Idiomas sin conexión de Apple Speech", in: l))
                    Spacer()
                    Button {
                        Task { await refresh() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(.plain).accessibilityLabel(tr("刷新语言包", en: "Refresh Language Packs", fr: "Actualiser les packs", es: "Actualizar idiomas", in: l))
                }
            }
        }.formStyle(.grouped).task(id: s.settings.speechPacks) { await refresh() }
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
                Text(tr("已安装", en: "Installed", fr: "Installé", es: "Instalado", in: l))
                Button(tr("删除模型", en: "Remove", fr: "Supprimer", es: "Eliminar", in: l)) { confirming = true }
            } else {
                Button(tr("下载模型", en: "Download", fr: "Télécharger", es: "Descargar", in: l)) { s.manage(model, remove: false) }
            }
        }.disabled(s.managingModel != nil)
            .alert(
                tr(
                    "将 \(model.rawValue) 移到废纸篓？",
                    en: "Move \(model.rawValue) to Trash?",
                    fr: "Placer \(model.rawValue) dans la Corbeille ?",
                    es: "¿Mover \(model.rawValue) a la Papelera?",
                    in: l),
                isPresented: $confirming
            ) {
                Button(tr("删除", en: "Remove", fr: "Supprimer", es: "Eliminar", in: l), role: .destructive) { s.manage(model, remove: true) }
                Button(tr("取消", en: "Cancel", fr: "Annuler", es: "Cancelar", in: l), role: .cancel) {}
            }
        if s.managingModel == model {
            TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                let fraction = model.downloadFraction
                ProgressView(value: fraction) {
                    Text(tr("下载进度 \(Int(fraction * 100))%", en: "Downloading \(Int(fraction * 100))%", fr: "Téléchargement \(Int(fraction * 100)) %", es: "Descargando \(Int(fraction * 100)) %", in: l))
                }
            }
        }
        if !s.modelMessage.isEmpty { Text(s.modelMessage) }
        if !s.mlxStatus.isEmpty { Text(s.mlxStatus) }
    }
}
struct TranslationSettings: View {
    @ObservedObject var s: Session
    @State private var languages = [String]()
    @State private var installed = Set<String>()
    @State private var status = ""
    @State private var models = [String]()
    @State private var download: TranslationSession.Configuration?
    @State private var promptDraft = ""
    func refresh() async {
        let list = await Offline.languages(s.settings.target)
        languages = list.map { $0.0 }; installed = Set(list.filter { $0.1 }.map { $0.0 })
    }
    var body: some View {
        let l = s.lang
        Form {
            Section(tr("实时字幕", en: "Live Captions", fr: "Sous-titres en direct", es: "Subtítulos en vivo", in: l)) {
                Picker(tr("翻译方式", en: "Translation Engine", fr: "Moteur de traduction", es: "Motor de traducción", in: l), selection: $s.settings.translator) {
                    ForEach(Translator.allCases, id: \.self) { Text($0.title(in: l)).tag($0) }
                }
                Toggle(tr("同时翻译麦克风转录", en: "Also translate microphone transcript", fr: "Traduire aussi le micro", es: "Traducir también el micrófono", in: l), isOn: $s.settings.translateMic)
                if (s.settings.translateMic || s.settings.mode == .room) && s.settings.translator == .live {
                    Picker(tr("麦克风文本翻译", en: "Microphone Text Translation", fr: "Traduction texte du micro", es: "Traducción de texto del micrófono", in: l), selection: $s.settings.micTranslator) {
                        ForEach([Translator.apple, .google, .deepl, .ollama], id: \.self) { Text($0.title(in: l)).tag($0) }
                    }
                }
                Picker(tr("原文语言", en: "Source Language", fr: "Langue source", es: "Idioma de origen", in: l), selection: $s.settings.source) {
                    Text(tr("自动识别", en: "Auto-Detect", fr: "Automatique", es: "Automático", in: l)).tag("auto")
                    ForEach(Array(Set(languages + ["en", "fr", "es", "zh-Hans"])).sorted(), id: \.self) {
                        Text(L10n.languageName($0, in: l))
                    }
                }
                Picker(tr("译文语言", en: "Target Language", fr: "Langue cible", es: "Idioma de destino", in: l), selection: $s.settings.target) {
                    ForEach(Array(Set(languages + ["zh-Hans", "en", "fr", "es"])).sorted(), id: \.self) {
                        Text(L10n.languageName($0, in: l))
                    }
                }
                if s.settings.translator == .live {
                    Accounts(s: s)
                    TextField(tr("Vertex AI 模型", en: "Vertex AI Model", fr: "Modèle Vertex AI", es: "Modelo Vertex AI", in: l), text: $s.settings.liveModel)
                }
                if s.settings.translator == .ollama
                    || (s.settings.translator == .live && (s.settings.translateMic || s.settings.mode == .room)
                        && s.settings.micTranslator == .ollama)
                {
                    TextField(tr("Ollama 地址", en: "Ollama URL", fr: "URL Ollama", es: "URL de Ollama", in: l), text: $s.settings.ollama)
                    TextField(tr("翻译模型", en: "Translation Model", fr: "Modèle de traduction", es: "Modelo de traducción", in: l), text: $s.settings.translationModel)
                    HStack {
                        Button(tr("获取模型", en: "Fetch Models", fr: "Lister les modèles", es: "Obtener modelos", in: l)) {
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
                        Menu(tr("选择模型", en: "Select Model", fr: "Choisir un modèle", es: "Elegir modelo", in: l)) {
                            ForEach(models, id: \.self) { name in
                                Button(name) { s.settings.translationModel = name }
                            }
                        }.disabled(models.isEmpty)
                    }
                    HStack {
                        Text(tr("翻译提示词 · {target} 会替换成目标语言", en: "Translation prompt · {target} is replaced with the target language", fr: "Prompt de traduction · {target} est remplacé par la langue cible", es: "Prompt de traducción · {target} se reemplaza por el idioma destino", in: l))
                        Spacer()
                        Button(tr("恢复默认", en: "Reset", fr: "Réinitialiser", es: "Restablecer", in: l)) {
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
            Section(tr("Apple 离线备用", en: "Apple Offline Fallback", fr: "Secours hors ligne Apple", es: "Respaldo sin conexión de Apple", in: l)) {
                Text(tr(
                    "已安装且能译为 \(s.settings.target) 的语言",
                    en: "Installed languages that can translate to \(s.settings.target)",
                    fr: "Langues installées pouvant traduire vers \(s.settings.target)",
                    es: "Idiomas instalados que pueden traducir a \(s.settings.target)",
                    in: l))
                Text(
                    installed.isEmpty
                        ? tr("未检测到可用语言对", en: "No installed language pairs found", fr: "Aucune paire de langues installée", es: "No se encontraron pares instalados", in: l)
                        : installed.sorted().map { L10n.languageName($0, in: l) }.joined(separator: tr("、", en: ", ", fr: ", ", es: ", ", in: l)))
                HStack {
                    Button(tr("下载所选语言对", en: "Download Language Pair", fr: "Télécharger la paire", es: "Descargar par de idiomas", in: l)) {
                        download = .init(
                            source: .init(identifier: s.settings.source),
                            target: .init(identifier: s.settings.target), preferredStrategy: .lowLatency)
                        download?.invalidate()
                    }.disabled(s.settings.source == "auto" || s.settings.source == s.settings.target)
                    Button(tr("刷新", en: "Refresh", fr: "Actualiser", es: "Actualizar", in: l)) { Task { await refresh() } }
                }
                Text(tr(
                    "下载时先指定原文语言，完成后可切回自动识别。",
                    en: "Pick a specific source language to download; you can switch back to Auto-Detect afterward.",
                    fr: "Choisis d'abord une langue source pour télécharger, puis repasse en Automatique.",
                    es: "Elige primero un idioma de origen para descargar; luego puedes volver a Automático.",
                    in: l)).font(.caption)
                if !status.isEmpty { Text(status) }
            }
        }.formStyle(.grouped).task(id: s.settings.target) { await refresh() }
            .translationTask(download) { session in
                do {
                    try await session.prepareTranslation()
                    status = tr("离线语言已就绪", en: "Offline language pack ready", fr: "Pack hors ligne prêt", es: "Idioma sin conexión listo", in: s.lang)
                } catch {
                    status = error.localizedDescription
                }
                await refresh()
            }
    }
}
struct ModelSettings: View {
    @ObservedObject var s: Session
    @State private var lists = [Provider: [String]]()
    @State private var message = ""
    @State private var pickingProvider: Provider?
    @State private var fetching: Provider?
    private func fetchModels(for p: Provider) async {
        let lang = s.lang
        fetching = p
        defer { if fetching == p { fetching = nil } }
        do {
            let ids = try await Models.list(p, s.settings)
            lists[p] = ids
            message = tr(
                "\(p.title(in: lang)) 返回 \(ids.count) 个模型，可单选或多选。",
                en: "\(p.title(in: lang)) returned \(ids.count) models. Select one or more.",
                fr: "\(p.title(in: lang)) a renvoyé \(ids.count) modèles. Sélectionne un ou plusieurs.",
                es: "\(p.title(in: lang)) devolvió \(ids.count) modelos. Elige uno o varios.",
                in: lang)
        } catch { message = error.localizedDescription }
    }
    var body: some View {
        let l = s.lang
        Form {
            Section(tr("按从上到下的顺序尝试已启用模型", en: "Enabled models are tried from top to bottom", fr: "Les modèles activés sont essayés dans l'ordre", es: "Los modelos activados se prueban de arriba abajo", in: l)) {
                Text(tr(
                    "请求失败或没有内容时，完整资料会发送给下一个启用的模型。截图需要支持图片的模型。每个供应商可多选多个模型。",
                    en: "If a request fails or returns empty, the full context is sent to the next enabled model. Screenshots require a vision-capable model. You can select multiple models per provider.",
                    fr: "En cas d'échec ou de réponse vide, le contexte complet passe au modèle activé suivant. Les captures nécessitent un modèle vision. Tu peux choisir plusieurs modèles par fournisseur.",
                    es: "Si una solicitud falla o viene vacía, el contexto completo pasa al siguiente modelo activado. Las capturas requieren un modelo con visión. Puedes elegir varios modelos por proveedor.",
                    in: l))
                TextField(tr("OpenAI 兼容地址（含 /v1）", en: "OpenAI-Compatible Base URL (including /v1)", fr: "URL compatible OpenAI (avec /v1)", es: "URL compatible con OpenAI (incluyendo /v1)", in: l), text: $s.settings.endpoint)
                Toggle(tr("结束后自动请求会议总结", en: "Automatically summarize when a meeting ends", fr: "Générer un compte rendu automatiquement à la fin", es: "Generar resumen automáticamente al finalizar", in: l), isOn: $s.settings.autoSummary)
                if !message.isEmpty { Text(message).foregroundStyle(.secondary) }
            }
            ForEach($s.settings.routes) { $route in
                Section {
                    HStack {
                        Toggle(route.provider.title(in: l), isOn: $route.enabled)
                        Spacer()
                        Button(tr("上移", en: "Up", fr: "Monter", es: "Subir", in: l)) { move(route, -1) }
                        Button(tr("下移", en: "Down", fr: "Descendre", es: "Bajar", in: l)) { move(route, 1) }
                        Button(tr("移除", en: "Remove", fr: "Retirer", es: "Quitar", in: l)) { s.settings.routes.removeAll { $0.id == route.id } }
                    }
                    HStack {
                        TextField(tr("模型 ID", en: "Model ID", fr: "ID du modèle", es: "ID del modelo", in: l), text: $route.model)
                        Button(
                            fetching == route.provider
                                ? tr("获取中…", en: "Fetching...", fr: "Chargement…", es: "Obteniendo…", in: l)
                                : tr("获取模型", en: "Fetch", fr: "Lister", es: "Obtener", in: l)
                        ) {
                            let p = route.provider
                            Task { await fetchModels(for: p) }
                        }.disabled(fetching == route.provider)
                        Button(tr("选择模型", en: "Select Models", fr: "Choisir", es: "Elegir", in: l)) {
                            pickingProvider = route.provider
                        }.frame(minWidth: 96)
                    }
                }
            }
            Menu(tr("添加备用模型", en: "Add Fallback Model", fr: "Ajouter un modèle de secours", es: "Añadir modelo de respaldo", in: l)) {
                ForEach(Provider.allCases, id: \.self) { p in
                    Button(p.title(in: l)) { s.settings.routes.append(ModelRoute(provider: p)) }
                }
            }
        }.formStyle(.grouped)
            .sheet(item: $pickingProvider) { provider in
                ModelPickerSheet(
                    s: s,
                    provider: provider,
                    models: Binding(get: { lists[provider] ?? [] }, set: { lists[provider] = $0 })
                )
            }
    }
    func move(_ route: ModelRoute, _ delta: Int) {
        guard let i = s.settings.routes.firstIndex(of: route), s.settings.routes.indices.contains(i + delta) else {
            return
        }
        s.settings.routes.swapAt(i, i + delta)
    }
}
extension Provider: Identifiable { var id: String { rawValue } }
private struct ModelPickerSheet: View {
    @ObservedObject var s: Session
    let provider: Provider
    @Binding var models: [String]
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var loading = false
    @State private var error = ""

    private var filtered: [String] {
        let q = query.clean.lowercased()
        guard !q.isEmpty else { return models }
        return models.filter { $0.lowercased().contains(q) }
    }

    private func load() async {
        loading = true; error = ""
        defer { loading = false }
        do {
            models = try await Models.list(provider, s.settings)
        } catch {
            self.error = error.localizedDescription
        }
    }

    var body: some View {
        let l = s.lang
        let selected = s.settings.selectedModels(for: provider)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(provider.title(in: l) + " · " + tr("选择模型", en: "Select Models", fr: "Choisir des modèles", es: "Elegir modelos", in: l))
                        .font(.headline)
                    Text(
                        tr(
                            "可勾选一个或多个模型，将自动加入启用列表（已选 \(selected.count) 个）",
                            en: "Check one or more models to add them to your enabled list (\(selected.count) selected)",
                            fr: "Coche un ou plusieurs modèles à activer (\(selected.count) sélectionné(s))",
                            es: "Marca uno o varios modelos para activarlos (\(selected.count) seleccionado(s))",
                            in: l)
                    ).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(tr("刷新", en: "Refresh", fr: "Actualiser", es: "Actualizar", in: l)) {
                    Task { await load() }
                }.disabled(loading)
            }
            TextField(tr("搜索模型 ID…", en: "Filter model IDs...", fr: "Filtrer les modèles…", es: "Filtrar modelos…", in: l), text: $query)
                .textFieldStyle(.roundedBorder)
            if !error.isEmpty {
                Text(error).font(.callout).foregroundStyle(.red).textSelection(.enabled)
            }
            if loading && models.isEmpty {
                VStack(spacing: 8) {
                    ProgressView()
                    Text(tr("正在获取可用模型…", en: "Fetching available models...", fr: "Récupération des modèles…", es: "Obteniendo modelos…", in: l))
                        .font(.callout).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filtered.isEmpty {
                Text(
                    models.isEmpty
                        ? tr("暂无可用模型，请检查密钥与地址后点「刷新」。", en: "No models loaded. Check your API key and URL, then click Refresh.", fr: "Aucun modèle chargé. Vérifie la clé API et clique sur Actualiser.", es: "No hay modelos cargados. Revisa la clave y pulsa Actualizar.", in: l)
                        : tr("没有匹配的模型", en: "No matching models", fr: "Aucun modèle correspondant", es: "Sin modelos coincidentes", in: l)
                ).foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(filtered, id: \.self) { id in
                            let checked = selected.contains(id)
                            Button {
                                s.settings.toggleModel(id, for: provider)
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: checked ? "checkmark.square.fill" : "square")
                                        .foregroundStyle(checked ? Color.jade : .secondary)
                                    Text(id).font(.system(.body, design: .monospaced)).lineLimit(1)
                                    Spacer()
                                }
                                .padding(.horizontal, 10).padding(.vertical, 7)
                                .background(
                                    checked ? Color.jade.opacity(0.10) : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 8)
                                )
                                .contentShape(Rectangle())
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
            HStack {
                Spacer()
                Button(tr("完成", en: "Done", fr: "Terminer", es: "Listo", in: l)) {
                    dismiss()
                }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
            }
        }
        .padding(18)
        .frame(width: 460, height: 460)
        .task {
            if models.isEmpty { await load() }
        }
    }
}
struct PromptSettings: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(Prompt.policy(in: l)).font(.callout).textSelection(.enabled).padding(14).background(
                    Color.jade.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
                ForEach(Action.allCases, id: \.self) { action in
                    VStack(alignment: .leading, spacing: 9) {
                        HStack {
                            Text(action.title(in: l)).font(.headline)
                            Spacer()
                            Button(tr("恢复默认", en: "Restore Default", fr: "Réinitialiser", es: "Restablecer", in: l)) {
                                s.settings.prompts[action.rawValue] = nil
                            }.buttonStyle(.link)
                        }
                        TextField(
                            tr("系统提示词", en: "Prompt instruction", fr: "Instruction du prompt", es: "Instrucción del prompt", in: l),
                            text: Binding(
                                get: {
                                    if let stored = s.settings.prompts[action.rawValue] {
                                        if stored.isEmpty || !Action.defaultInstructions[action, default: []].contains(stored.clean) {
                                            return stored
                                        }
                                    }
                                    return action.instruction(in: l)
                                },
                                set: { value in
                                    s.settings.prompts[action.rawValue] =
                                        Action.defaultInstructions[action, default: []].contains(value.clean)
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
        Section(tr("Dock 图标", en: "Dock Icon", fr: "Icône du Dock", es: "Icono del Dock", in: l)) {
            Picker(tr("普通模式", en: "Normal Mode", fr: "Mode normal", es: "Modo normal", in: l), selection: $s.settings.normalIcon) {
                ForEach(DockIcon.allCases, id: \.self) { Text($0.title(in: l)).tag($0) }
            }
            Picker(tr("隐身模式", en: "Stealth Mode", fr: "Mode discret", es: "Modo oculto", in: l), selection: $s.settings.stealthIcon) {
                ForEach([DockIcon.launch, .activity, .finder], id: \.self) { Text($0.title(in: l)).tag($0) }
            }
        }
    }
}
struct AppearanceSettings: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        Section(tr("会议小窗", en: "Floating Panel", fr: "Fenêtre flottante", es: "Panel flotante", in: l)) {
            PanelControls(s: s)
            Stepper(
                tr(
                    "小窗最窄 \(s.settings.minimumPanelWidth) 点",
                    en: "Minimum width \(s.settings.minimumPanelWidth) pt",
                    fr: "Largeur minimale \(s.settings.minimumPanelWidth) pt",
                    es: "Ancho mínimo \(s.settings.minimumPanelWidth) pt",
                    in: l),
                value: $s.settings.minimumPanelWidth, in: 620...1000, step: 20)
        }
        IconSettings(s: s)
        Section(tr("关于", en: "About", fr: "À propos", es: "Acerca de", in: l)) {
            Text("Meeting Me   ·   Zonghang FU   ·   Made with love in paris").font(.caption)
        }
        Section(tr("截图发送范围", en: "Screenshot Capture", fr: "Capture d'écran", es: "Captura de pantalla", in: l)) {
            Picker(tr("显示器", en: "Display", fr: "Écran", es: "Pantalla", in: l), selection: $s.settings.display) {
                Text(tr("跟随会议小窗所在显示器", en: "Follow Display with Floating Panel", fr: "Suivre l'écran de la fenêtre flottante", es: "Seguir la pantalla del panel flotante", in: l)).tag(ScreenShot.follow)
                Text(tr("主显示器", en: "Main Display", fr: "Écran principal", es: "Pantalla principal", in: l)).tag(UInt32(0))
                ForEach(NSScreen.screens, id: \.self) { screen in Text(screen.localizedName).tag(screen.displayID) }
            }
            Picker(tr("发送尺寸", en: "Image Size", fr: "Taille d'envoi", es: "Tamaño de envío", in: l), selection: $s.settings.originalImage) {
                Text(tr("原始像素", en: "Original Resolution", fr: "Résolution d'origine", es: "Resolución original", in: l)).tag(true)
                Text(tr("压缩 · 长边最多 1920 像素", en: "Compressed · Max 1920 px", fr: "Compressée · 1920 px max", es: "Comprimida · Máx. 1920 px", in: l)).tag(false)
            }
        }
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
                        ? tr("跟随声道（自动时用美国英语）", en: "Follow Track (en-US when Auto)", fr: "Suivre la piste (en-US si Auto)", es: "Seguir pista (en-US si Auto)", in: lang)
                        : tr("跟随主要语言", en: "Follow Primary Language", fr: "Suivre la langue principale", es: "Seguir idioma principal", in: lang)
                ).tag("")
            }
            if !backup {
                Text(tr("自动识别", en: "Auto-Detect", fr: "Automatique", es: "Automático", in: lang)).tag("auto")
            }
            ForEach(choices, id: \.self) { id in
                Text((apple && installed.contains(id) ? "✓ " : "") + SpeechLanguages.name(id, in: lang)).tag(id)
            }
            Text(tr("其他…", en: "Other...", fr: "Autre…", es: "Otro…", in: lang)).tag("other")
        }
        if manual { TextField(tr("语言代码，例如 de-DE", en: "Language code, e.g. es-ES or de-DE", fr: "Code langue, ex. es-ES ou de-DE", es: "Código de idioma, p. ej. es-ES o de-DE", in: lang), text: $code) }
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
                            ? tr("已加载", en: "Loaded", fr: "Chargé", es: "Cargado", in: lang)
                            : tr("提前加载模型", en: "Preload Model", fr: "Précharger", es: "Precargar modelo", in: lang))
                        : tr("下载 Nemotron 3.5", en: "Download Nemotron 3.5", fr: "Télécharger Nemotron 3.5", es: "Descargar Nemotron 3.5", in: lang)
                ) {
                    model.prepare(download: true)
                }.disabled(model.loading || model.ready)
                if model.installed {
                    Button(tr("删除模型", en: "Remove", fr: "Supprimer", es: "Eliminar", in: lang)) { confirming = true }.disabled(model.loading)
                        .alert(
                            tr("将 Nemotron Core ML 模型移到废纸篓？", en: "Move Nemotron Core ML model to Trash?", fr: "Déplacer le modèle Core ML Nemotron dans la Corbeille ?", es: "¿Mover el modelo Core ML Nemotron a la Papelera?", in: lang),
                            isPresented: $confirming
                        ) {
                            Button(tr("删除", en: "Remove", fr: "Supprimer", es: "Eliminar", in: lang), role: .destructive) { Task { await model.remove() } }
                            Button(tr("取消", en: "Cancel", fr: "Annuler", es: "Cancelar", in: lang), role: .cancel) {}
                        }
                }
                Button(tr("打开模型目录", en: "Open Models Folder", fr: "Ouvrir le dossier", es: "Abrir carpeta", in: lang)) {
                    do { try Store.prepare(Nemo.root); NSWorkspace.shared.open(Nemo.root) } catch {
                        model.message = error.localizedDescription
                    }
                }
            }
        }
        if let fraction = model.progress {
            ProgressView(value: fraction) {
                Text(tr("下载进度 \(Int(fraction*100))%", en: "Downloading \(Int(fraction*100))%", fr: "Téléchargement \(Int(fraction*100)) %", es: "Descargando \(Int(fraction*100)) %", in: lang))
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
        Picker(tr("首选服务账号", en: "Primary Service Account", fr: "Compte de service principal", es: "Cuenta de servicio principal", in: l), selection: $s.settings.primaryAccount) {
            Text(tr("账号 1", en: "Account 1", fr: "Compte 1", es: "Cuenta 1", in: l)).tag(0)
            Text(tr("账号 2", en: "Account 2", fr: "Compte 2", es: "Cuenta 2", in: l)).tag(1)
        }.disabled(s.active).onAppear { refresh() }
        ForEach(0...1, id: \.self) { slot in
            HStack {
                Text(
                    slot == s.settings.primaryAccount
                        ? tr("主用", en: "Primary", fr: "Principal", es: "Principal", in: l)
                        : tr("备用", en: "Backup", fr: "Secours", es: "Respaldo", in: l)
                ).foregroundStyle(.secondary)
                Text(projects[slot] ?? tr("未导入", en: "Not imported", fr: "Non importé", es: "No importado", in: l)).lineLimit(1)
                Spacer()
                Button(tr("导入 JSON", en: "Import JSON", fr: "Importer JSON", es: "Importar JSON", in: l)) { importAccount(slot) }
                Button(tr("移除", en: "Remove", fr: "Retirer", es: "Quitar", in: l)) {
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
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try Data(contentsOf: url), json = try object(data)
            guard let id = json["project_id"] as? String, json["private_key"] is String,
                json["client_email"] is String
            else {
                throw Failure(tr("不是 Google Cloud 服务账号 JSON", en: "Not a valid Google Cloud service account JSON", fr: "Fichier JSON de compte de service Google Cloud invalide", es: "No es un JSON válido de cuenta de servicio de Google Cloud", in: l))
            }
            try Vault.put(GoogleAuth.slots[slot], String(decoding: data, as: UTF8.self))
            message = tr("已导入 ", en: "Imported ", fr: "Importé : ", es: "Importado: ", in: l) + id
            refresh(); Task { await GoogleAuth.shared.reset() }
        } catch { message = error.localizedDescription }
    }
}
struct Secrets: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        Form {
            Section(tr("回答模型 · 验证后保存到钥匙串", en: "Answer Models · Verified & Saved to Keychain", fr: "Modèles de réponse · Vérifiés et enregistrés dans le Trousseau", es: "Modelos de respuesta · Verificados y guardados en el Llavero", in: l)) {
                Text(tr("Groq 与转录共用密钥。本机 Ollama 可留空。", en: "Groq shares its key with transcription. Local Ollama can be left blank.", fr: "Groq partage sa clé avec la transcription. Ollama local peut rester vide.", es: "Groq comparte clave con la transcripción. Ollama local puede quedar vacío.", in: l)).font(.callout)
                    .foregroundStyle(.secondary)
                ForEach(Provider.allCases, id: \.self) { p in
                    SecretField(key: p.rawValue, displayName: p.title(in: l), settings: s.settings, lang: l)
                }
            }
            Section(tr("语音与翻译服务", en: "Speech & Translation Services", fr: "Services vocaux et de traduction", es: "Servicios de voz y traducción", in: l)) {
                ForEach(["Google Cloud", "Soniox", "DeepL"], id: \.self) {
                    SecretField(key: $0, displayName: $0, settings: s.settings, lang: l)
                }
            }
            Section(tr("Google Cloud 服务账号 · 优先于 Cloud API 密钥", en: "Google Cloud Service Accounts · Preferred over Cloud API Key", fr: "Comptes de service Google Cloud · Prioritaires sur la clé API", es: "Cuentas de servicio de Google Cloud · Prioritarias sobre la clave API", in: l)) { Accounts(s: s) }
        }.formStyle(.grouped)
    }
}
struct SecretField: View {
    let key: String, displayName: String, settings: Settings, lang: AppLanguage
    @State private var value = ""
    @State private var saved = false
    @State private var checking = false
    @State private var failure = ""
    var body: some View {
        let placeholder = saved
            ? tr("已保存在钥匙串", en: "Saved in Keychain", fr: "Dans le Trousseau", es: "Guardada en el Llavero", in: lang)
            : tr("未配置", en: "Not configured", fr: "Non configuré", es: "Sin configurar", in: lang)
        VStack(alignment: .leading) {
            HStack {
                Text(displayName).frame(width: 128, alignment: .leading)
                SecureField(placeholder, text: $value).textFieldStyle(.roundedBorder).onSubmit { save(value) }
                Button(
                    checking
                        ? tr("验证中…", en: "Checking...", fr: "Vérification…", es: "Verificando…", in: lang)
                        : Provider(rawValue: key) == nil
                            ? tr("保存", en: "Save", fr: "Enregistrer", es: "Guardar", in: lang)
                            : tr("验证并保存", en: "Verify & Save", fr: "Vérifier", es: "Verificar", in: lang)
                ) { save(value) }
                .disabled(value.clean.isEmpty)
                Button(tr("清除", en: "Clear", fr: "Effacer", es: "Borrar", in: lang)) { save("") }
            }.disabled(checking)
            if !failure.isEmpty { Text(failure).foregroundStyle(.red).textSelection(.enabled).font(.callout) }
        }.onAppear { saved = !Vault.read(key).isEmpty }
    }
    func save(_ text: String) {
        guard !checking else { return }
        checking = true; failure = ""
        let l = lang
        Task {
            defer { checking = false }
            do {
                if let p = Provider(rawValue: key), !text.clean.isEmpty {
                    let models = try await Models.list(p, settings, candidate: text.clean)
                    guard !models.isEmpty else {
                        throw Failure(tr("没有可访问的模型，请确认地址和权限。", en: "No accessible models found. Check the URL and permissions.", fr: "Aucun modèle accessible. Vérifie l'URL et les droits.", es: "No hay modelos accesibles. Revisa la URL y los permisos.", in: l))
                    }
                }
                try Vault.put(key, text); value = ""; saved = !text.isEmpty
            } catch {
                failure = tr("未更改原密钥 · ", en: "Key unchanged · ", fr: "Clé inchangée · ", es: "Clave sin cambios · ", in: l)
                    + error.localizedDescription.replacingOccurrences(of: text, with: "***")
            }
        }
    }
}

struct PanelControls: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        Toggle(tr("字幕模式", en: "Captions Mode", fr: "Mode sous-titres", es: "Modo subtítulos", in: l), isOn: $s.settings.subtitles)
        Toggle(
            tr("显示翻译", en: "Show Translation", fr: "Afficher la traduction", es: "Mostrar traducción", in: l),
            isOn: Binding(
                get: { s.settings.translationVisible },
                set: { if $0 != s.settings.translationVisible { s.toggleTranslation() } }))
        Picker(tr("主题", en: "Theme", fr: "Thème", es: "Tema", in: l), selection: $s.settings.light) {
            Text(tr("深色", en: "Dark", fr: "Sombre", es: "Oscuro", in: l)).tag(false)
            Text(tr("浅色", en: "Light", fr: "Clair", es: "Claro", in: l)).tag(true)
        }.pickerStyle(.segmented)
        Toggle(tr("线上会议显示麦克风转录", en: "Show mic transcript in online meetings", fr: "Afficher la transcription du micro en ligne", es: "Mostrar transcripción del mic en línea", in: l), isOn: $s.settings.showMic)
        Slider(value: $s.settings.opacity, in: 0...1) {
            Text(tr("背景不透明度 \(Int(s.settings.opacity*100))%", en: "Background Opacity \(Int(s.settings.opacity*100))%", fr: "Opacité du fond \(Int(s.settings.opacity*100)) %", es: "Opacidad de fondo \(Int(s.settings.opacity*100)) %", in: l))
        }
        Stepper(tr("会议模式字号 \(Int(s.settings.fontSize))", en: "Meeting Font Size \(Int(s.settings.fontSize))", fr: "Texte (réunion) \(Int(s.settings.fontSize))", es: "Fuente (reunión) \(Int(s.settings.fontSize))", in: l), value: $s.settings.fontSize, in: 12...24)
        Stepper(tr("字幕模式字号 \(Int(s.settings.subtitleFontSize))", en: "Captions Font Size \(Int(s.settings.subtitleFontSize))", fr: "Texte (sous-titres) \(Int(s.settings.subtitleFontSize))", es: "Fuente (subtítulos) \(Int(s.settings.subtitleFontSize))", in: l), value: $s.settings.subtitleFontSize, in: 12...36)
        Stepper(tr("转录显示 \(s.settings.lines) 行", en: "Transcript Lines \(s.settings.lines)", fr: "Lignes de transcription \(s.settings.lines)", es: "Líneas de transcripción \(s.settings.lines)", in: l), value: $s.settings.lines, in: 0...12)
        Stepper(tr("译文显示 \(s.settings.translatedLines) 行", en: "Translation Lines \(s.settings.translatedLines)", fr: "Lignes de traduction \(s.settings.translatedLines)", es: "Líneas de traducción \(s.settings.translatedLines)", in: l), value: $s.settings.translatedLines, in: 0...12)
    }
}
