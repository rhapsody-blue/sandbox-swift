import Foundation

/// The export file: a backup people can restore, and later the payload of the
/// first upload to a server or of a move to Android.
///
/// ```json
/// { "schemaVersion": 1, "exportedAt": "2026-12-03T12:00:00.000Z", "tasks": [ ... ] }
/// ```
///
/// Bump `currentSchemaVersion` only for changes older apps cannot read, and
/// keep decoding every older version.
public struct TaskExport: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var exportedAt: Date
    /// Tasks that are not deleted, newest first.
    public var tasks: [TaskItem]

    public init(schemaVersion: Int = TaskExport.currentSchemaVersion, exportedAt: Date, tasks: [TaskItem]) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.tasks = tasks
    }

    /// Indented JSON with sorted keys.
    public func encoded() throws(TaskError) -> Data {
        do {
            return try TaskJSON.encoder(pretty: true).encode(self)
        } catch {
            throw .persistence("Encoding the export failed: \(error)")
        }
    }

    /// Reads an export file. The schema version is checked first, so a file
    /// from a newer app is reported as such even if its tasks look different.
    public static func decode(_ data: Data) throws(TaskError) -> TaskExport {
        let decoder = TaskJSON.decoder()
        guard let header = try? decoder.decode(Header.self, from: data) else {
            throw .importFailed(.unreadable)
        }
        guard header.schemaVersion <= currentSchemaVersion else {
            throw .importFailed(.unsupportedSchemaVersion(header.schemaVersion))
        }
        guard header.schemaVersion >= 1, let export = try? decoder.decode(TaskExport.self, from: data) else {
            throw .importFailed(.unreadable)
        }
        return export
    }

    private struct Header: Decodable {
        var schemaVersion: Int
    }
}
