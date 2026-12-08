import SwiftUI

struct Block: Equatable {
    var language: String?
    var text: String
    static func parse(_ input: String) -> [Block] {
        var result = [Block](), rows = [String](), language: String?
        func flush() {
            if !rows.isEmpty { result.append(Block(language: language, text: rows.joined(separator: "\n"))) }
            rows.removeAll()
        }
        for line in input.components(separatedBy: "\n") {
            if line.clean.hasPrefix("```") {
                flush()
                language = language == nil ? String(line.clean.dropFirst(3)).clean : nil
            } else {
                rows.append(line)
            }
        }
        flush()
        return result
    }
}
struct CopyButton: View {
    let text: String
    var lang: AppLanguage = L10n.current
    @State private var copied = false
    var body: some View {
        Button {
            NSPasteboard.general.clearContents(); NSPasteboard.general.setString(text, forType: .string)
            copied = true
            Task {
                try? await Task.sleep(for: .seconds(1.4)); copied = false
            }
        } label: {
            Label(
                copied
                    ? tr("已复制", en: "Copied", fr: "Copié", es: "Copiado", in: lang)
                    : tr("复制", en: "Copy", fr: "Copier", es: "Copiar", in: lang),
                systemImage: copied ? "checkmark" : "doc.on.doc")
        }.buttonStyle(.plain).font(.caption)
    }
}
struct RichAnswer: View {
    let text: String
    var size: Double = 15
    var lang: AppLanguage = L10n.current
    static func codeFontSize(for size: Double) -> Double {
        max(10, (size * 0.82).rounded())
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(Block.parse(text).enumerated()), id: \.offset) { _, block in
                if let language = block.language {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(language.isEmpty ? tr("代码", en: "Code", fr: "Code", es: "Código", in: lang) : language).font(.caption.monospaced().bold()); Spacer()
                            CopyButton(text: block.text, lang: lang)
                        }
                        Divider()
                        Text(verbatim: block.text)
                            .font(.system(size: Self.codeFontSize(for: size), design: .monospaced))
                            .lineSpacing(2)
                            .frame(maxWidth: .infinity, alignment: .leading).fixedSize(
                                horizontal: false, vertical: true
                            ).textSelection(.enabled)
                    }.padding(12).background(Color.primary.opacity(0.075), in: RoundedRectangle(cornerRadius: 10))
                } else {
                    let rows = block.text.clean.components(separatedBy: "\n")
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, line in
                        let heading = line.hasPrefix("#")
                        let body = heading ? String(line.drop(while: { $0 == "#" })).clean : line
                        let display = body.hasPrefix("- ") ? "•  " + body.dropFirst(2) : body
                        Text(
                            (try? AttributedString(
                                markdown: display,
                                options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
                                ?? AttributedString(display)
                        )
                        .font(.system(size: heading ? size + 1 : size, weight: heading ? .semibold : .regular))
                        .lineSpacing(3).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                    }
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
struct AnswerView: View {
    let reply: Reply
    var folder: URL?
    var size: Double = 15
    var lang: AppLanguage = L10n.current
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(reply.question).font(.headline).textSelection(.enabled); Spacer()
                CopyButton(text: reply.answer, lang: lang)
            }
            if let file = reply.image, let folder { SavedImage(url: folder.appendingPathComponent(file), lang: lang) }
            RichAnswer(text: reply.answer, size: size, lang: lang)
            Text(reply.model).font(.caption)
        }.padding(.vertical, 8)
    }
}
struct AskBar: View {
    @ObservedObject var s: Session
    var body: some View {
        let l = s.lang
        VStack(spacing: 7) {
            if s.busy {
                HStack {
                    ProgressView().controlSize(.small); Text(s.progress).font(.caption); Spacer()
                    Button(tr("取消", en: "Cancel", fr: "Annuler", es: "Cancelar", in: l)) { s.cancelQuestion() }
                }
            }
            HStack {
                Menu {
                    ForEach(s.settings.enabledRoutes) { r in
                        Button {
                            s.settings.preferredRoute = r.id
                        } label: {
                            Label(
                                r.provider.title(in: l) + " · " + r.model,
                                systemImage: r.id == s.settings.selectedRoute ? "checkmark" : "cpu")
                        }
                    }
                } label: {
                    Text(
                        s.settings.enabledRoutes.first { $0.id == s.settings.selectedRoute }?.model
                            ?? tr("选择模型", en: "Model", fr: "Modèle", es: "Modelo", in: l)
                    )
                    .lineLimit(1)
                }
                .frame(maxWidth: 128).disabled(s.busy || s.settings.enabledRoutes.isEmpty)
                TextField(
                    tr("结合会议内容提问…", en: "Ask about the meeting...", fr: "Poser une question sur la réunion…", es: "Pregunta sobre la reunión…", in: l),
                    text: $s.question, axis: .vertical
                ).lineLimit(1...4).textFieldStyle(.plain)
                    .onSubmit { s.ask(.chat) }
                Button {
                    s.ask(.chat)
                } label: {
                    Image(systemName: "arrow.up.circle.fill").font(.title2)
                }.buttonStyle(.plain)
                    .keyboardShortcut(.return, modifiers: .command).disabled(s.busy || s.question.clean.isEmpty)
                    .accessibilityLabel(tr("发送 ⌘↩", en: "Send ⌘↩", fr: "Envoyer ⌘↩", es: "Enviar ⌘↩", in: l))
            }.padding(10).background(Color.primary.opacity(0.09), in: RoundedRectangle(cornerRadius: 11))
        }
    }
}
struct SavedImage: View {
    let url: URL
    var lang: AppLanguage = L10n.current
    @State private var image: NSImage?
    @State private var large = false
    var body: some View {
        Group {
            if let image {
                Button {
                    large.toggle()
                } label: {
                    Image(nsImage: image).resizable().scaledToFit().frame(
                        maxWidth: large ? .infinity : 210, maxHeight: large ? 700 : 125
                    ).clipShape(RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain).accessibilityLabel(tr("点击展开或收起已发送截图", en: "Click to expand or collapse screenshot", fr: "Cliquer pour agrandir ou réduire la capture", es: "Haz clic para ampliar o contraer la captura", in: lang))
            } else {
                Text(tr("正在读取截图…", en: "Loading screenshot...", fr: "Chargement de la capture…", es: "Cargando captura…", in: lang)).font(.caption)
            }
        }.task(id: url) { image = NSImage(contentsOf: url) }
    }
}
