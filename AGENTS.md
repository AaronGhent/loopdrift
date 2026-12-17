# Agent guide

Loopdrift is a cross-platform video player for Android TV, phones, iOS, Windows, macOS, and Linux, built with Flutter.

## Where things are

- `docs/plan.md`: scope and design. This wins over the other design documents.
- `docs/requirements.md`, `docs/design.md`: reconciled requirements and design.
- `docs/tasks.md`: the only task checklist.
- `docs/acceptance.md`: recorded device and host results, and unverified claims.
- `docs/privacy.md`: data and network behavior.

## Commands

- Setup: `mise install && mise run setup`
- Format, analyze, test: `mise run format`, `mise run analyze`, `mise run test`
- Lint and telemetry, LUT, and shell checks: `mise run lint`
- All gates: `mise run check` (fast version: `mise run check:fast`)
- Task status: `mise run tasks`

## Rules

- Do not install SDKs, build, run on a device, or run the app without the user's approval.
- Do not commit or push unless the user asks.
- Keep tests green before moving to the next task.
- Never log or commit credentials, stream keys, SMB passwords, or tokens.
- Do not add telemetry, analytics, or crash-reporting packages. `tool/check-no-telemetry.sh` enforces this.
- Only the six LUTs in `assets/luts/` may be bundled. Do not add third-party LUT files.
- Do not claim a device result, frame rate, HDR state, or latency that was not recorded. Record new results in `docs/acceptance.md`.
- In `docs/tasks.md`, `- [x]` means verified with a recorded `Done:` line. Use `Blocked:` when approval or hardware is missing.

## Toolchain

`mise.toml` pins Flutter 3.50.3, Dart 3.14.3, Java (temurin-21), and ffmpeg 7. Flutter has no virtualenv; the pinned SDK is the isolation.
