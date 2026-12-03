# Agent guidance

## Documentation maintenance

- Keep `README.md` (how to run things) and this file (how the code is organized and why) in sync with the code. Update them in the same change that makes them stale.
- All comments and strings in source code are in English.
- `tmp/` is gitignored and holds local-only notes; never commit it.

## Project overview

A task management iOS app with the same CRUD features and a similar (simple) UI as `sandbox-swift-axum` (and the other task sandboxes), without a backend: data lives on the device in SwiftData. It doubles as a template for small indie apps, so it is built to allow, later:

- a backend API (a `TaskRepository` over HTTP, then accounts),
- an Android app with the Swift SDK for Android that shares the pure-Swift core.

### Roadmap

| Phase | Scope | Status |
| --- | --- | --- |
| 0 | Xcode project, TaskKit package skeleton, Android build check | Done |
| 1 | `TaskCore`: domain types, validation, repository protocol, export format | |
| 2 | `TaskPersistence`: SwiftData schema V1, migration plan, repository, fixtures | |
| 3 | `TaskFeatures` and UI: list, detail, form, settings (export / import) | |
| 4 | UI tests and accessibility audits | |
| 5 | Japanese translations, Privacy Manifest, pre-commit hook, docs | |

Specs shared with the other sandboxes:

- Task fields `id`, `title`, `description`, `status`, `priority`, `dueDate`, `createdAt`, `updatedAt` (plus `deletedAt` here, for soft deletion). The UI edits only title, description, and status.
- `status` is `TODO` / `IN_PROGRESS` / `DONE`, labeled "To do" / "In progress" / "Done".
- The title is trimmed, then required with 1–200 characters. The description is optional, with at most 2000 characters. Status is set only when editing.
- Visible texts follow `sandbox-swift-axum` / `sandbox-rails-hotwire`, without the sign-in screen and account menu.

Data conventions (so the data can move to a server or Android later):

- IDs are UUID v7. Every record has `createdAt` / `updatedAt`; deletion sets `deletedAt`.
- Instants serialize as UTC ISO 8601 with milliseconds; date-only values (`dueDate`) as `YYYY-MM-DD` without a time zone.
- Money, where an app needs it, is an integer in minor units plus an ISO 4217 currency code.
- Enum values are stored as stable string codes, never as labels or integers.

## Toolchain and project

- Xcode 27, Swift 6 language mode with complete strict concurrency and Approachable Concurrency (`SWIFT_APPROACHABLE_CONCURRENCY`), iOS 26 deployment target. The app target uses default MainActor isolation (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`).
- `TaskManager.xcodeproj` is committed and uses synchronized folders (`PBXFileSystemSynchronizedRootGroup`, object version 77): files added under `TaskManager/` or `TaskManagerUITests/` join their target without project edits. It was generated once with XcodeGen; edit it in Xcode from now on (there is no `project.yml`).
- The Info.plist is generated from `INFOPLIST_KEY_*` build settings (`GENERATE_INFOPLIST_FILE`).
- Formatting: `.swift-format` (copied from `sandbox-swift-axum`: 4-space indentation, 120 columns).

## Code structure

- `Packages/TaskKit/` (iOS 26 / macOS 26, so `swift test` runs on the Mac). Targets are split by dependency, so the compiler enforces the boundaries:
  - `TaskCore`: Foundation only, no default actor isolation. Domain types, validation, `TaskRepository`, export format. Must also build with the Swift SDK for Android (and on a server). Never import SwiftUI, SwiftData, or other Apple-only frameworks here.
  - `TaskFeatures`: `@Observable` view models on top of `TaskCore`, default MainActor isolation.
  - `TaskPersistence`: SwiftData models and `SwiftDataTaskRepository`. The only place that imports SwiftData.
  - Approachable Concurrency upcoming features (`NonisolatedNonsendingByDefault`, `InferIsolatedConformances`) are on for every target.
- `TaskManager/`: `TaskManagerApp` (composition root: it picks the repository and injects the view models with `.environment`) and `Views/`. Views never import SwiftData.
- `TaskManagerUITests/`: XCUITest.
### Android build check (Phase 0 result)

- Verified on 2026-12-03 with the swift.org Swift 6.4.3 toolchain (swiftly), the Swift SDK for Android 6.4.3 (`swift-6.4.3-RELEASE_android`), and Android NDK r30: `TaskCore` and `TaskFeatures` (including `@Observable` from Observation) build for `aarch64-unknown-linux-android28`; `TaskPersistence` fails with "no such module 'SwiftData'", as intended.
- So view models may live in `TaskFeatures` and still be shared with Android. `TaskFeatures` stays a separate target anyway: it is MainActor-isolated by default, while `TaskCore` must stay nonisolated so a server can share it.
- The SDK version must match the swift.org host toolchain exactly; Xcode's toolchain cannot be used for it. The command is in README ("Android build check").

- Phase 0 placeholders (`TaskCore.schemaVersion`, `AppInfo`, `TaskPersistence.makeInMemoryContainer`, `ContentView`) are replaced in later phases.

## Not implemented yet

- Everything after Phase 0 in the roadmap.
- CI, in-app purchases, and remote configuration are out of scope for now.
