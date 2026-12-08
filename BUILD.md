# Build

## Requirements
- macOS 15.0+
- Xcode 16+
- Swift 6 (strict concurrency)

No external dependencies. The project uses only Apple frameworks, so there is nothing to fetch from
a package manager.

## Generate the Xcode project
The project is defined declaratively in `project.yml` and generated with
[XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
xcodegen generate
```

This produces `TransLens.xcodeproj` from `project.yml`. A generated project is committed, so this
step is only needed after editing `project.yml`.

## Build

```bash
./build.sh            # Release build (default)
./build.sh --debug    # Debug build
./build.sh --release  # Release build (explicit)
```

Or directly with xcodebuild:

```bash
xcodebuild build -project TransLens.xcodeproj -scheme TransLens -configuration Release -destination 'platform=macOS'
```

## Test

```bash
xcodebuild test -project TransLens.xcodeproj -scheme TransLens -destination 'platform=macOS' -only-testing:TransLensTests
```

## Install a local build

```bash
./install.sh          # copies the built .app into /Applications
```

## Release builds
Development builds are ad-hoc signed with App Sandbox and Hardened Runtime off (see `project.yml`),
because screen capture uses `/usr/sbin/screencapture`. For a distributable build, sign the app with
your Developer ID and enable Hardened Runtime before notarizing.
