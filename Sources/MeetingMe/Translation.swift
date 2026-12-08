import Foundation
import NaturalLanguage
import Translation

actor Offline {
    static let shared = Offline()
    private var sessions = [String: TranslationSession]()
    private static func makeAvailability() -> LanguageAvailability {
        if #available(macOS 26.4, *) {
            return LanguageAvailability(preferredStrategy: .lowLatency)
        }
        return LanguageAvailability()
    }
    static func languages(_ target: String) async -> [(String, Bool)] {
        let a = makeAvailability()
        var list = [(String, Bool)]()
        for lang in await a.supportedLanguages {
            let state = await a.status(from: lang, to: .init(identifier: target))
            list.append((lang.minimalIdentifier, state == .installed))
        }
        return list.sorted { $0.0 < $1.0 }
    }
    func translate(_ text: String, _ s: Settings) async throws -> String {
        let code =
            s.source == "auto" ? (NLLanguageRecognizer.dominantLanguage(for: text)?.rawValue ?? s.speech) : s.source
        if code == s.target || (code.baseLanguage == s.target.baseLanguage && code.baseLanguage != "zh") {
            return text
        }
        if code.baseLanguage == "zh" && s.target == "zh-Hans" {
            return text.applyingTransform(StringTransform("Traditional-Simplified"), reverse: false) ?? text
        }
        let key = code + ">" + s.target
        if sessions[key] == nil {
            guard #available(macOS 26.0, *) else {
                throw Failure(tr(
                    "Apple 离线翻译需要 macOS 26 及以上版本，请在「设置 → 翻译」选择 Google、DeepL 或 Ollama。",
                    en: "Apple offline translation requires macOS 26 or later. Choose Google, DeepL, or Ollama in Settings → Translate.",
                    fr: "La traduction hors ligne Apple nécessite macOS 26 ou ultérieur. Choisis Google, DeepL ou Ollama dans Réglages → Traduire.",
                    es: "La traducción sin conexión de Apple requiere macOS 26 o posterior. Elige Google, DeepL u Ollama en Ajustes → Traducir.",
                    in: s.resolvedLanguage))
            }
            let a = Self.makeAvailability()
            let languages = await a.supportedLanguages
            let to = Locale.Language(identifier: s.target)
            // An English regional pack can translate English from another region.
            let candidates =
                [Locale.Language(identifier: code)]
                + languages.filter { $0.minimalIdentifier.baseLanguage == code.baseLanguage }
            var match: Locale.Language?
            for candidate in candidates {
                if await a.status(from: candidate, to: to) == .installed { match = candidate; break }
            }
            guard let from = match else {
                throw Failure(tr(
                    "Apple 离线翻译未就绪，请在设置下载 \(code) → \(s.target) 语言包。",
                    en: "Apple offline translation not ready. Download \(code) → \(s.target) in Settings.",
                    fr: "Traduction hors ligne Apple non prête. Télécharge \(code) → \(s.target) dans les Réglages.",
                    es: "Traducción sin conexión de Apple no lista. Descarga \(code) → \(s.target) en Ajustes.",
                    in: s.resolvedLanguage))
            }
            if #available(macOS 26.4, *) {
                sessions[key] = TranslationSession(installedSource: from, target: to, preferredStrategy: .lowLatency)
            } else {
                sessions[key] = TranslationSession(installedSource: from, target: to)
            }
        }
        guard let session = sessions[key] else {
            throw Failure(tr("无法准备离线翻译", en: "Could not prepare offline translation", fr: "Impossible de préparer la traduction hors ligne", es: "No se pudo preparar la traducción sin conexión", in: s.resolvedLanguage))
        }
        return try nonempty(try await session.translate(text).targetText)
    }
}
enum Translate {
    static func remote(_ text: String, _ s: Settings) async throws -> String {
        switch s.translator {
        case .google:
            var body: JSON = ["q": text, "target": googleCode(s.target), "format": "text"]
            if s.source != "auto" { body["source"] = googleCode(s.source) }
            let json = try await GoogleAuth.shared.request(
                tr("翻译", en: "Translation", fr: "Traduction", es: "Traducción", in: s.resolvedLanguage),
                s.primaryAccount, "https://translation.googleapis.com/language/translate/v2", body, timeout: 4
            )
            let rows = (json["data"] as? JSON)?["translations"] as? [JSON]
            return try nonempty(rows?.first?["translatedText"] as? String)
                .replacingOccurrences(of: "&#39;", with: "'").replacingOccurrences(of: "&quot;", with: "\"")
                .replacingOccurrences(of: "&amp;", with: "&")
        case .deepl:
            let key = try Vault.require("DeepL")
            let host = key.hasSuffix(":fx") ? "api-free.deepl.com" : "api.deepl.com"
            var body: JSON = [
                "text": [text],
                "target_lang": s.target.hasPrefix("zh")
                    ? s.target.uppercased() : s.target.baseLanguage.uppercased(),
            ]
            if s.source != "auto" { body["source_lang"] = s.source.baseLanguage.uppercased() }
            let json = try await HTTP.json(
                "https://" + host + "/v2/translate", body, headers: ["Authorization": "DeepL-Auth-Key " + key],
                timeout: 4)
            return try nonempty((json["translations"] as? [JSON])?.first?["text"] as? String)
        case .ollama:
            let instruction = s.effectiveTranslationPrompt.replacingOccurrences(of: "{target}", with: s.target)
            let messages = [["role": "system", "content": instruction], ["role": "user", "content": text]]
            let json = try await HTTP.json(
                s.ollama + "/api/chat",
                ["model": s.translationModel, "messages": messages, "stream": false, "think": false], timeout: 15)
            return try nonempty((json["message"] as? JSON)?["content"] as? String)
        default: throw Failure(tr("未选择文本翻译服务", en: "No text translation service selected", fr: "Aucun service de traduction texte sélectionné", es: "No se seleccionó servicio de traducción de texto", in: s.resolvedLanguage))
        }
    }
    static func googleCode(_ code: String) -> String {
        if code.hasPrefix("zh") { return code.contains("Hant") ? "zh-TW" : "zh-CN" }
        return code.baseLanguage
    }
}
