import Foundation
import TaskCore
import TaskFeatures
import TaskPersistence

/// The composition root: chooses the repository at launch and builds the
/// shared store. Swap the repository here (an HTTP one, later) and nothing
/// else changes.
struct AppDependencies {
    /// UI tests: an in-memory store, empty unless `sampleDataArgument` is given too.
    static let inMemoryArgument = "-ui-testing"
    /// With `inMemoryArgument`: start with `SampleTasks`.
    static let sampleDataArgument = "-ui-testing-sample-data"
    /// UI tests: export and import use `testingFileURL` instead of the system
    /// file pickers, which run in another process that XCUITest cannot drive.
    static let testingFilesArgument = "-ui-testing-files"

    /// The file export writes and import reads under `testingFilesArgument`, nil otherwise.
    static var testingFileURL: URL? {
        guard ProcessInfo.processInfo.arguments.contains(testingFilesArgument) else { return nil }
        return URL.temporaryDirectory.appending(path: "ui-testing-export.json")
    }

    let store: Swift.Result<TaskStore, TaskError>
    private let initialTasks: [TaskItem]

    static func make(arguments: [String] = ProcessInfo.processInfo.arguments) -> AppDependencies {
        let inMemory = arguments.contains(inMemoryArgument)
        let initialTasks = inMemory && arguments.contains(sampleDataArgument) ? SampleTasks.make() : []
        do throws(TaskError) {
            let repository = try SwiftDataTaskRepository.make(location: inMemory ? .inMemory : .default)
            return AppDependencies(store: .success(TaskStore(repository: repository)), initialTasks: initialTasks)
        } catch {
            return AppDependencies(store: .failure(error), initialTasks: [])
        }
    }

    /// Runs once before the first screen: seeds the UI test data.
    func prepare() async {
        guard !initialTasks.isEmpty, case .success(let store) = store else { return }
        _ = try? await store.importTasks(TaskExport(exportedAt: .now, tasks: initialTasks))
    }
}
