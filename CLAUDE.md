# CLAUDE.md

Guidance for Claude Code (and other AI assistants) working in this repository.

## Project
TransLens: a native macOS menu-bar translation and OCR tool.
Swift 6 (strict concurrency), SwiftUI + AppKit, macOS 15+, zero third-party dependencies.
Owner: Baran Akter (https://github.com/baranfuad).

## Layout
- `TransLens/TransLensApp.swift` - entry point, AppDelegate, menu-bar extra and window scenes
- `TransLens/*View.swift` - SwiftUI views (`MainPopupView` is the translation window)
- `TransLens/*Service.swift` - hotkeys, selection capture, screen capture, OCR, history, localization
- `TransLensTests/` - XCTest unit tests; `TransLensUITests/` - UI tests
- `project.yml` - XcodeGen spec; `TransLens.xcodeproj` is generated from it
- `ARCHITECTURE.md` - how selection, OCR and translation work

## Commands
```bash
xcodegen generate                       # after editing project.yml or adding files
./build.sh --release                    # build
xcodebuild test -project TransLens.xcodeproj -scheme TransLens -destination 'platform=macOS' -only-testing:TransLensTests
```
CI (`.github/workflows/ci.yml`) runs the same build and tests on every push and PR, on Xcode 16.
That compiler is stricter about Swift 6 concurrency than newer ones, so check CI after each push.

## Rules
- Never add third-party dependencies, network calls, analytics or cloud translation.
- Translation and OCR must stay on-device.
- Never overwrite the user's clipboard: restore it after the Cmd+C round-trip.
- Keep all interface strings in `LocalizationService` (EN, FR, TR).
- Never put personal data in tests, docs or screenshots; use demo text.
- Keep changes small, add or update tests, and keep `CHANGELOG.md` up to date.
- Open roadmap work is tracked in GitHub issues (label `roadmap`).
