# Contributing to Loopdrift

Thank you for your interest. This guide covers how to set up, what to check, and what we expect in a change.

## Setup

    mise install
    mise run setup
    mise run check

`mise run setup` enables the tracked git hooks in `.githooks/`. The pre-commit hook runs the fast checks.

## Before you change code

- Read [docs/plan.md](docs/plan.md) for scope. Work outside the plan needs a discussion first.
- Check [docs/tasks.md](docs/tasks.md) for the current state of a feature.
- Keep the tests green. Run `mise run check` before you push.

## Rules that the repository enforces or relies on

- No analytics, crash-reporting, advertising, or telemetry packages. `tool/check-no-telemetry.sh` fails if one is added.
- Only the six LUTs in `assets/luts/` may be bundled. Do not add third-party LUT files. See [docs/luts.md](docs/luts.md).
- Never log or commit credentials, stream keys, passwords, or tokens.
- Do not claim a device result, frame rate, HDR state, or latency that you did not record. Record new results in [docs/acceptance.md](docs/acceptance.md) with the device and the command used.

## Pull requests

- Keep a change to one topic. Describe what changed and why.
- Name the platforms you built or ran on. Say which ones you did not test.
- Add or update tests when behavior changes. Pure Dart logic should have unit tests.
- Native code (Kotlin, Swift, C++) needs a build on that platform before the change is merged.

## Licensing of contributions

Unless you say otherwise, a contribution you submit is licensed under the Apache License, Version 2.0, as section 5 of that license describes.
