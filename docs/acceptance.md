# Acceptance Report

Updated 2026-12-17. Results below are only from recorded runs on the named devices and hosts. Features without a recorded run are listed as unverified. Local debug-signed builds are the current release artifacts; production signing and store delivery are deferred.

## Devices and hosts used

- **WK08K Android TV projector**: Android 14 (API 34), armeabi-v7a, 1920x1080 SDR display.
- **Motorola moto g85 5G**: Android 16 (API 36), arm64-v8a, 1080x2400; connected over wireless adb on 2026-12-15 and later went offline after the recorded runs.
- **Linux host**: Flutter 3.50.3, system clang, libmpv 0.37, FFmpeg 8.0.1, Samba container (`dperson/samba` 4.12), MediaMTX 1.22.1.
- **Windows 11 host**: RTX 3070, 1920x1080 display, Flutter 3.50.3, Visual Studio Build Tools 2022 17.14.47 with VCTools. `flutter build windows --debug` passed (`loopdrift.exe`); `integration_test/desktop_hdr_window_test.dart` passed in the interactive session (mpv window opened beside the app, closed, and returned/saved the position); `volume_discovery_test.dart` passed.
- **Mac host**: macOS 15.7.3, Xcode 26.0.1, Flutter 3.50.3, CocoaPods user install (`GEM_HOME` wrapper). `flutter build macos --debug` passed (`loopdrift.app`); `volume_discovery_test.dart` passed. iOS simulator build passed (`Runner.app`); app launched on iPad Pro 11-inch (M4) iOS 18.1 simulator and opened `LongShare.mp4` through `simctl openurl` in the player screen.

## Results by area

