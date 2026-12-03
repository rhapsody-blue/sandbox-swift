import SwiftUI
import TaskFeatures

/// Placeholder root view for Phase 0; replaced by the task list in Phase 3.
struct ContentView: View {
    @Environment(AppInfo.self) private var appInfo

    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("No tasks yet", systemImage: "checklist")
            } description: {
                Text("Create a task to get started.")
            }
            .navigationTitle("Tasks")
        }
    }
}

#Preview {
    ContentView()
        .environment(AppInfo())
}
