# Contributing

Thanks for your interest in improving this project.

## Ground rules
- Keep it dependency-free. Apple frameworks only; do not add third-party packages without a strong,
  discussed reason.
- Keep it private. OCR and translation stay on-device; do not add network calls, analytics or
  cloud translation services.
- Match the existing style: Swift 6 strict concurrency, SwiftUI, small surgical changes.
- New user-facing strings go into `LocalizationService` in all three languages (EN, FR, TR).

## Workflow
1. Fork and branch from the default branch.
2. Make focused changes with clear commit messages.
3. Ensure the test suite passes:
   `xcodebuild test -project TransLens.xcodeproj -scheme TransLens -destination 'platform=macOS' -only-testing:TransLensTests`
4. Open a pull request describing what changed and why.

## Reporting security issues
If you find a security problem, please report it privately to the maintainer (Baran Akter,
[baranfuad@gmail.com](mailto:baranfuad@gmail.com)) or via GitHub private vulnerability reporting,
rather than opening a public issue.
