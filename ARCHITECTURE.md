# Architecture -- Selection, OCR, Translation

Technical reference for how TransLens gets text, reads it from the screen and translates it.
Everything here uses Apple frameworks only, with no third-party dependencies.

## 1. App shape

TransLens is a SwiftUI `App` with no Dock icon. It has a `MenuBarExtra` (the status-bar menu)
and a few single-instance `Window` scenes: the translation window, Settings, Onboarding and About.
An `AppDelegate` registers the global shortcuts at launch, because SwiftUI menu-bar content is
built lazily and would not register them until the menu was first opened.

Hotkey presses travel through one channel, `PopupRouter` (`@Published` intent). This prevents the
race conditions that fire-and-forget notifications can cause: a window that appears later still
reads the latest intent.

## 2. Global shortcuts

```
⌃⌘T  -> translate the current selection
⌃⌘O  -> capture a screen region, OCR it, translate it
```

`GlobalHotkeyService` uses Carbon `RegisterEventHotKey`. This works system-wide and needs
no Accessibility permission just to listen for the shortcut.

## 3. Reading the selected text

The Accessibility attribute `kAXSelectedText` is unreliable in Electron and web-based apps
(browsers, VS Code, chat apps). For that reason `AccessibilityService` uses a clipboard round-trip
that works in any app:

```
1. save the current pasteboard string
2. post Cmd+C as a low-level HID event
3. wait (max ~300 ms) for the pasteboard changeCount to move
4. read the copied string
5. restore the original pasteboard contents
```

If the pasteboard never changes, nothing was selected and the user sees a "no selection" message.
This needs the **Accessibility** permission to post the key event.

## 4. Screen capture and OCR

```
ScreenCaptureService:  /usr/sbin/screencapture -i -x <temp file>   # interactive region, silent
                       -> PNG Data (or nil if the user pressed Esc)
OCRService:            VNRecognizeTextRequest(.accurate) in a detached task
                       -> lines joined with "\n"
```

The capture goes to a temporary file instead of the clipboard, so the user's clipboard is never
touched, and the file is deleted right away. Region capture needs the **Screen Recording**
permission. Because the app runs an external tool, App Sandbox is off (see README, Privacy model).

## 5. Translation

Translation uses Apple's Translation framework (macOS 15+) through SwiftUI's `.translationTask`.
Each request goes through the same pipeline:

```
1. normalizeForTranslation   # join hard-wrapped lines inside sentences, keep paragraph breaks
2. protectTechnicalSymbols   # swap ⌘ ⌃ ⌥ ⇧ ... for Private Use Area tokens
3. session.translate(...)    # on-device; macOS downloads language packs on first use
4. restoreTechnicalSymbols   # put the symbols back
```

Step 2 exists because the framework mangles key symbols (for example `⌃⌘T` came back as `^£T`).
Each request carries an id, and a result is dropped if a newer request has started since.
Translation errors map to specific, localized messages (unsupported language or pair, nothing to
translate, and so on).

## 6. Storage

| What | Where |
|---|---|
| History (`HistoryItem`) and settings (`AppSettings`) | SwiftData store in `~/Library/Application Support/com.baranfuad.translens` |
| Draft, window frames, UI language | `UserDefaults` (`com.baranfuad.translens`) |

`HistoryManager` keeps the 50 most recent items, reuses an existing entry for a duplicate
source text and language pair, and provides favorites, tags, search and statistics. If the store
cannot be opened, the app falls back to an in-memory store instead of crashing.

## 7. Localization

`LocalizationService` holds the EN, FR and TR interface strings in code (not `.lproj` bundles),
so the project stays easy to regenerate with XcodeGen. The interface language follows the system
by default and can be changed in Settings without restarting.

## 8. Concurrency

The project builds with Swift 6 strict concurrency. Services that touch UI or AppKit are
`@MainActor`. Work that leaves the main actor only carries `Sendable` values (for example, the
captured PNG `Data` is handed over instead of an `NSImage`).
