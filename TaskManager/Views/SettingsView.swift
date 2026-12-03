import SwiftUI
import TaskFeatures
import UniformTypeIdentifiers

/// Settings, shown as a sheet: export / import and information about the app.
struct SettingsView: View {
    @State private var model: SettingsModel
    @Environment(\.dismiss) private var dismiss

    @State private var exportDocument: TaskExportDocument?
    @State private var exportFilename = ""
    @State private var isExporting = false
    @State private var isImporting = false
    /// Set in UI tests (see `AppDependencies.testingFilesArgument`).
    private let testingFileURL = AppDependencies.testingFileURL

    init(model: SettingsModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button("Export tasks", systemImage: "square.and.arrow.up", action: export)
                        .accessibilityIdentifier("settings_export")
                    Button("Import tasks", systemImage: "square.and.arrow.down", action: startImport)
                        .accessibilityIdentifier("settings_import")
                } header: {
                    Text("Your data")
                        .textCase(nil)
                } footer: {
                    VStack(alignment: .leading, spacing: 8) {
                        // One literal, so it is a localized string key (`+` would make it a plain String).
                        Text(
                            "Export saves your tasks as a file you can keep as a backup. Import adds the tasks of such a file and keeps the newer version of each task."
                        )
                        if let result = model.result {
                            Text(result.localizedMessage)
                                .foregroundStyle(result.isFailure ? .red : .primary)
                                .accessibilityIdentifier("settings_result")
                        }
                    }
                }
                .disabled(model.isWorking)

                Section {
                    LabeledContent("Version", value: AppInfo.version)
                    Link("Privacy Policy", destination: AppInfo.privacyPolicyURL)
                    Link("Support", destination: AppInfo.supportURL)
                } header: {
                    Text("About")
                        .textCase(nil)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .fileExporter(
                isPresented: $isExporting, document: exportDocument, contentType: .json,
                defaultFilename: exportFilename
            ) { result in
                if case .failure(let error) = result {
                    model.exportFinished(error: error)
                } else {
                    model.exportFinished(error: nil)
                }
            }
            .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json], onCompletion: importFile)
            .onChange(of: model.result) { _, result in
                if let result { AccessibilityNotification.Announcement(result.localizedMessage).post() }
            }
        }
    }

    private func export() {
        Task {
            guard let file = await model.makeExportFile() else { return }
            if let testingFileURL {
                do {
                    try file.data.write(to: testingFileURL)
                    model.exportFinished(error: nil)
                } catch {
                    model.exportFinished(error: error)
                }
                return
            }
            exportDocument = TaskExportDocument(data: file.data)
            // The exporter adds the extension for the content type.
            exportFilename = (file.filename as NSString).deletingPathExtension
            isExporting = true
        }
    }

    private func startImport() {
        if let testingFileURL {
            importFile(.success(testingFileURL))
        } else {
            isImporting = true
        }
    }

    private func importFile(_ result: Swift.Result<URL, any Error>) {
        guard case .success(let url) = result else {
            if case .failure(let error) = result, (error as? CocoaError)?.code != .userCancelled {
                model.importFailed()
            }
            return
        }
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else {
            model.importFailed()
            return
        }
        Task { await model.importFile(data) }
    }
}

/// The export file for `fileExporter`. Nonisolated: SwiftUI reads and writes
/// documents off the main actor.
nonisolated struct TaskExportDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// Values shown in the About section.
enum AppInfo {
    static var version: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }

    // Placeholders until the app has a website.
    static let privacyPolicyURL = URL(string: "https://example.com/privacy")!
    static let supportURL = URL(string: "https://example.com/support")!
}

#Preview(traits: .sampleTasks) {
    @Previewable @Environment(TaskStore.self) var store
    SettingsView(model: SettingsModel(store: store))
}
