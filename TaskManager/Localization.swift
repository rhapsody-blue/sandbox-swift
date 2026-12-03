import Foundation
import TaskCore
import TaskFeatures

/// TaskKit's messages are English (TaskCore and TaskFeatures are shared with
/// Android and a future server, where Xcode String Catalogs are not built).
/// The app translates them here, so the String Catalog extracts every one.
///
/// When TaskKit adds or changes a message, add or change it here too; an
/// unknown message is shown in English.
nonisolated enum Localized {
    static func message(_ english: String) -> String {
        messages[english] ?? english
    }

    private static let messages: [String: String] = [
        // TaskValidator
        "Title is required": String(localized: "Title is required"),
        "Title must be 200 characters or fewer": String(localized: "Title must be 200 characters or fewer"),
        "Description must be 2000 characters or fewer": String(
            localized: "Description must be 2000 characters or fewer"),
        // TaskError.userMessage
        "Please fix the errors below.": String(localized: "Please fix the errors below."),
        "Task not found.": String(localized: "Task not found."),
        "Could not save your changes. Please try again.": String(
            localized: "Could not save your changes. Please try again."),
        "This file is not a Task Manager export.": String(localized: "This file is not a Task Manager export."),
        "This file was exported by a newer version of the app. Update the app and try again.": String(
            localized: "This file was exported by a newer version of the app. Update the app and try again."),
        // TaskFormModel
        "Create a task": String(localized: "Create a task"),
        "Edit task": String(localized: "Edit task"),
        "Write it down, then make it happen.": String(localized: "Write it down, then make it happen."),
        "Make changes to keep things up to date.": String(localized: "Make changes to keep things up to date."),
        "Create task": String(localized: "Create task"),
        "Save changes": String(localized: "Save changes"),
        // SettingsModel
        "Could not save the export file.": String(localized: "Could not save the export file."),
        "Could not read the selected file.": String(localized: "Could not read the selected file."),
    ]
}

extension TaskStatus {
    nonisolated var localizedLabel: String {
        switch self {
        case .todo: String(localized: "To do")
        case .inProgress: String(localized: "In progress")
        case .done: String(localized: "Done")
        }
    }
}

extension TaskError {
    nonisolated var localizedMessage: String { Localized.message(userMessage) }
}

extension SettingsModel.Result {
    nonisolated var localizedMessage: String {
        switch self {
        case .exported:
            String(localized: "Your tasks were exported.")
        case .imported(let summary):
            String(
                localized:
                    "Import finished: \(summary.added) added, \(summary.updated) updated, \(summary.skipped) skipped, \(summary.invalid) invalid."
            )
        case .failed(let message):
            Localized.message(message)
        }
    }
}
