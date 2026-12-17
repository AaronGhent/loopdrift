# Loopdrift

Loopdrift is a video player for Android TV, Android phones, iOS, Windows, macOS, and Linux. It plays local folders, USB drives, SMB shares, and HLS, DASH, RTSP, and HTTP streams from one queue. It can shuffle, repeat, and resume clips, run unattended in kiosk mode, and relay the current clip to RTMP or SRT servers.

Loopdrift has no analytics, crash reporting, advertising, or startup network calls. See [docs/privacy.md](docs/privacy.md).

Loopdrift is early software. Read the support table below before you rely on a platform.

## Support

Results come from recorded runs on the named hardware. Each claim and its evidence is in [docs/acceptance.md](docs/acceptance.md).

| Platform | Level | What was run |
| --- | --- | --- |
| Android TV (XGIMI WK08K, Android 14) | Verified on device | SDR playback, remote control, MediaStore and USB, streams, SMB, kiosk, LUTs |
| Android phone (Motorola moto g85, Android 16) | Verified on device | Share sheet, touch controls, folder picker |
| Linux | Verified on host | SDR playback, desktop HDR window open and return, streams, SMB, RTMP and SRT relay |
| Windows 11 | Partly verified | Debug and release builds, unit tests, and the desktop HDR window test |
| iOS | Simulator only | Simulator debug build; iPad simulator picker test; no physical device yet |
| macOS | Builds only | Debug build; no runtime acceptance yet |

Not verified on any device: HDR output, 4K60 playback, Twitch and YouTube RTMPS, Android SRT and RTMPS, and physical USB drives on Windows and macOS.

## Build

Loopdrift uses [mise](https://mise.jdx.dev/) to pin Flutter 3.50.3, Dart 3.14.3, Java 21, and ffmpeg 7.

    mise install
    mise run setup        # enables the tracked git hooks and fetches packages
    mise run check        # format, analyze, unit tests, and repository checks

Platform prerequisites:

- Linux: `libmpv-dev`, `libgtk-3-dev`, `libsecret-1-dev`, `clang`, `cmake`, `ninja-build`, `pkg-config`. Run `flutter build linux --debug`.
- Desktop playback needs an `mpv` executable on `PATH`. The HDR window and HDR probing start `mpv` as a separate process. Without it, clips are not classified as HDR and the HDR window does not open.
- Android: Android SDK and NDK through Flutter. Run `mise run package:android`.
- Windows: Visual Studio 2022 with the C++ workload.
- macOS and iOS: Xcode and CocoaPods.

Release builds use `android/key.properties` when it exists (see `android/app/build.gradle.kts`). Without it, they use the debug key. The alpha artifacts are debug-signed; production signing and store delivery are deferred.

## Commands

| Task | Command |
| --- | --- |
| Format | `mise run format` |
| Analyze | `mise run analyze` |
| Unit and widget tests | `mise run test` |
| Repository checks | `mise run lint` |
| All gates | `mise run check` |
| Linux integration test | `flutter test integration_test/stream_playback_test.dart -d linux` |
| Linux package | `mise run package:linux` |
| Android APKs (all ABIs) | `mise run package:android` |
| Task checklist status | `mise run tasks` |

The integration tests need local media and services, such as ffmpeg, MediaMTX, and a Samba server. They are not part of `mise run check`.

## Documents

- [docs/plan.md](docs/plan.md): scope and design.
- [docs/requirements.md](docs/requirements.md) and [docs/design.md](docs/design.md): requirements and design, reconciled with the plan.
- [docs/tasks.md](docs/tasks.md): the task checklist and recorded results.
- [docs/acceptance.md](docs/acceptance.md): recorded device results and unverified claims.
- [docs/privacy.md](docs/privacy.md): data handling and network behavior.
- [docs/luts.md](docs/luts.md): the bundled LUTs and how they were generated.

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) before you open a pull request. Report security problems as described in [SECURITY.md](SECURITY.md).

## License

Loopdrift is licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE). [NOTICE](NOTICE) lists third-party components. Several of them, including FFmpeg, libmpv, and libsmb2, are licensed under the LGPL. Check the license terms of any binary you distribute.
