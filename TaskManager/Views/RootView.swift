import SwiftUI
import TaskCore
import TaskFeatures

/// Navigation root: the task list, with task details pushed by ID. Shows an
/// error instead when the store could not be opened.
struct RootView: View {
    let dependencies: AppDependencies
    @State private var path: [UUID] = []
    @State private var isReady = false

    var body: some View {
        switch dependencies.store {
        case .success(let store):
            NavigationStack(path: $path) {
                if isReady {
                    TaskListView(path: $path)
                        .navigationDestination(for: UUID.self) { id in
                            TaskDetailView(model: TaskDetailModel(id: id, store: store))
                        }
                } else {
                    ProgressView()
                }
            }
            .environment(store)
            .task {
                await dependencies.prepare()
                isReady = true
            }
        case .failure(let error):
            ContentUnavailableView {
                Label("Could not open your tasks", systemImage: "externaldrive.badge.exclamationmark")
            } description: {
                Text(error.localizedMessage)
            }
        }
    }
}
