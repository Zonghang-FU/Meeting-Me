import Foundation

enum AppLanguage: String, CaseIterable, Codable, Identifiable {
    case system = "system"
    case zh = "zh-Hans"
    case en = "en"
    case fr = "fr"
    case es = "es"
    case ja, de, ko, it, ru, ar
    case pt = "pt-BR"

    static let supported = allCases.filter { $0 != .system }

    var id: String { rawValue }

    var resolved: AppLanguage {
        if self != .system { return self }
        return Self.resolveSystem(preferredLanguages: Locale.preferredLanguages)
    }

    static func resolveSystem(preferredLanguages: [String]) -> AppLanguage {
        guard let primary = preferredLanguages.first else { return .en }
        let code = Locale.Language(identifier: primary).languageCode?.identifier
        return supported.first { $0.rawValue.baseLanguage == code } ?? .en
    }

    var localeIdentifier: String { resolved.rawValue }

    var nativeName: String {
        switch self {
        case .system: return tr("跟随系统", en: "Follow System", key: "Follow System.short", in: resolved)
        case .zh: return "简体中文"
        case .en: return "English"
        default:
            let locale = Locale(identifier: rawValue)
            return locale.localizedString(forIdentifier: rawValue)?.capitalized(with: locale) ?? rawValue
        }
    }

    func pickerLabel(in lang: AppLanguage) -> String {
        if self == .system {
            return tr("跟随系统", en: "Follow System", in: lang)
                + " (\(Self.system.resolved.nativeName))"
        }
        return nativeName
    }
}

enum L10n {
    private static let lock = NSLock()
    private static var stored: AppLanguage = AppLanguage.system.resolved

    static var current: AppLanguage {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue.resolved } }
    }

    static func defaultTranslationPrompt(in lang: AppLanguage) -> String {
        tr(
            "将输入忠实翻译成 {target}，保留专有名词，只输出译文。",
            en: "Translate the input faithfully into {target}. Preserve proper nouns and output only the translation.",
            in: lang
        )
    }

    static let allDefaultTranslationPrompts: Set<String> = Set(
        AppLanguage.supported.map { defaultTranslationPrompt(in: $0) }
    )

    static func micTranslationSpeaker(in lang: AppLanguage) -> String {
        tr("麦克风译文", en: "Mic Translation", in: lang)
    }

    static func systemTranslationSpeaker(in lang: AppLanguage) -> String {
        tr("系统译文", en: "System Translation", in: lang)
    }

    static let allMicTranslationSpeakers: Set<String> = Set(
        AppLanguage.supported.map { micTranslationSpeaker(in: $0) }
    )

    static func isMicTranslationSpeaker(_ speaker: String) -> Bool {
        allMicTranslationSpeakers.contains(speaker)
    }

    private static let switchNotices = Set(AppLanguage.supported.flatMap { language in
        [
            tr("已切换至 Apple 离线翻译 · ", en: "Switched to Apple offline translation · ", in: language)
                .trimmingCharacters(in: CharacterSet(charactersIn: " ·")),
            tr("实时翻译切换到 Google 账号 ", en: "Live translation switched to Google account ", in: language),
            tr("切换到 Google 账号 ", en: " switched to Google account ", in: language),
            tr("上一个模型失败，切换到 ", en: "Previous model failed, switching to ", in: language),
            tr("联网搜索已切换至 ", en: "Web search switched to ", in: language),
            tr("转录切换至 ", en: "Transcription switched to ", in: language),
        ]
    })

    static func isSwitchMessage(_ message: String) -> Bool {
        switchNotices.contains { message.contains($0) }
    }

    static func languageName(_ code: String, in lang: AppLanguage) -> String {
        (Locale(identifier: lang.localeIdentifier).localizedString(forIdentifier: code) ?? code) + " · " + code
    }

    static func subtitlesWindowTitle(in lang: AppLanguage) -> String {
        tr("Meeting Me · 字幕", en: "Meeting Me · Captions", in: lang)
    }

    static func secretDisplayName(_ key: String, in lang: AppLanguage) -> String {
        if let provider = Provider(rawValue: key) { return provider.title(in: lang) }
        return key
    }
}

/// Keep interpolated values separate so a translation can reorder them without
/// interpreting meeting text or user input as part of the template.
struct EnglishMessage: ExpressibleByStringInterpolation {
    var template: String
    var values: [String] = []

    init(stringLiteral value: String) { template = value }
    init(stringInterpolation: StringInterpolation) { self = stringInterpolation.message }

    struct StringInterpolation: StringInterpolationProtocol {
        var message: EnglishMessage = ""
        init(literalCapacity: Int, interpolationCount: Int) {
            message.template.reserveCapacity(literalCapacity)
            message.values.reserveCapacity(interpolationCount)
        }
        mutating func appendLiteral(_ text: String) { message.template += text }
        mutating func appendInterpolation<T>(_ value: T) {
            message.template += "{\(message.values.count)}"
            message.values.append(String(describing: value))
        }
    }

    private static let slot = try! NSRegularExpression(pattern: #"\{([0-9]+)\}"#)

    func render(_ translation: String?) -> String {
        let text = translation ?? template
        guard !values.isEmpty else { return text }
        let source = text as NSString
        let result = NSMutableString(string: text)
        var used = Set<Int>()
        for match in Self.slot.matches(in: text, range: NSRange(location: 0, length: source.length)).reversed() {
            guard let index = Int(source.substring(with: match.range(at: 1))), values.indices.contains(index)
            else { return translation == nil ? template : render(nil) }
            used.insert(index)
            result.replaceCharacters(in: match.range, with: values[index])
        }
        if translation != nil, used.count != values.count { return render(nil) }
        return result as String
    }
}

enum LanguagePacks {
    private static let lock = NSLock()
    private static var loaded = [AppLanguage: [String: String]]()

    static func messages(_ language: AppLanguage) -> [String: String] {
        lock.withLock {
            if let pack = loaded[language] { return pack }
            let bundle = Bundle.main.bundleURL.pathExtension == "app" ? Bundle.main : Bundle.module
            let url = bundle.url(forResource: language.rawValue, withExtension: "json", subdirectory: "Languages")
            let entries = url.flatMap { try? Data(contentsOf: $0) }
                .flatMap { try? JSONDecoder().decode([String: String].self, from: $0) } ?? [:]
            loaded[language] = entries
            return entries
        }
    }
}

func tr(_ zh: @autoclosure () -> String, en: @autoclosure () -> EnglishMessage,
        key: String? = nil, in lang: AppLanguage = L10n.current) -> String {
    let language = lang.resolved
    if language == .zh { return zh() }
    let message = en()
    if language == .en { return message.render(nil) }
    let localized = LanguagePacks.messages(language)[key ?? message.template]
    return message.render(localized?.isEmpty == false ? localized : nil)
}
