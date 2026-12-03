# sandbox-swift

Task management iOS app with the same CRUD features and a similar (simple) UI
as `sandbox-swift-axum`, but without a backend: tasks are stored on the device
with SwiftData. The code is organized so that a backend API (or an Android app
built with the Swift SDK for Android) can be added later without touching the
views. See `AGENTS.md` for how the code is organized.

| Path | What |
| --- | --- |
| `TaskManager.xcodeproj` | Xcode project (committed; folders are synchronized, so new files need no project edits) |
| `TaskManager/` | App target: SwiftUI views and the composition root |
| `TaskManagerUITests/` | XCUITest flows |
| `Packages/TaskKit/` | Local Swift package: `TaskCore`, `TaskFeatures`, `TaskPersistence` |

## Requirements

- Xcode 27 or later with an iOS 26+ simulator.

## Run

```sh
open TaskManager.xcodeproj
```

Run the `TaskManager` scheme on an iOS simulator.

Launch arguments (Scheme > Run > Arguments) for manual checks:

| Argument | Effect |
| --- | --- |
| `-ui-testing` | Use an in-memory store instead of the on-device one |
| `-ui-testing-sample-data` | With `-ui-testing`, start with three sample tasks |
| `-ui-testing-files` | Export and import use a file in the app's temporary directory instead of the system file pickers (for UI tests) |

## Tests

Run all tests (TaskKit unit tests and UI tests). Pick a simulator from
`xcrun simctl list devices available`:

```sh
xcodebuild test -project TaskManager.xcodeproj -scheme TaskManager -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath build/DerivedData
```

Run only the TaskKit unit tests (fast, on macOS, no simulator):

```sh
cd Packages/TaskKit && swift test
```

If the first UI test run fails with "Simulator device failed to launch", boot
the simulator first (`xcrun simctl bootstatus 'iPhone 18 Pro' -b`) and run again.

## Android build check

`TaskCore` and `TaskFeatures` must also build with the Swift SDK for Android.
This needs the swift.org toolchain of exactly the SDK's version (installed with
[swiftly](https://www.swift.org/install/macos/)), the SDK, and the Android NDK
(see the [getting started guide](https://www.swift.org/documentation/articles/swift-sdk-for-android-getting-started.html)).
Set up once, for 6.4.3:

```sh
swiftly install 6.4.3
```

```sh
swift sdk install https://download.swift.org/swift-6.4.3-release/android-sdk/swift-6.4.3-RELEASE/swift-6.4.3-RELEASE_android.artifactbundle.tar.gz --checksum a78839edf4ec161e03b9f1e22a0ef94e565ece3f3ce5c03e3c79246c6b71f0a9
```

Then build (the NDK path is an example; a separate scratch path keeps the
macOS `.build` untouched):

```sh
cd Packages/TaskKit && . ~/.swiftly/env.sh && export ANDROID_NDK_HOME=~/Library/Android/android-ndk-r30 && for t in TaskCore TaskFeatures; do swift build --swift-sdk swift-6.4.3-RELEASE_android --triple aarch64-unknown-linux-android28 --static-swift-stdlib --scratch-path .build-android --target $t; done
```

## Formatting

Check (config: `.swift-format`):

```sh
xcrun swift format lint --strict -r TaskManager TaskManagerUITests Packages/TaskKit/Sources Packages/TaskKit/Tests Packages/TaskKit/Package.swift
```

Fix:

```sh
xcrun swift format format -i -r TaskManager TaskManagerUITests Packages/TaskKit/Sources Packages/TaskKit/Tests Packages/TaskKit/Package.swift
```

The pre-commit hook runs the check on staged Swift files. Enable it once per
clone:

```sh
git config core.hooksPath .githooks
```

## Localization

Texts are in `TaskManager/Resources/Localizable.xcstrings` (English source,
Japanese translation). To see the app in Japanese, run it with the launch
arguments `-AppleLanguages (ja) -AppleLocale ja_JP`. To list strings that lack
a Japanese translation, export the localizations and look for units without a
`<target>`:

```sh
xcodebuild -exportLocalizations -project TaskManager.xcodeproj -scheme TaskManager -localizationPath build/Localizations -exportLanguage ja -derivedDataPath build/DerivedData
```
