/// Input for creating a task. The status always starts as `TODO`.
public struct CreateTaskRequest: Encodable, Equatable, Sendable {
    public var title: String
    public var description: String?

    public init(title: String, description: String? = nil) {
        self.title = title
        self.description = description
    }

    // `description` is omitted when nil, as the task API expects.
    private enum CodingKeys: String, CodingKey { case title, description }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(description, forKey: .description)
    }
}

/// A partial update. Fields left as `.unchanged` are not touched (and omitted
/// when encoded); `description: .set(nil)` clears the description (`null`).
public struct UpdateTaskRequest: Encodable, Equatable, Sendable {
    public enum Field<Value: Equatable & Sendable>: Equatable, Sendable {
        case unchanged
        case set(Value)
    }

    public var title: Field<String>
    public var description: Field<String?>
    public var status: Field<TaskStatus>

    public init(
        title: Field<String> = .unchanged,
        description: Field<String?> = .unchanged,
        status: Field<TaskStatus> = .unchanged
    ) {
        self.title = title
        self.description = description
        self.status = status
    }

    private enum CodingKeys: String, CodingKey { case title, description, status }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if case .set(let title) = title {
            try container.encode(title, forKey: .title)
        }
        if case .set(let description) = description {
            if let description {
                try container.encode(description, forKey: .description)
            } else {
                try container.encodeNil(forKey: .description)
            }
        }
        if case .set(let status) = status {
            try container.encode(status, forKey: .status)
        }
    }
}
