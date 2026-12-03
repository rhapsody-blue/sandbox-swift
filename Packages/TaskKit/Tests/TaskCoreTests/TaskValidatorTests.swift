import Testing

@testable import TaskCore

@Suite struct TaskValidatorTests {
    @Test func acceptsATrimmedTitleUpTo200Characters() {
        #expect(TaskValidator.issues(title: "  A  ", description: nil).isEmpty)
        #expect(TaskValidator.issues(title: String(repeating: "あ", count: 200), description: nil).isEmpty)
    }

    @Test func requiresANonBlankTitle() {
        let expected = [ValidationIssue(path: "title", message: "Title is required")]
        #expect(TaskValidator.issues(title: " \n\t ", description: nil) == expected)
        #expect(TaskValidator.issues(title: nil, description: nil) == expected)
        #expect(TaskValidator.issues(title: nil, description: nil, titleRequired: false).isEmpty)
    }

    @Test func limitsTitleAndDescriptionLength() {
        let issues = TaskValidator.issues(
            title: String(repeating: "a", count: 201),
            description: String(repeating: "b", count: 2001))
        #expect(
            issues == [
                .init(path: "title", message: "Title must be 200 characters or fewer"),
                .init(path: "description", message: "Description must be 2000 characters or fewer"),
            ])
        #expect(TaskValidator.issues(title: "A", description: String(repeating: "b", count: 2000)).isEmpty)
    }

    @Test func countsCodePointsLikeTheAPI() {
        // "👍🏽" is one Character but two code points: 100 of them are 200 code points.
        #expect(TaskValidator.issues(title: String(repeating: "👍🏽", count: 100), description: nil).isEmpty)
        #expect(!TaskValidator.issues(title: String(repeating: "👍🏽", count: 101), description: nil).isEmpty)
    }

    @Test func normalizesTitlesByTrimmingWhitespace() {
        #expect(TaskValidator.normalizedTitle("\n  Buy milk \t") == "Buy milk")
        #expect(TaskValidator.normalizedTitle("a  b") == "a  b")
    }
}
