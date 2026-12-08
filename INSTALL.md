# Install

## Requirements
- macOS 15.0 (Sequoia) or later.

## From a release
Prebuilt downloads are published on the
[Releases page](https://github.com/baranfuad/TransLens/releases) when a version is released.
If no release is listed yet, use **From source** below.

1. Download the latest `TransLens.dmg`.
2. Open the `.dmg` and drag **TransLens** into your **Applications** folder.
3. Launch it. If the build is not notarized, macOS Gatekeeper blocks the first launch.
   To allow it: right-click the app -> **Open** -> confirm **Open**, or go to
   **System Settings -> Privacy & Security** and click **Open Anyway**. You only do this once.
4. The app appears in your menu bar (status bar), not the Dock. Click the menu-bar icon to use it.

## From source
Requires Xcode 16+ (see [BUILD.md](BUILD.md)).

```bash
git clone https://github.com/baranfuad/TransLens.git
cd TransLens
./build.sh --release
./install.sh          # copies TransLens.app into /Applications
```

## First steps
- Onboarding asks for two permissions. Grant them in **System Settings -> Privacy & Security**:
  - **Accessibility**: needed for `⌃⌘T` (translate the selected text).
  - **Screen Recording**: needed for `⌃⌘O` (capture a screen region and translate it).
- Select text in any app and press `⌃⌘T`, or press `⌃⌘O` and drag over the text you want to read.
- The first time you use a language pair, macOS may ask to download its language pack.

## Uninstall
- Quit the app, then move **TransLens** from Applications to the Trash.
- To erase history and settings too, delete
  `~/Library/Application Support/com.baranfuad.translens`.
- Optionally remove TransLens from **Accessibility** and **Screen Recording** in
  **System Settings -> Privacy & Security**.
