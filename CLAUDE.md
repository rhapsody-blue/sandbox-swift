# CLAUDE.md

@AGENTS.md

## Claude Code specific notes

- After Swift changes, run `xcrun swift format format -i` on the changed files (list the paths explicitly), `swift test` in `Packages/TaskKit`, and the scheme's tests (README).
- Keep `TaskCore` free of Apple-only frameworks (see AGENTS.md); check it with the Android build when you touch it.
