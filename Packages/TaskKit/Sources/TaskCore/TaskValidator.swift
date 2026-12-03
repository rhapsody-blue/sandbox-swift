/// The title and description rules, with the messages of the other task
/// sandboxes. Every repository enforces them; the form checks them first.
public enum TaskValidator {
    public static let titleMaxLength = 200
    public static let descriptionMaxLength = 2000

    /// - Parameters:
    ///   - title: `nil` means "not given" (allowed only when `titleRequired` is false).
    ///   - description: `nil` means "no description".
    public static func issues(
        title: String?,
        description: String?,
        titleRequired: Bool = true
    ) -> [ValidationIssue] {
        var issues: [ValidationIssue] = []
        if let title {
            let trimmed = normalizedTitle(title)
            if trimmed.isEmpty {
                issues.append(.init(path: "title", message: "Title is required"))
            } else if trimmed.unicodeScalars.count > titleMaxLength {
                // Counted in code points, as PostgreSQL's char_length does.
                issues.append(.init(path: "title", message: "Title must be \(titleMaxLength) characters or fewer"))
            }
        } else if titleRequired {
            issues.append(.init(path: "title", message: "Title is required"))
        }
        if let description, description.unicodeScalars.count > descriptionMaxLength {
            issues.append(
                .init(path: "description", message: "Description must be \(descriptionMaxLength) characters or fewer"))
        }
        return issues
    }

    /// The stored form of a title: whitespace and newlines trimmed from both ends.
    public static func normalizedTitle(_ title: String) -> String {
        var scalars = Substring(title).unicodeScalars
        while let first = scalars.first, first.properties.isWhitespace { scalars.removeFirst() }
        while let last = scalars.last, last.properties.isWhitespace { scalars.removeLast() }
        return String(scalars)
    }
}
