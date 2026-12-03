// swift-tools-version: 6.2
import PackageDescription

// UI-independent code of the app, split by dependency so the boundaries are
// enforced by the compiler:
// - TaskCore: domain types, validation, and the repository protocol. Foundation
//   only, so it can also build with the Swift SDK for Android (or on a server).
// - TaskFeatures: the @Observable view models on top of TaskCore.
// - TaskPersistence: the SwiftData store behind TaskRepository (Apple only).
// It also builds for macOS so `swift test` runs without a simulator.

/// Approachable Concurrency, as in the app target. Default MainActor isolation
/// is set only where everything runs on the main actor (TaskFeatures).
let approachableConcurrency: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
    name: "TaskKit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "TaskCore", targets: ["TaskCore"]),
        .library(name: "TaskFeatures", targets: ["TaskFeatures"]),
        .library(name: "TaskPersistence", targets: ["TaskPersistence"]),
    ],
    targets: [
        .target(name: "TaskCore", swiftSettings: approachableConcurrency),
        .target(
            name: "TaskFeatures",
            dependencies: ["TaskCore"],
            swiftSettings: approachableConcurrency + [.defaultIsolation(MainActor.self)]
        ),
        .target(name: "TaskPersistence", dependencies: ["TaskCore"], swiftSettings: approachableConcurrency),
        .testTarget(name: "TaskCoreTests", dependencies: ["TaskCore"], swiftSettings: approachableConcurrency),
        .testTarget(
            name: "TaskFeaturesTests",
            dependencies: ["TaskFeatures"],
            swiftSettings: approachableConcurrency + [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(
            name: "TaskPersistenceTests",
            dependencies: ["TaskPersistence"],
            // Store files of every released schema version (migration tests).
            resources: [.copy("Fixtures")],
            swiftSettings: approachableConcurrency
        ),
    ]
)
