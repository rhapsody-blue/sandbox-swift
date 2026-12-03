import SwiftUI
import TaskFeatures

@main
struct TaskManagerApp: App {
    @State private var appInfo = AppInfo()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appInfo)
        }
    }
}
