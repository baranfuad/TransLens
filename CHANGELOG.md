# Changelog

All notable changes to this project are documented here. This project adheres to
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0] - 2026-12-08
First public release.

### Added
- Menu-bar (status bar) translation and OCR tool for macOS.
- `⌃⌘T` global shortcut to translate the selected text in any app.
- `⌃⌘O` global shortcut to capture a screen region, read it with Vision OCR and translate it.
- On-device translation with Apple's Translation framework (macOS 15+).
- SwiftData history (50 items, duplicate-aware) with favorites, notes, tags and statistics.
- Undo, auto-saved draft, character counter (5,000 limit), compare, copy and share.
- URL and keyboard-symbol preservation; right-to-left language support.
- Interface in English, French and Turkish.
- Onboarding with Accessibility and Screen Recording permission checks.
- Launch at login, sound toggle, dark mode.
- Unit test suite.
