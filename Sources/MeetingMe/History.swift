import AVFoundation
import SwiftUI

@MainActor final class Playback: ObservableObject {
    private var players = [AVAudioPlayer]()
    @Published var position = 0.0
    @Published var duration = 0.0
    @Published var playing = false
    func load(_ m: Meeting) {
        stop()
        players = m.mode.sources.compactMap { try? AVAudioPlayer(contentsOf: m.audio($0)) }
        duration = players.map(\.duration).max() ?? 0
    }
    func toggle() {
        if playing { players.forEach { $0.pause() }; playing = false; return }
        if position >= duration { seek(0) }
        let time = (players.first?.deviceCurrentTime ?? 0) + 0.1
        for p in players { p.prepareToPlay(); p.play(atTime: time) }
        playing = true
    }
    func seek(_ t: Double) { position = t; players.forEach { $0.currentTime = min(t, $0.duration) } }
    func tick() {
        guard playing else { return }
        if players.contains(where: { $0.isPlaying }) {
            position = players.map(\.currentTime).max() ?? 0
        } else {
            playing = false; position = duration
        }
    }
    func stop() { players.forEach { $0.stop() }; players = []; playing = false; position = 0; duration = 0 }
}
private enum HistoryTab: CaseIterable, Hashable {
    case transcript, translation, summary, qa, context
    func title(in lang: AppLanguage) -> String {
        switch self {
        case .transcript: return tr("转录", en: "Transcript", fr: "Transcription", es: "Transcripción", in: lang)
        case .translation: return tr("译文", en: "Translation", fr: "Traduction", es: "Traducción", in: lang)
        case .summary: return tr("总结", en: "Summary", fr: "Compte rendu", es: "Resumen", in: lang)
        case .qa: return tr("问答", en: "Q&A", fr: "Q&R", es: "Preguntas", in: lang)
        case .context: return tr("背景", en: "Context", fr: "Contexte", es: "Contexto", in: lang)
        }
    }
}
struct History: View {
    @ObservedObject var s: Session
    @StateObject private var player = Playback()
    @State private var tab: HistoryTab = .transcript
    @State private var deleting: Meeting?
    @State private var trashFiles = false
    @State private var folded = Set<Date>()
    var days: [Date] { Array(Set(s.archives.map { Calendar.current.startOfDay(for: $0.start) })).sorted(by: >) }
    private func requestRemoval(_ item: Meeting) {
        trashFiles = s.settings.trashMeetingFiles
        deleting = item
    }
    var body: some View {
        let l = s.lang
        content.alert(
            tr("删除会议记录？", en: "Delete meeting record?", fr: "Supprimer cette réunion ?", es: "¿Eliminar registro de reunión?", in: l),
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            presenting: deleting
        ) { item in
            Button(
                trashFiles
                    ? tr("移到废纸篓", en: "Move to Trash", fr: "Placer dans la Corbeille", es: "Mover a la Papelera", in: l)
                    : tr("从历史移除", en: "Remove from History", fr: "Retirer de l'historique", es: "Quitar del historial", in: l),
                role: .destructive
            ) {
                player.stop()
                s.removeMeeting(item, trashFiles: trashFiles)
            }
            Button(tr("取消", en: "Cancel", fr: "Annuler", es: "Cancelar", in: l), role: .cancel) {}
        } message: { item in
            Text(
                item.displayTitle + "\n"
                    + (trashFiles
                        ? tr(
                            "整个会议文件夹将移到废纸篓，包括录音、转录和截图。导入的源文件保留。",
                            en: "The entire meeting folder will be moved to Trash, including recordings, transcripts, and screenshots. Original imported files stay untouched.",
                            fr: "Tout le dossier de la réunion sera déplacé dans la Corbeille, y compris les enregistrements, transcriptions et captures. Les fichiers importés d'origine restent intacts.",
                            es: "Toda la carpeta de la reunión se moverá a la Papelera, incluidas grabaciones, transcripciones y capturas. Los archivos originales importados no se borran.",
                            in: l)
                        : tr(
                            "录音、转录和其他文件保存在原目录。",
                            en: "Recordings, transcripts, and other files remain in their folder.",
                            fr: "Les enregistrements, transcriptions et autres fichiers restent dans leur dossier.",
                            es: "Las grabaciones, transcripciones y demás archivos se conservan en su carpeta.",
                            in: l))
            )
        }
    }
    @ViewBuilder private var content: some View {
        let l = s.lang
        if s.active || s.changing {
            ContentUnavailableView(
                tr("请先结束采集", en: "Stop Capture First", fr: "Termine d'abord l'enregistrement", es: "Detén primero la captura", in: l),
                systemImage: "waveform",
                description: Text(tr("保存后可回放录音和查看会议记录。", en: "End and save the session to play recordings and browse history.", fr: "Enregistre la session pour réécouter l'audio et consulter l'historique.", es: "Guarda la sesión para reproducir grabaciones y ver el historial.", in: l)))
        } else if !s.detail {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "waveform.badge.plus").font(.title2)
                        VStack(alignment: .leading) {
                            Text(tr("导入音频", en: "Import Audio", fr: "Importer un fichier audio", es: "Importar audio", in: l)).font(.headline)
                            Text(
                                tr("按当前设置转录并保存为会议 · ", en: "Transcribe with current settings and save as a meeting · ", fr: "Transcrire avec les réglages actuels et enregistrer · ", es: "Transcribir con los ajustes actuales y guardar como reunión · ", in: l)
                                    + s.settings.asr.title(in: l) + " · " + s.settings.speech
                            ).font(.caption)
                        }
                        Spacer()
                        if s.importing {
                            ProgressView(value: s.importProgress).frame(width: 100)
                            Button(tr("取消", en: "Cancel", fr: "Annuler", es: "Cancelar", in: l)) { s.importJob?.cancel() }
                        } else {
                            Button(tr("选择文件…", en: "Choose File...", fr: "Choisir un fichier…", es: "Elegir archivo…", in: l)) { s.chooseImport() }.buttonStyle(.borderedProminent)
                        }
                    }.padding(15).background(Color.jade.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                    if s.archives.isEmpty {
                        Text(tr("还没有会议记录", en: "No meeting records yet", fr: "Aucune réunion enregistrée", es: "Todavía no hay reuniones", in: l)).foregroundStyle(.secondary)
                    }
                    ForEach(days, id: \.self) { day in
                        Button {
                            if folded.contains(day) { folded.remove(day) } else { folded.insert(day) }
                        } label: {
                            Label(
                                day.formatted(Date.FormatStyle(date: .long, time: .omitted).locale(Locale(identifier: l.localeIdentifier))),
                                systemImage: folded.contains(day) ? "chevron.right" : "chevron.down"
                            ).font(.headline)
                        }.buttonStyle(.plain).padding(.top, 7)
                        if !folded.contains(day) {
                            ForEach(s.archives.filter { Calendar.current.isDate($0.start, inSameDayAs: day) }) {
                                m in
                                HStack {
                                    Button {
                                        tab = m.summary.isEmpty ? .transcript : .summary; s.open(m)
                                    } label: {
                                        HStack(spacing: 14) {
                                            Image(systemName: "waveform").foregroundStyle(Color.jade).font(.title2)
                                                .frame(width: 42, height: 42).background(
                                                    Color.jade.opacity(0.09), in: RoundedRectangle(cornerRadius: 10)
                                                )
                                            VStack(alignment: .leading, spacing: 5) {
                                                Text(m.displayTitle).font(.headline).lineLimit(2)
                                                Text(
                                                    (m.imported == true
                                                        ? tr("导入音频", en: "Imported Audio", fr: "Audio importé", es: "Audio importado", in: l)
                                                        : m.mode.title(in: l))
                                                        + "  ·  "
                                                        + (m.end.map { clockText($0.timeIntervalSince(m.start)) }
                                                            ?? tr("未正常结束", en: "Incomplete", fr: "Interrompue", es: "Sin finalizar", in: l))
                                                ).font(.caption).foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                            if !m.summary.isEmpty {
                                                Image(systemName: "doc.text").foregroundStyle(Color.jade)
                                            }
                                            Image(systemName: "chevron.right").foregroundStyle(.secondary)
                                        }.padding(14).background(
                                            .background, in: RoundedRectangle(cornerRadius: 12)
                                        )
                                        .contentShape(Rectangle())
                                    }.buttonStyle(.plain).disabled(s.importing)
                                    Button {
                                        requestRemoval(m)
                                    } label: {
                                        Image(systemName: "trash")
                                    }
                                    .disabled(s.importing || s.busy).help(tr("删除会议记录", en: "Delete meeting record", fr: "Supprimer la réunion", es: "Eliminar reunión", in: l))
                                }
                            }
                        }
                    }
                }.padding(24)
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Button {
                        s.detail = false
                    } label: {
                        Label(tr("全部会议", en: "All Meetings", fr: "Toutes les réunions", es: "Todas", in: l), systemImage: "chevron.left")
                    }
                    Text(s.meeting?.displayTitle ?? "").font(.headline).lineLimit(2)
                    Spacer()
                    Button(tr("查看文件", en: "Open Folder", fr: "Voir les fichiers", es: "Ver archivos", in: l)) { if let m = s.meeting { NSWorkspace.shared.open(m.folder) } }
                    Button(tr("删除记录", en: "Delete", fr: "Supprimer", es: "Eliminar", in: l)) { if let m = s.meeting { requestRemoval(m) } }.disabled(s.busy)
                    Button(tr("总结会议", en: "Summarize", fr: "Résumer", es: "Resumir", in: l)) {
                        tab = .summary; s.ask(.summary)
                    }.disabled(s.busy || s.lines.isEmpty).buttonStyle(.borderedProminent)
                }
                if player.duration > 0 {
                    if let m = s.meeting { Waveform(meeting: m, player: player, lang: l) }
                    HStack {
                        Button {
                            player.toggle()
                        } label: {
                            Image(systemName: player.playing ? "pause.fill" : "play.fill")
                        }
                        Text(clockText(player.position)).monospacedDigit()
                        Slider(value: Binding(get: { player.position }, set: player.seek), in: 0...player.duration)
                        Text(clockText(player.duration)).monospacedDigit()
                    }
                }
                Picker(tr("记录", en: "Record", fr: "Détails", es: "Registro", in: l), selection: $tab) {
                    ForEach(HistoryTab.allCases, id: \.self) { Text($0.title(in: l)).tag($0) }
                }
                .pickerStyle(.segmented).labelsHidden()
                if tab == .transcript {
                    HStack {
                        Spacer()
                        Button(tr("复制转录", en: "Copy Transcript", fr: "Copier la transcription", es: "Copiar transcripción", in: l)) { s.exportTranscript(copy: true) }
                        Button(tr("导出 TXT…", en: "Export TXT...", fr: "Exporter en TXT…", es: "Exportar TXT…", in: l)) { s.exportTranscript(copy: false) }
                    }.disabled(s.lines.isEmpty)
                }
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        switch tab {
                        case .summary:
                            RichAnswer(
                                text: (s.meeting?.summary.isEmpty == false)
                                    ? (s.meeting?.summary ?? "")
                                    : tr("点击「总结会议」生成整场会议总结。", en: "Click \"Summarize\" to generate a full meeting summary.", fr: "Clique sur « Résumer » pour générer le compte rendu complet.", es: "Haz clic en «Resumir» para generar un resumen completo de la reunión.", in: l),
                                lang: l)
                        case .qa:
                            ForEach(s.replies.filter { $0.isSummary != true }) {
                                AnswerView(reply: $0, folder: s.meeting?.folder, lang: l); Divider()
                            }
                        case .context: ContextEditor(s: s, live: true)
                        default:
                            ForEach(tab == .transcript ? s.lines : s.translations) { line in
                                HStack(alignment: .firstTextBaseline) {
                                    Button(clockText(line.time)) { player.seek(line.time) }.buttonStyle(.link)
                                        .monospacedDigit()
                                    Text(line.speaker).font(.caption.bold()).foregroundStyle(.secondary)
                                    Text(line.text).textSelection(.enabled).frame(
                                        maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                AskBar(s: s)
            }.padding(24)
                .onAppear { if s.meeting == nil, let m = s.archives.first { s.open(m) } }
                .task(id: s.meeting?.id) { if let m = s.meeting { player.load(m) } }
                .onReceive(Timer.publish(every: 0.4, on: .main, in: .common).autoconnect()) { _ in player.tick() }
                .onChange(of: s.replies.count) { _, _ in
                    if s.replies.last?.isSummary != true { tab = .qa }
                }
                .onDisappear { player.stop() }
        }
    }
}