| Area | Device or host | Result |
| --- | --- | --- |
| Home, library, D-pad focus | Projector | Verified. 519 MediaStore clips, folder browser for Movies, archive, incoming, rendas. |
| MediaStore and USB playback | Projector | Verified with the exFAT USB volume. |
| Queue, repeat, resume, Continue | Projector | Verified including native resume (single clip 00:09; `seaside.720p.mp4` `startPositionMs=5720`). |
| Native crossfade and cuts | Projector | Verified 1080p H.264 with 0 drops; 1856x1152 uses 1080p variants; 500-entry stress run passed. |
| HDR probing and badges | Projector | Verifies classification and badge only. HDR output is unverified. |
| HDR clips via Media3 SurfaceView | Projector | `HdrPlayerScreen` routed `HdrVisibleTest2.mp4` and `fixture_hdr10_v2.mp4`; `HdrPlayer` logged `hdr=true transfer=6 colorSpace=6`. `screencap` cannot capture the SurfaceView layer; HDR output unverified. |
| 4K60 HDR10 HEVC and AV1 | None | Deferred by user decision on 2026-12-15. No 4K60 HDR claim is made. No 4K HDR TV or HDR Windows display is available. |
| Desktop HDR window | Linux host, Windows 11 RTX 3070 | `desktop_hdr_window_test.dart` passed on Linux and on the Windows interactive desktop session with real mpv: probe, window open beside the app, close, position return and save. HDR output unverified because the display HDR state is unconfirmed. |
| LUTs | Projector, Linux host | Teal and Orange at 60% verified live on the projector (AGSL `RuntimeEffect`; pixel check matched the blended cube) and Linux media_kit (`[0,1,175] -> [0,0,218]`, cleared back). Import path covered by tests. |
| Streams | Projector | HTTP MP4, HLS VOD, live HLS (LIVE UI), DASH, and RTSP played through local fixtures and MediaMTX. DASH on desktop unverified. |
| SMB | Projector, Linux host | Samba share at `127.0.0.1:1445` with SMB 3.0.2 and `seal=true`. Linux integration test passed listing, head/tail reads, import, and loopback range identity. Projector with `adb reverse tcp:1445 tcp:1445` passed connection test, import, rescan (2 clips), and 1080p MKV playback (`preloadMs=768`, next clip `preloadMs=906`, audio ramp 3000 ms). Induced network-drop reconnect is unverified beyond offline unit tests. |
| Kiosk | Projector | 11.5-minute unattended run with hidden chrome/cursor, wake lock, Back exit. |
| Phone input and share | moto g85 | `ACTION_SEND` video intent resolves to `nz.aghent.loopdrift/.MainActivity`; shared clips opened and played (`LongShare.mp4`, `LoopdriftShareTest.mp4`); tap hid chrome; double tap moved forward about 10 s; portrait video letterboxed at 1080x608; forced landscape at 2400x1080 preserved 16:9 letterboxing. The phone later locked and was unlocked again; Google Photos share sheet listed `Loopdrift`, and tapping it opened `LongShare.mp4` (`frames A 50, drops A 0`, 00:02 / 00:25). |
| SAF folder import | moto g85 | Picked `Movies`, imported 1 clip; persisted source played `LoopdriftShareTest.mp4` (`preloadMs=288`, 4000 ms). iOS folder picker and bookmark verified on iPad simulator with XCUITest. Physical USB volumes on the Windows/macOS hosts are unverified; volume discovery tests pass there. |
| Broadcast relay | Linux host, moto g85 | Linux: RTMP to MediaMTX live after 4131 ms, 0 drops, 23.25 fps, 839.7 kbps; SRT live after 2162 ms, 0 drops, 14.2 fps, 465 kbps, with Teal and Orange at 60%; both probed back as H.264. Android moto g85 via FFmpegKit MediaCodec: RTMP live, 1930 kbps, 56.7 fps, 0 drops, probed back as H.264 1920x1080. WK08K arm-v7a hardware encode closed early. Twitch/YouTube RTMPS and Android SRT/RTMPS unverified; private-network relay endpoint unverified. |
| Program capture | Linux host | Opt-in x11grab spike streamed the app window to MediaMTX (live after 4256 ms, 1 drop, 22.11 fps). Captured center was dark `[23,25,25]`; media_kit video layer was not captured. Gate decision: relay mode only and program capture cut. Mobile capture unverified. |
| iOS | iPad simulator, Mac host | iOS simulator build passed. App launched on iPad Pro 11-inch iOS 18.1 simulator; `simctl openurl` with `LongShare.mp4` opened the player screen. XCUITest `RunnerUITests.testFolderPickerAndBookmark` passed: Add folder → On My iPad → Loopdrift → Open imported a 1-clip source, the source persisted across app restart through security-scoped bookmark resume, and Play all opened `LongShare.mp4` in the player (56.1 s). Privacy manifest is bundled at `Runner.app/PrivacyInfo.xcprivacy`. Mobile capture remains unverified. |
| Windows | Windows 11 host | `flutter build windows --debug` and `flutter build windows --release` passed with Visual Studio Build Tools 2022. All 185 unit/widget tests passed. `desktop_hdr_window_test.dart` passed in the interactive session. App runtime and UI acceptance beyond that integration test remain unverified. |
| Alpha builds and tests | Linux host, Windows 11 host, Mac host | Linux debug and release builds and `mise run package:linux` passed. Android release APKs for arm64-v8a, armeabi-v7a and x86_64 passed `mise run package:android` with the debug signing key. Windows debug and release builds passed, 185 tests passed on Windows and Linux. macOS debug and iOS simulator debug builds passed on the Mac host. Linux `flutter analyze --no-pub --fatal-infos --fatal-warnings` and 185 tests passed. A temporary Linux integration check for the Space pause/resume shortcut passed and was deleted. Gitleaks scanned all local and old `origin/master` commits and found no leaks. Platform secret-store runtime calls and schema v1-to-v2 migration are unverified on devices. |
| Diagnostics and log export | Linux host, projector | Runtime log buffer and redaction unit tests pass; projector `Export redacted log` wrote `/data/user/0/nz.aghent.loopdrift/files/loopdrift-diagnostics-1797328220801.txt` and showed the path. |
| CI | GitHub Actions, Linux host | GitHub Actions run 50032872164: `check`, `secrets` (gitleaks history scan), Android APKs and Windows debug build passed. The macOS job passed in run 50030826817, and macOS and iOS builds passed on the Mac host; the latest macOS job was cancelled while queued and its rerun stayed queued. `.gitea/workflows/ci.yml` has not run because no Gitea runner is installed. |

## Unverified claims

- HDR output on any device.
- Any 4K60 or HDR60 result (deferred by user decision).
- iOS physical-device behavior (the iPad simulator is verified) and macOS runtime/UI behavior beyond the debug build and volume discovery test.
- Windows runtime/UI acceptance beyond the builds, tests and desktop HDR window test.
- Platform Keychain, Credential Manager and libsecret runtime calls; their native code compiled in the platform builds.
- Schema v1-to-v2 migration on an existing device database.
- macOS runtime/UI acceptance.
- Desktop HDR output, and keyboard/mouse acceptance.
- Twitch/YouTube RTMPS broadcasts, and Android SRT/RTMPS broadcasts.
- Program capture of crossfades on mobile or in the Linux capture environment.
- Physical USB volumes on the Windows and macOS hosts.
- Induced SMB network-drop reconnect beyond unit tests and large SMB MKV playback.
- Production signing, store delivery, and the native binary legal review.
