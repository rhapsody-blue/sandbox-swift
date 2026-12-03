import Foundation
import Observation
import TaskCore

/// State of the settings screen: export and import. File pickers and
/// security-scoped URLs stay in the app; this model works on `Data`.
@Observable
public final class SettingsModel {
    /// The outcome of the last export or import, shown below the buttons.
    public enum Result: Equatable, Sendable {
        case exported
        case imported(TaskImportSummary)
        case failed(String)

        public var message: String {
            switch self {
            case .exported:
                "Your tasks were exported."
            case .imported(let summary):
                "Import finished: \(summary.added) added, \(summary.updated) updated, "
                    + "\(summary.skipped) skipped, \(summary.invalid) invalid."
            case .failed(let message):
                message
            }
        }

        public var isFailure: Bool {
            if case .failed = self { true } else { false }
        }
    }

    public private(set) var result: Result?
    public private(set) var isWorking = false

    private let store: TaskStore
    private let now: @Sendable () -> Date

    public init(store: TaskStore, now: @escaping @Sendable () -> Date = { .now }) {
        self.store = store
        self.now = now
    }

    /// The export file's content, or `nil` (with `result` set) when it failed.
    public func makeExportFile() async -> ExportFile? {
        guard !isWorking else { return nil }
        isWorking = true
        defer { isWorking = false }
        result = nil
        do {
            let export = try await store.exportTasks()
            return ExportFile(data: try export.encoded(), filename: Self.exportFilename(at: now()))
        } catch {
            result = .failed(error.userMessage)
            return nil
        }
    }

    /// Records the outcome of saving the export file.
    public func exportFinished(error: (any Error)?) {
        result = error == nil ? .exported : .failed("Could not save the export file.")
    }

    /// Imports an export file's content and reloads the task list.
    public func importFile(_ data: Data) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            result = .imported(try await store.importTasks(TaskExport.decode(data)))
        } catch {
            result = .failed(error.userMessage)
        }
    }

    /// Records that the chosen file could not be read.
    public func importFailed() {
        result = .failed("Could not read the selected file.")
    }

    /// `TaskManager-2026-12-03.json`, with the date in the device's time zone.
    public static func exportFilename(at date: Date, in timeZone: TimeZone = .current) -> String {
        "TaskManager-\(LocalDate(date, in: timeZone)).json"
    }

    public struct ExportFile: Equatable, Sendable {
        public var data: Data
        public var filename: String
    }
}
