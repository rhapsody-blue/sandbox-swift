import Foundation
import TaskCore
import Testing

@testable import TaskFeatures

@Suite struct SettingsModelTests {
    @Test func exportsAndImportsIntoAnotherStore() async throws {
        let source = TaskStore(repository: InMemoryTaskRepository(tasks: SampleTasks.make()))
        let exporter = SettingsModel(store: source, now: { Date(timeIntervalSince1970: 1_796_311_800) })
        let file = try #require(await exporter.makeExportFile())
        #expect(file.filename == SettingsModel.exportFilename(at: Date(timeIntervalSince1970: 1_796_311_800)))
        exporter.exportFinished(error: nil)
        #expect(exporter.result == .exported)

        let target = TaskStore(repository: InMemoryTaskRepository())
        let importer = SettingsModel(store: target)
        await importer.importFile(file.data)
        #expect(importer.result == .imported(TaskImportSummary(added: 3)))
        #expect(importer.result?.message == "Import finished: 3 added, 0 updated, 0 skipped, 0 invalid.")
        #expect(target.tasks.count == 3)
    }

    @Test func reportsUnreadableFiles() async {
        let model = SettingsModel(store: TaskStore(repository: InMemoryTaskRepository()))
        await model.importFile(Data("hello".utf8))
        #expect(model.result == .failed("This file is not a Task Manager export."))
        #expect(model.result?.isFailure == true)
    }

    @Test func namesExportFilesByLocalDate() throws {
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        // 2026-12-03T15:30:00Z is Dec 4 in Tokyo.
        let date = Date(timeIntervalSince1970: 1_796_311_800)
        #expect(SettingsModel.exportFilename(at: date, in: tokyo) == "TaskManager-2026-12-04.json")
    }
}
