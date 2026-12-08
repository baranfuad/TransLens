# TransLens for macOS

[![CI](https://github.com/baranfuad/TransLens/actions/workflows/ci.yml/badge.svg)](https://github.com/baranfuad/TransLens/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/baranfuad/TransLens)](https://github.com/baranfuad/TransLens/releases/latest)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-blue)
![Swift 6](https://img.shields.io/badge/Swift-6-orange)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE.txt)

A native, menu-bar translation and OCR tool for macOS. Select text in any app or capture a region of
the screen, and TransLens translates it on-device with Apple's Translation framework. No accounts,
no API keys, and your text never leaves your Mac.

<p align="center">
  <img src="docs/screenshots/translate.png" alt="Translation window" width="300">
  <img src="docs/screenshots/settings.png" alt="Settings" width="300">
</p>
<p align="center">
  <img src="docs/screenshots/about.png" alt="About" width="300">
</p>
<p align="center"><sub>Screenshots use demo text.</sub></p>

## Why this exists

Translating a sentence on a Mac usually means copying it, opening a browser tab, pasting it into a
cloud service and copying the result back. TransLens turns that into one shortcut. It also reads text
you cannot select (images, videos, locked PDFs, UI labels) by running OCR on a screen region. Both
OCR and translation run locally, so it works offline and nothing is sent to a third-party server.

## Features

- **Menu-bar native**: lives in the status bar, not the Dock.
- **Global shortcuts**:
  - `⌃⌘T` translates the text selected in any app.
  - `⌃⌘O` captures a screen region, reads its text (Vision OCR) and translates it.
- **On-device and offline**: Apple Translation framework (macOS 15+) and Apple Vision.
- **Local history** (SwiftData): the 50 most recent translations, duplicate-aware, with favorites,
  notes, tags and simple statistics.
- **Editing helpers**: undo the last translation, auto-saved draft, 5,000-character limit with a
  live counter, side-by-side compare, copy and share.
- **Text-aware**: preserves URLs and keyboard symbols, and supports right-to-left languages
  (Arabic, Hebrew).
- **Interface in English, French and Turkish**, following the system language by default.
- **Launch at login**, sound toggle, dark mode.
- **Zero external dependencies**: built only on Apple frameworks.

## Architecture

```
UI (SwiftUI + AppKit)
  MenuBarView . MainPopupView . SettingsView . OnboardingView . AboutView
Services
  GlobalHotkeyService   - ⌃⌘T / ⌃⌘O via Carbon RegisterEventHotKey
  AccessibilityService  - reads the current selection (clipboard round-trip, clipboard restored)
  ScreenCaptureService  - interactive region capture (/usr/sbin/screencapture)
  OCRService            - text recognition with Apple Vision
  LanguageService       - language list, display names, RTL handling
  TextProcessor         - protects URLs and shortcut symbols during translation
  HistoryManager        - history, favorites, statistics, language-pair suggestions
  DraftService          - auto-saved draft
  PermissionService     - Accessibility / Screen Recording checks
  HealthCheckService    - startup checks shown as a status dot
  LaunchService         - launch at login (SMAppService)
  LocalizationService   - EN / FR / TR interface strings
Storage
  SwiftData store in ~/Library/Application Support/com.baranfuad.translens
Models
  HistoryItem . AppSettings
```

### Privacy model

- OCR and translation run entirely on-device. There is no account, no analytics and no network sync.
- Translation language packs are downloaded by macOS itself the first time a language pair is used.
- History and settings are stored only in the local SwiftData store listed above.
- The app needs **Accessibility** (to read the selected text) and **Screen Recording** (for OCR).
  Both are requested during onboarding and can be revoked in System Settings at any time.
- App Sandbox and Hardened Runtime are off in development builds, because region capture shells out
  to `/usr/sbin/screencapture`. For this reason the app is distributed outside the App Store.

## Install

Download the latest build from [Releases](https://github.com/baranfuad/TransLens/releases) and drag
the app into your Applications folder, or build it from source (below).
See [INSTALL.md](INSTALL.md) for step-by-step instructions.

## Build from source

```bash
git clone https://github.com/baranfuad/TransLens.git
cd TransLens
./build.sh --release
```

See [BUILD.md](BUILD.md) for requirements and details.

## Requirements

- macOS 15.0 or later (required by Apple's Translation framework)
- (To build) Xcode 16+ and Swift 6

For how selection capture, OCR and translation work under the hood, see
[ARCHITECTURE.md](ARCHITECTURE.md).

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT. See [LICENSE.txt](LICENSE.txt).

## Author

**Baran Akter** · [GitHub](https://github.com/baranfuad) · [baranfuad@gmail.com](mailto:baranfuad@gmail.com)
