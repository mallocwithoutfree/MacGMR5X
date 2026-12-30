import CryptoKit
import Foundation

/// SHA-256 verified golden backups (both `.gmr5x` codeplugs and future raw radio EEPROM dumps).
/// Never overwrites an existing backup.
public struct GoldenBackup: Codable, Equatable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case codeplug
        case rawImage
    }

    public let id: String
    public let kind: Kind
    public let label: String
    public let createdAt: Date
    public let fileName: String
    public let byteCount: Int
    public let sha256: String

    public init(id: String, kind: Kind, label: String, createdAt: Date, fileName: String, byteCount: Int, sha256: String) {
        self.id = id
        self.kind = kind
        self.label = label
        self.createdAt = createdAt
        self.fileName = fileName
        self.byteCount = byteCount
        self.sha256 = sha256
    }
}

public final class GoldenBackupStore: Sendable {
    public let directory: URL

    public static var defaultDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MacGMR5X/Backups", isDirectory: true)
    }

    public init(directory: URL = GoldenBackupStore.defaultDirectory) {
        self.directory = directory
    }

    public static func sha256(of data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    @discardableResult
    public func saveCodeplug(_ codeplug: GMR5XCodeplug, label: String = "Codeplug backup") throws -> GoldenBackup {
        let data = try codeplug.encodeJSON()
        return try save(data: data, kind: .codeplug, ext: "gmr5x", label: label)
    }

    @discardableResult
    public func saveRawImage(_ data: Data, label: String = "Golden raw EEPROM") throws -> GoldenBackup {
        try save(data: data, kind: .rawImage, ext: "bin", label: label)
    }

    public func list() -> [GoldenBackup] {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else {
            return []
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return entries
            .filter { $0.pathExtension == "json" && $0.lastPathComponent.hasSuffix(".meta.json") }
            .compactMap { url in
                guard let data = try? Data(contentsOf: url) else { return nil }
                return try? decoder.decode(GoldenBackup.self, from: data)
            }
            .sorted { $0.createdAt > $1.createdAt }
    }

    public func loadVerifiedData(for backup: GoldenBackup) throws -> Data {
        let fileURL = directory.appendingPathComponent(backup.fileName)
        let data = try Data(contentsOf: fileURL)
        guard data.count == backup.byteCount else {
            throw BackupError.integrityMismatch("size mismatch (expected \(backup.byteCount), got \(data.count))")
        }
        let actual = Self.sha256(of: data)
        guard actual == backup.sha256 else {
            throw BackupError.integrityMismatch("SHA-256 mismatch (expected \(backup.sha256), got \(actual))")
        }
        return data
    }

    public func loadCodeplug(for backup: GoldenBackup) throws -> GMR5XCodeplug {
        guard backup.kind == .codeplug else {
            throw BackupError.wrongKind("Expected codeplug backup, got \(backup.kind.rawValue).")
        }
        let data = try loadVerifiedData(for: backup)
        return try GMR5XCodeplug.decodeJSON(data)
    }

    public func fileURL(for backup: GoldenBackup) -> URL {
        directory.appendingPathComponent(backup.fileName)
    }

    private func save(data: Data, kind: GoldenBackup.Kind, ext: String, label: String) throws -> GoldenBackup {
        let fm = FileManager.default
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let now = Date()
        let stamp = Self.filenameFormatter.string(from: now)
        let suffix = UUID().uuidString.prefix(6)
        let id = "\(stamp)-\(suffix)"
        let fileName = "\(id).\(ext)"
        let dataURL = directory.appendingPathComponent(fileName)
        let metaURL = directory.appendingPathComponent("\(id).meta.json")

        let backup = GoldenBackup(
            id: id,
            kind: kind,
            label: label,
            createdAt: now,
            fileName: fileName,
            byteCount: data.count,
            sha256: Self.sha256(of: data)
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let meta = try encoder.encode(backup)

        try data.write(to: dataURL, options: .atomic)
        // Read back and verify hash on disk before recording metadata.
        let written = try Data(contentsOf: dataURL)
        guard Self.sha256(of: written) == backup.sha256 else {
            try? fm.removeItem(at: dataURL)
            throw BackupError.integrityMismatch("written backup failed read-back SHA-256 verification")
        }
        try meta.write(to: metaURL, options: .atomic)
        return backup
    }

    private static let filenameFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "yyyy-MM-dd'T'HH-mm-ss'Z'"
        return f
    }()

    public enum BackupError: Error, LocalizedError, Equatable {
        case integrityMismatch(String)
        case wrongKind(String)

        public var errorDescription: String? {
            switch self {
            case let .integrityMismatch(why): "Backup integrity check failed: \(why)"
            case let .wrongKind(why): why
            }
        }
    }
}
