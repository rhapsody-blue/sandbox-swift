import SwiftUI
import TaskCore

/// Full-screen error with a Retry button for errors that retrying can fix.
struct ErrorStateView: View {
    let error: TaskError
    let retry: () async -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Something went wrong", systemImage: "exclamationmark.triangle")
        } description: {
            Text(error.localizedMessage)
        } actions: {
            if error.isRetryable {
                Button("Retry") { Task { await retry() } }
                    .buttonStyle(.bordered)
            }
        }
    }
}

extension View {
    /// The delete confirmation shared by the list and the detail screen
    /// (texts from sandbox-rails-hotwire).
    func deleteConfirmation(
        task: Binding<TaskItem?>,
        onConfirm: @escaping (TaskItem) async -> Void
    ) -> some View {
        alert(
            "Delete task?",
            isPresented: Binding(get: { task.wrappedValue != nil }, set: { if !$0 { task.wrappedValue = nil } }),
            presenting: task.wrappedValue
        ) { pending in
            Button("Delete task", role: .destructive) {
                Task { await onConfirm(pending) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { pending in
            Text("Delete “\(pending.title)”? This action cannot be undone.")
        }
    }

    /// An "OK" alert for a message that is set when something failed.
    func errorAlert(_ title: LocalizedStringKey, message: Binding<String?>) -> some View {
        alert(
            title,
            isPresented: Binding(get: { message.wrappedValue != nil }, set: { if !$0 { message.wrappedValue = nil } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(Localized.message(message.wrappedValue ?? ""))
        }
    }
}
