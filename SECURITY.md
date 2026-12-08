# Security Policy

## Reporting a Vulnerability

If you discover a security vulnerability in TransLens, please report it
privately so it can be fixed before public disclosure.

- Use the repository's private vulnerability reporting (GitHub: Security > Report a vulnerability).
- Please do not open a public issue for security problems.

Include as much detail as you can:

- A description of the vulnerability and its impact.
- Steps to reproduce, or a proof of concept.
- The app version and macOS version you tested on.

You can expect an acknowledgement of your report, and an update once the issue
has been investigated and a fix is planned.

## Scope

TransLens reads selected text and screen content and keeps all data on device.
Areas of particular interest for security reports:

- The clipboard round-trip used to read the selection (the user's clipboard must be restored).
- Screen capture and OCR: any path that keeps or exposes captured images or text.
- Any path that could send text off the device, or write it to logs.

## Supported Versions

Security fixes target the latest released version. Please make sure you are on
the most recent version before reporting.
