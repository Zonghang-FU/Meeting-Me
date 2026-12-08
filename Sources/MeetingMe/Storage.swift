import AppKit
import PDFKit
import Security

enum Store {
    static let root: URL = {
        #if DEBUG
            if AudioCheck.enabled { return AudioCheck.scratch }
            if let dir = ProcessInfo.processInfo.environment["MEETING_ME_PREVIEW"] {
                return URL(fileURLWithPath: dir).appendingPathComponent("sandbox")
            }
        #endif
        return URL.documentsDirectory.appendingPathComponent("Meeting Me", isDirectory: true)
    }()
    static func prepare(_ url: URL) throws {
        try FileManager.default.createDirectory(
            at: url, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }
    static func save<T: Encodable>(_ value: T, to url: URL) throws {
        try prepare(url.deletingLastPathComponent())
        try JSONEncoder().encode(value).write(to: url, options: .atomic)
    }
    static func load<T: Decodable>(_ type: T.Type, _ url: URL) throws -> T {
        try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }
    static var settingsDirectory: URL { root.appendingPathComponent("Settings", isDirectory: true) }
    static var meetingsDirectory: URL { root.appendingPathComponent("Meetings", isDirectory: true) }
    static var preferences: URL { settingsDirectory.appendingPathComponent("settings.json") }
    static var draft: URL { settingsDirectory.appendingPathComponent("draft.json") }
    static func settings() throws -> Settings {
        var defaults = try object(JSONEncoder().encode(Settings()))
        let saved = try object(Data(contentsOf: preferences))
        defaults.merge(saved) { _, value in value }
        if saved["normalIcon"] == nil, saved["activityIcon"] as? Bool == true {
            defaults["normalIcon"] = DockIcon.activity.rawValue
        }
        return try JSONDecoder().decode(Settings.self, from: encoded(defaults))
    }
    static func create(_ m: inout Meeting) throws {
        try prepare(meetingsDirectory)
        let name = Meeting.folderName(m.start)
        m.directory = name
        if FileManager.default.fileExists(atPath: m.folder.path) {
            m.directory = name + "-" + m.id.uuidString.prefix(8)
        }
        try FileManager.default.createDirectory(
            at: m.folder, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        try save(m)
    }
    static func save(_ meeting: Meeting) throws {
        try save(meeting, to: meeting.folder.appendingPathComponent("meeting.json"))
    }
    static func meetings() throws -> [Meeting] {
        try prepare(meetingsDirectory)
        return try FileManager.default.contentsOfDirectory(at: meetingsDirectory, includingPropertiesForKeys: nil)
            .filter {
                !FileManager.default.fileExists(atPath: $0.appendingPathComponent(".removed-from-history").path)
            }
            .compactMap { try? load(Meeting.self, $0.appendingPathComponent("meeting.json")) }.sorted {
                $0.start > $1.start
            }
    }
    static func removeMeeting(_ meeting: Meeting, trashFiles: Bool) throws {
        let folder = meeting.folder.standardizedFileURL
        let manager = FileManager.default
        guard folder.deletingLastPathComponent().path == meetingsDirectory.standardizedFileURL.path,
            try folder.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink != true,
            try load(Meeting.self, folder.appendingPathComponent("meeting.json")).id == meeting.id
        else { throw Failure(tr("会议目录与记录不匹配，已取消删除。", en: "Meeting folder does not match record; deletion cancelled.", fr: "Le dossier ne correspond pas à la réunion ; suppression annulée.", es: "La carpeta no coincide con el registro; eliminación cancelada.")) }
        if trashFiles {
            try manager.trashItem(at: folder, resultingItemURL: nil)
        } else {
            try Data().write(to: folder.appendingPathComponent(".removed-from-history"), options: .atomic)
        }
    }
    static func append<T: Encodable>(_ value: T, _ name: String, _ meeting: Meeting) throws {
        let url = meeting.folder.appendingPathComponent(name + ".jsonl")
        var data = try JSONEncoder().encode(value)
        data.append(10)
        if !FileManager.default.fileExists(atPath: url.path) { try data.write(to: url, options: .atomic); return }
        let file = try FileHandle(forWritingTo: url)
        defer { try? file.close() }
        try file.seekToEnd()
        try file.write(contentsOf: data)
    }
    static func rows<T: Decodable>(_ type: T.Type, _ name: String, _ m: Meeting) -> [T] {
        guard let data = try? Data(contentsOf: m.folder.appendingPathComponent(name + ".jsonl")) else { return [] }
        return data.split(separator: 10).compactMap { try? JSONDecoder().decode(type, from: $0) }
    }
    static func transcript(_ m: Meeting) -> [Line] {
        let final = rows(Line.self, "transcript", m)
        let ids = Set(final.map(\.id))
        let draft = (try? load([Line].self, m.folder.appendingPathComponent("pending.json"))) ?? []
        return ordered(final + draft.filter { !ids.contains($0.id) })
    }
    static func attachment(_ url: URL) throws -> Attachment {
        let value: String
        switch url.pathExtension.lowercased() {
        case "pdf": value = PDFDocument(url: url)?.string ?? ""
        case "docx", "doc", "rtf", "odt", "html":
            value = try NSAttributedString(url: url, options: [:], documentAttributes: nil).string
        default: value = try String(contentsOf: url, encoding: .utf8)
        }
        guard !value.clean.isEmpty else { throw Failure(tr("未读到文字，请检查文档是否为扫描件。", en: "No readable text found. Check if the document is a scan.", fr: "Aucun texte lisible trouvé. Vérifie si le document est scanné.", es: "No se encontró texto legible. Comprueba si el documento está escaneado.")) }
        return Attachment(name: url.lastPathComponent, text: value)
    }
}
enum Vault {
    static let service = "local.meetingme.desktop"
    static func query(_ key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
            kSecAttrAccount as String: key,
        ]
    }
    static func read(_ key: String) -> String {
        var q = query(key)
        q[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &result) == errSecSuccess, let data = result as? Data else {
            return ""
        }
        return String(decoding: data, as: UTF8.self)
    }
    static func put(_ key: String, _ value: String) throws {
        var q = query(key)
        var status: OSStatus
        if value.clean.isEmpty {
            status = SecItemDelete(q as CFDictionary)
            if status == errSecItemNotFound { return }
        } else {
            let change = [kSecValueData as String: Data(value.clean.utf8)]
            status = SecItemUpdate(q as CFDictionary, change as CFDictionary)
            if status == errSecItemNotFound {
                q.merge(change) { _, v in v }
                status = SecItemAdd(q as CFDictionary, nil)
            }
        }
        guard status == errSecSuccess else { throw Failure(tr("钥匙串写入失败（\(status)）", en: "Keychain write failed (\(status))", fr: "Échec d'écriture dans le Trousseau (\(status))", es: "Error al escribir en el Llavero (\(status))")) }
    }
    static func require(_ key: String) throws -> String {
        let value = read(key)
        let display = L10n.secretDisplayName(key, in: L10n.current)
        guard !value.isEmpty else { throw Failure(tr("请先配置 \(display) 密钥", en: "Please configure the \(display) key first", fr: "Configure d'abord la clé \(display)", es: "Configura primero la clave de \(display)")) }
        return value
    }
}
