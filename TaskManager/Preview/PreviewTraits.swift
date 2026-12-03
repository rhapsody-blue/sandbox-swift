import SwiftUI
import TaskCore
import TaskFeatures

/// Puts a `TaskStore` over an in-memory repository with `Source.tasks` into
/// the environment.
private struct PreviewStore<Source: PreviewTaskSource>: PreviewModifier {
    static func makeSharedContext() async throws -> TaskStore {
        let store = TaskStore(repository: InMemoryTaskRepository(tasks: Source.tasks))
        await store.loadTasks()
        return store
    }

    func body(content: Content, context: TaskStore) -> some View {
        content.environment(context)
    }
}

private protocol PreviewTaskSource {
    static var tasks: [TaskItem] { get }
}

private enum SampleSource: PreviewTaskSource {
    static var tasks: [TaskItem] { SampleTasks.make() }
}

private enum EmptySource: PreviewTaskSource {
    static var tasks: [TaskItem] { [] }
}

extension PreviewTrait where T == Preview.ViewTraits {
    /// A store with `SampleTasks`.
    static var sampleTasks: Self { .modifier(PreviewStore<SampleSource>()) }
    /// An empty store.
    static var noTasks: Self { .modifier(PreviewStore<EmptySource>()) }
}
