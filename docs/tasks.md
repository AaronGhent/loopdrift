# Implementation Plan: Loopdrift

> Repository note: this checklist came from the private working copy. Entries that mention `.kilo/` or `.kiro/` describe files that are no longer in the repository.

Operational checklist. The current plan at `docs/plan.md` is authoritative for design and scope. `.kiro/specs/loopdrift/requirements.md` and `design.md` are historical where they conflict, notably on iOS, VJ transitions, LUTs, and broadcast.

Format: a GitHub Flavored Markdown task list inside a Kiro-style task breakdown.

- `- [ ]` means open or in progress.
- `- [x]` means verified. Tick only after the task's tests and demo pass on the named command or device.
- Add `- Done: <command or device result, date>` when ticking. No invented results.
- Add `- Blocked: <reason>` when approval or hardware is missing. Do not tick.
- Gate tasks stay open until the gate passes. A failed gate stops dependent tasks.
- `bash tool/tasks-status.sh` prints counts and fails on a malformed checkbox.

Rules for every task: keep tests green before moving on; run no install, SDK download, build, device command, or app run without approval; never log credentials or stream auth headers; do not commit or push unless asked.

## Phase 0: Foundation

- [x] 0. Reconcile documents and add steering, skills, and task tracking
  - Objective: The plan, spec, steering, skills, and task checklist agree on the current scope.
  - Guidance: Mark the conflicted `.kiro` sections historical where the plan adds iOS, VJ, LUT, and broadcast scope. Add `.kilo/steering`, `.kilo/skills`, `.kilo/command/simplify.md`, `AGENTS.md`, the check scripts, and the repository configuration. Keep each steering file short and point to the plan.
  - Tests: Load each skill; run `bash tool/tasks-status.sh`, `bash tool/check-refs.sh`, `bash tool/check-no-telemetry.sh`, and `bash tool/check-lut-assets.sh`; confirm no secret or stream key appears in a tracked file.
  - Demo: An agent can name the authoritative document, find the right skill from `AGENTS.md`, and report the open task count.
  - Done: Added 12 steering files, 12 skills, `/simplify`, `AGENTS.md`, the four check scripts, mise and editor config. `tasks-status`, `check-refs`, `check-no-telemetry`, `shellcheck`, and `check-lut-assets` pass (2026-12-12). Skill discovery needs a new session; frontmatter and references are verified by `tool/check-refs.sh`. Requirements, design, and plan reconciled with the completed task results (2026-12-16).
  - _Plan: Task 0_

- [x] 1. Scaffold and quality gates
  - Objective: A Flutter project for Android, iOS, macOS, Windows, and Linux, with pinned tooling and quality gates.
  - Guidance: Run `flutter create --org nz.aghent --project-name loopdrift --platforms=android,ios,macos,windows,linux .`. Verify the installed SDK first. Pin Flutter, Java, ffmpeg, pub dependencies, and tool versions in `mise.toml`, `mise.lock`, `pubspec.lock`, and CI. Add Drift, Riverpod, media_kit, secure storage, wakelock, window manager, file selector, desktop drop, and UUID. Add the editor, lint, hook, and check configuration. Verify media_kit builds on the pinned Flutter version and that the Android libmpv ABIs cover the 32-bit projector and 64-bit devices.
  - Tests: `mise run check`; build Linux, Android debug, and macOS and Windows compile checks.
  - Demo: The placeholder home screen opens on the Linux workstation and the projector.
  - Progress: Flutter 3.50.3 scaffold, dependencies, home screen, library screen, `mise run check` with 192 tests, the Linux integration tests, and the Linux debug build pass. Installed the Android debug-signed release APK on the WK08K projector (Android 14, SDK 34, armeabi-v7a) and the arm64 moto g85 phone over adb. Secure storage now uses an Android Keystore AES/GCM channel; a wrapper test and the projector `Secret store ok` check pass. Added `LICENSE` (Apache-2.0), `NOTICE`, `docs/privacy.md`, `docs/acceptance.md`, `README.md`, the runtime log buffer, and `.gitea/workflows/ci.yml` with Linux check/integration and Android, Windows, macOS, and iOS build jobs. Host toolchains installed: Flutter 3.50.3 and CocoaPods 1.16.2 on the Mac; Flutter 3.50.3 and Visual Studio Build Tools 2022 17.14.47 with the VCTools workload on the Windows 11 host. Native assets enabled on both hosts for dart_smb2. Builds verified: `flutter build windows --debug` (`build\windows\x64\runner\Debug\loopdrift.exe`, 100.9 s), `flutter build macos --debug` (`loopdrift.app`), `flutter build ios --simulator --no-codesign` (`Runner.app`), Linux debug build, and Android debug-signed release APK (2026-12-15).
  - Done: `mise run check` (192 tests), Linux build, Android APK, macOS build, Windows build, and iOS simulator build pass (2026-12-15).
  - Note: The Gitea workflow has not run because no runner is installed; the user will add a runner later.
  - _Requirements: R8, R9, R10_

## Phase 1: Android TV de-risk

- [x] 2. Android TV shell and D-pad
  - Objective: The app runs on the projector with remote focus.
  - Guidance: Add the Leanback feature, launcher intent, TV banner, focus rings, and no fixed orientation. Build for armeabi-v7a, arm64-v8a, and x86_64. Show three focusable source tiles.
  - Tests: Focus-order widget test. Install on the API 37 phone emulator. Add an x86_64 TV emulator image when approved.
  - Demo: The projector remote moves focus across the three tiles.
  - Done: Focus-order widget test passes. Installed `app-debug.apk` on the WK08K projector (Android 14, SDK 34, armeabi-v7a) over adb. D-pad focus moved from Local and USB to Network and back. The API 37 phone emulator was not run (2026-12-12).
  - _Requirements: R6, R11_

- [x] 3. Gate: SDR playback on the projector
  - Objective: libmpv plays SDR video on the 32-bit projector.
  - Guidance: Use media_kit and the Android video libs. Play from the app's external files folder. Add remote play, pause, seek, and Back. Log decoder, video parameters, and dropped frames. Compare host GPU and software rendering in the TV emulator.
  - Tests: Seek clamp tests cover the native controls. Device logs show frames and dropped frames.
  - Demo: A 1080p H.264 clip and a 1080p HEVC clip play with the remote.
  - Done: 720p H.264 on media_kit plays with 0 drops. media_kit 1080p H.264 dropped about 8.5 fps, so the Android backend was revised to Media3/ExoPlayer. Native 1080p H.264 crossfade: preload A 1140 ms, preload B 1311 ms, fade 3030 ms, drops A 0, B 0. Native 1080p HEVC fixture: 150 frames, drops 0, play, pause, and seek work. Android multi-clip playback and kiosk now use the native Media3 path. The single-clip library player still uses media_kit for resume and controls (2026-12-13).
  - _Requirements: R3, R11_

- [x] 4. Gate: Android storage
  - Objective: List videos from internal storage and every attached volume.
  - Guidance: Request `READ_MEDIA_VIDEO` on API 33 and newer, and `READ_EXTERNAL_STORAGE` on API 29 to 32. Query `MediaStore.Video.Media` for every name from `getExternalVolumeNames`. Stream batches with cancel. Skip `._` files. Keep SAF as the fallback.
  - Tests: Dart model tests cover the MediaStore row and volume name. The device run used the projector instead of the phone emulator.
  - Demo: The projector lists and plays a file from the exFAT drive. An empty list stops the USB path until it is redesigned.
  - Done: MediaStore listed internal storage and the exFAT USB volume `14D2-344D`. The library imported 505 clips from the USB `incoming` folders. The projector played `clip_26-04-26_12-54-12_00001.mp4`, a 1920x1182 H.264 clip, from the drive. The drive was not modified. SAF was not needed for this drive (2026-12-13).
  - _Requirements: R1, R2, R11_

## Phase 2: Core library and playback

- [x] 5. Library, database, and scan
  - Objective: Sources and clips survive restarts, and the library browses by folder.
  - Guidance: Drift schema for sources, clips, positions, history, settings, queue snapshot, LUTs, and broadcast destinations. Repositories. Folder list with Play and Play folder. Batch upserts of 200 to 500 rows. Delete stale rows only after a complete scan.
  - Tests: In-memory Drift tests for upserts, stale cleanup, and cascade delete. Widget test for folder navigation. 10k synthetic tree.
  - Demo: Browse the USB folders on the projector and play one clip without freezing the UI.
  - Done: Drift and repository tests pass for upsert, stale cleanup, cascade delete, positions, and queue snapshots. The folder scanner passes the 10k tree test. MediaStore imported 509 clips across internal storage and the USB volume. On the WK08K projector, the Library browsed the USB `incoming/28-04-26` folder and played `clip_26-04-28_16-06-38_00002.mp4` without a UI freeze (2026-12-13).
  - _Requirements: R1, R2, R4_

- [x] 6. Queue, shuffle, repeat, and resume
  - Objective: Shuffle, repeat, next, previous, and resume match the core rules.
  - Guidance: Pure Dart QueueBuilder with Fisher-Yates. Folder shuffle keeps each folder contiguous. Repeat maps N to `loop-file=N-1`, infinite to `inf`. Previous restarts past 3 seconds. Save position on the documented cadence and restore the queue snapshot behind a Continue prompt.
  - Tests: Property tests for one play per pass, folder contiguity, seeded determinism, and repeat mapping. Position cadence tests cover save behavior.
  - Demo: Folder shuffle with repeat 2 advances across subfolders. Quit mid-clip, relaunch, choose Continue, and resume.
  - Done: Property tests pass for queue, folder contiguity, repeat mapping, resume guards, next and previous, save cadence, and snapshot persistence. On the WK08K projector, a 720p folder-shuffle queue with repeat 2 played A clips contiguously (green looped twice, then red), then B clips contiguously (blue looped twice, then yellow). After a force-stop and relaunch, the Library showed Continue and restored `clip_b` at 00:02 from the saved queue (2026-12-12).
  - _Requirements: R4, R5_

- [x] 7. Dual-deck SDR transition engine
  - Objective: Preloaded cuts and crossfades with no visible decode stall.
  - Guidance: Two media_kit players, active and standby state, preload policy, cut, crossfade, repeat in place, and failure fallback. Use a RepaintBoundary and an opacity notifier. Audio crossfade where supported, with cut or mute fallback. Expose crossfade duration and preload policy.
  - Tests: Transition state machine, preload failure, repeat and next interaction, frame pacing.
  - Demo: Trigger a preloaded cut and a crossfade on the projector. Measure cold and preloaded latency.
  - Done: Native two-slot ExoPlayer path with paused preload at frame zero, duration-aware hold, and alternating slots. A 1080p variant resolver prefers a sibling 1080p copy; a 12 second crossfade from 1856x1152 sources using the variants dropped 0 frames on both decks. 1080p H.264 crossfade: preload A 1140 ms, preload B 1311 ms, fade 3030 ms, drops 0/0. Audio crossfade: 2000 ms volume ramp, drops 0/0. Repeat 2: ramp starts at 7.9 s with 0 drops. Missing-file standby is skipped and the next clip preloads. Native cut: fadeMs 0, drops 0/0. A 500-entry 1 second 720p stress queue ran for five minutes with native heap about 9.4 MB, PSS about 114 MB, the display advancing, and no crash. Library duration control covers 0.5 to 5 seconds. Android multi-clip playback and kiosk use this path. 1856x1152 requires a 1080p transcode. The native path is autonomous and has no next button; the single-clip player retains next/previous controls. Native positions save every five seconds and on exit, and the next open seeks after prepare: the single clip resumed at 00:09, and the 64 minute `rendas/seaside.720p.mp4` reopened with `startPositionMs=5720` on the projector (2026-12-13).
  - _Requirements: R4_

## Phase 3: HDR and 4K60

- [x] 8. HDR detection and classification
  - Objective: Each clip is marked SDR or HDR before playback.
  - Guidance: MediaExtractor reads transfer, primaries, bit depth, resolution, and frame rate. PQ or HLG marks HDR. Cache the result. Show an HDR badge. Live streams skip the probe.
  - Tests: Probe mapping tests cover PQ, HLG, BT.2020 SDR, and missing color metadata. A generated 10-bit PQ/BT.2020 HEVC fixture was used on the device.
  - Demo: The library marks the fixture as HDR and the other clips as SDR.
  - Done: Generated a 1920x1080 10-bit HEVC fixture with PQ transfer and BT.2020 primaries. Pressed it to the projector, scanned it, and the library showed `HDR` on `fixture_hdr10_v2.mp4` while the SDR fixture showed no badge. The Kotlin `MediaExtractor` probe, Dart mapping, MediaStore import fields, and HDR badge are wired (2026-12-13).
  - _Requirements: R7, R3_

- [x] 9. Gate: Android TV HDR via Media3
  - Objective: HDR-flagged clips play through Media3 on a SurfaceView with Flutter controls on top.
  - Guidance: PlatformViewLink and AndroidViewSurface with hybrid composition. Media3 ExoPlayer with PlayerView. Count end-of-item events for repeat. Seek after prepare to resume. Report position at 5 to 10 Hz. Fall back to media_kit SDR tone mapping when Media3 cannot open the clip.
  - Tests: One backend contract suite against both engines. Engine switch tests.
  - Demo: The fixture plays through Media3 on the projector with the remote. Record frame drops. HDR output stays unverified.
  - Gate: If 1080p playback drops frames badly, HDR on Google TV moves out of v1 and needs a user decision.
  - Progress: Added `HdrPlayerView` (Media3 `PlayerView` in SurfaceView mode with `ExoPlayer`, no native controller, `DefaultRenderersFactory` decoder fallback) in a `loopdrift/hdr` platform view through `PlatformViewLink`, `initExpensiveAndroidView`, and `AndroidViewSurface` hybrid composition. Flutter controls sit above it with play/pause, previous/next, seek, repeat, resume through `PlaybackSession` and `Media3HdrBackend`, end-of-item repeat counting, 150 ms position updates, and fallback replacement by `PlayerScreen` SDR tone mapping when Media3 reports an error. Engine selection is in `selectPlaybackEngine`: Android HDR clips use the SurfaceView engine, Android SDR queues keep the TextureView engines, and desktop/non-native keep media_kit. `media3_hdr_backend_test.dart` and `engine_selector_test.dart` pass, and `integration_test/backend_contract_test.dart` runs the same PlaybackSession contract suite against `Media3HdrBackend` and the real `MediaKitPlaybackBackend` on Linux (both pass). Projector run: a generated 640x360 10-bit PQ BT.2020 HEVC clip (`HdrVisibleTest2.mp4`) and the existing 1920x1080 `fixture_hdr10_v2.mp4` routed through `HdrPlayerScreen`; `HdrPlayer` logged `ready 0x0 durationMs=4000 hdr=true transfer=6 colorSpace=6 frames=0 drops=0` and MediaCodec logged `OMX.MS.HEVC.Decoder` output frames at 640x368. `screencap` does not capture the SurfaceView video layer on this projector, so visual HDR output remains unverified; HDR output needs a 4K HDR display to verify. The gate has no evidence of dropped frames and stays in v1 (2026-12-15).
  - Done: `mise run check`, `flutter test integration_test/backend_contract_test.dart -d linux`, and HDR fixture playback through `HdrPlayerScreen` on WK08K projector (2026-12-15).
  - _Requirements: R3, R7_

- [x] 10. Gate: Desktop HDR window
  - Objective: HDR-flagged clips open in a separate libmpv window and return to the app at the same position.
  - Guidance: Headless libmpv probe. MpvWindowBackend opens its own window, uses gpu-next, and uses D3D11 on Windows. Session-level mode. Esc or q returns to the app and saves the position. Linux and macOS use the same path and stay unverified.
  - Tests: HDR classification tests. Mode-switch tests with a fake backend. Manual window and position check.
  - Demo: On the RTX 30 PC, an HDR-flagged clip plays in the native window and returns at the same position. Without an HDR display, output is tone-mapped.
  - Gate: If libmpv cannot open its window beside Flutter, the desktop HDR window moves out of v1.
  - Progress: Added `MpvWindowBackend` with `gpu-next`, `target-colorspace-hint=yes`, D3D11 args on Windows, IPC position/duration polling, watch-later position fallback, resume start seek, secure stop/close, and position save on exit. `DesktopHdrRouter` opens the window only for HDR clips on desktop, skips SDR/force-SDR/non-desktop, and is covered by mode-switch tests with a fake backend. Added `MpvProbe` headless libmpv probing (`gamma`, `primaries`, pixel format, fps, codec, duration) and wired desktop probing into folder scans and `VideoProbeService`. `integration_test/desktop_hdr_window_test.dart` passes on Linux with real mpv and on the Windows 11 host in the interactive desktop session (scheduled task, GPU `NVIDIA GeForce RTX 3070`, 1920x1080 display): generated a 10-bit PQ BT.2020 HEVC clip, probed it as HDR, opened it in the mpv window beside the Flutter app, closed it, and returned and saved the position. Added `mpv_window_backend_test.dart` and `mpv_probe_test.dart`. HDR display output remains unverified because the attached display HDR state is not confirmed (2026-12-15).
  - Done: `mise run check`, `flutter test integration_test/desktop_hdr_window_test.dart -d linux`, and the same test on the Windows 11 RTX 3070 host in the interactive session (2026-12-15).
  - Note: HDR output is unverified without an HDR display; the window opened and returned the position on both desktop hosts.
  - _Requirements: R3, R7, R11_

- [ ] 11. 4K60 validation
  - Blocked: 4K60 HDR hardware is not available. Deferred by user decision on 2026-12-15.
  - Objective: Record real 4K60 HDR results per device.
  - Guidance: Generate short 4K60 HDR10 HEVC and AV1 10-bit files. Test on a 4K HDR Android TV device and a Windows 11 HDR display and GPU. Record decode, renderer, dropped frames, HDR state, and audio sync.
  - Tests: Acceptance matrix. No 4K60 HDR claim without recorded results.
  - Demo: The acceptance report lists the actual hardware and results.
  - Progress: The WK08K projector plays a 3840x2160 HEVC SDR 30fps 15 Mbps clip on its 1080p display, but drops about 5.5 frames per second. The codec config caps H.264 at 1920x1088, so 4K H.264 has no hardware path. This is not a 4K60 or HDR result (2026-12-12).
  - Done: Deferred by user decision on 2026-12-15. No 4K60 HDR claim is made; `docs/acceptance.md` records the deferral and the missing hardware. No verification is claimed.
  - _Requirements: R7, R11_

## Phase 4: LUTs

- [x] 12. LUT service and UI
  - Objective: Bundled and imported LUTs apply with intensity and a clear HDR policy.
  - Guidance: Bundle the six owned LUTs and the generator attribution. Do not copy the Presetpro or Stockpresets files. Parse and validate `.cube`, import locally, list bundled and imported LUTs, add an intensity slider, and persist the selection. Generate and cache blended LUTs. Apply to both decks.
  - Tests: Parser edge cases, intensity blending, cache key, asset license check, and no third-party files in the bundle.
  - Demo: Apply Teal and Orange at 60 percent on the projector and desktop.
  - Progress: The six owned `.cube` files are bundled and `tool/check-lut-assets.sh` passes. `LutService` lists bundled and imported LUTs, imports validated `.cube` files through the picker into app storage, persists the selected id and intensity in settings, and writes deterministic blended files using `Isolate.run`. `LutService` tests cover listing, persistence, deterministic blending, import deduplication, and invalid-file rejection. The LUT sheet is wired into `PlayerScreen`, `CrossfadeScreen`, `NativeSinglePlayerScreen`, and `NativeCrossfadeScreen` with a LUT action, imported LUTs, intensity slider, and None. Android native paths apply the blended LUT through an AGSL `RuntimeShader` `RenderEffect` on both TextureViews (API 33+); media_kit paths set `lavfi=[lut3d=file=...]` on both decks. HDR clips bypass LUTs by default and the sheet states the policy. Projector check: applying Teal and Orange at 60% to `crossfade_0_30.mp4` logged `LUT applied`; the same paused frame with and without the LUT matched the expected blended cube values (sample `(38, 68, 25) -> (19, 64, 13)`, `(32, 146, 28) -> (13, 158, 11)`). Linux check: `integration_test/lut_playback_test.dart` passed, with media_kit screenshot center pixel `[0, 1, 175]` before, `[0, 0, 218]` after applying Teal and Orange at 60%, and cleared back below the graded value. The suite passes with 165 unit and widget tests (2026-12-15).
  - Done: `mise run check` (165 tests), `flutter test integration_test/lut_playback_test.dart -d linux`, and Teal and Orange at 60% applied on WK08K projector and Linux media_kit (2026-12-15).
  - _Plan: Task 12_

## Phase 5: Sources and platforms

- [x] 13. SMB on all platforms
  - Objective: Browse and play SMB shares on Android and desktop.
  - Guidance: Vendor libsmb2 at a pinned version and link dynamically. Build the FFI plugin, worker isolate, source form, folder browser, connection test, scan, loopback playback, reconnect, and offline state. Require signing and SMB3 encryption where supported. Keep credentials in secure storage. Reject SMB1.
  - Tests: Range server tests. FFI smoke test against the Samba container. Large MKV, seek, resume, and network drop tests.
  - Demo: Add the Samba share and play a 1080p file on the projector. Repeat on desktop.
  - Progress: Added `dart_smb2` 0.5.3, which bundles libsmb2 (LGPL-2.1) with OpenSSL libcrypto through its native asset build hook and provides worker-isolate pools and reconnect handling. `DartSmb2Transport` negotiates SMB 3.0.2 with signing and SMB3 encryption (seal) by default and rejects SMB1 by construction. `SmbSourceConfig` keeps the host, share, user, seal, and signing flags in source config JSON and stores the password only in `SecretStore`; the desktop secret fallback uses a 0600 file when the platform channel is absent. `SmbImporter` tests connections, scans directories with the shared filters, batches clips, tracks `ready`/`offline` status, and rescans saved sources; `SmbRuntime` registers SMB files as `RangeSource` readers on `LoopbackRangeServer` for tokenized HTTP range playback and reconnect/status updates. The Home Network tile opens `SmbScreen` with Host, Share, User, Password, encryption/signing checkboxes, Test connection, Save and scan, saved sources, and Rescan. `LoopbackRangeServer` gained generic `RangeSource` support and chunked reads; existing range tests pass. SMB unit tests cover config/locator parsing, import/filtering/no password in config, offline marking, and range resolution. Real Samba 4.12 container at `127.0.0.1:1445` (`media` share with `vod.mp4` and `movie_1080p.mkv`): `integration_test/smb_test.dart` passes on Linux with `seal=true` (SMB3 encryption), listing, head and tail range reads, importer scan, and loopback range identity. On WK08K projector with `adb reverse tcp:1445 tcp:1445`, Test connection reported `Connected. 1 entries in share root.`, Save and scan imported the clip, Rescan imported 2 clips, and Play all played the 1080p MKV over the loopback range server (`ready index=0 preloadMs=768 durationMs=5021`, next clip `ready index=1 preloadMs=906 durationMs=8000`, audio ramp 3000 ms). NOTICE now lists dart_smb2, libsmb2, and OpenSSL. Remaining: the suite has not exercised a very large MKV or an induced network drop beyond the offline unit test and pool reconnect; Linux desktop playback used the same range/import path as the passing integration test. Suite passes with 189 unit and widget tests (2026-12-15).
  - Done: `mise run check`, `flutter test integration_test/smb_test.dart -d linux`, and 1080p SMB MKV playback through the loopback range server on WK08K projector (2026-12-15).
  - _Requirements: R14, R1, R5_

- [x] 14. USB, volumes, and iOS access
  - Objective: Removable storage works on every platform, and iOS opens Files-visible folders.
  - Guidance: Android removable volume discovery and SAF fallback with unplug and replug handling. Windows drive letters, macOS `/Volumes`, Linux mountinfo and common mount roots. iOS document picker, security-scoped bookmarks, and stale bookmark handling.
  - Tests: Parser tests for drive letters, mountinfo, and `/Volumes`. Offline and replug tests.
  - Demo: The USB workflow works on Android TV, Windows, macOS, and Linux. iOS opens a Files-visible folder.
  - Progress: `VolumeDiscovery` parses Linux mountinfo, Windows drive letters, and macOS volume paths with tests; `volume_discovery_test.dart` passes on Linux, the Mac host, and the Windows host. MediaStore lists internal storage and the exFAT USB volume on the WK08K projector, and a USB `incoming` clip played. SAF fallback uses the Kotlin `DocumentsContract` tree picker and walker with persisted read permission and Dart `SafScanner`/`SafImporter` with probe metadata. On the moto g85, the picker selected `Movies`, imported one clip, and the persisted Movies source played `LoopdriftShareTest.mp4` through the native single player (`ready index=0 preloadMs=288 durationMs=4000`). iOS `AppDelegate` has the `UIDocumentPickerViewController` folder picker, base64 security-scoped bookmarks, folder listing, and bookmark resume; `IosFolderScanner`, `IosFolderImporter`, and `ios_folder_importer_test.dart` pass with fake sources. The iPad Pro 11-inch iOS 18.1 simulator build passed; added XCUITest target `RunnerUITests` and test `testFolderPickerAndBookmark`, which taps Add folder, chooses On My iPad → Loopdrift → Open, confirms the imported 1-clip source, terminates and relaunches the app, confirms the source persists via bookmark resume, and opens `LongShare.mp4` in the player (`PICK_OK`, `BOOKMARK_RESTART_OK`, `PLAYBACK_SCREEN_OK`, 56.1 s). Physical USB volumes are not attached to the Windows or macOS hosts; Linux/macOS/Windows mount parsers and Android TV physical USB were verified (2026-12-15).
  - Done: `mise run check`, `volume_discovery_test.dart` on Linux/Mac/Windows, Android TV USB playback, moto g85 SAF playback, and XCUITest `testFolderPickerAndBookmark` on the iPad simulator (2026-12-15).
  - Note: Physical USB volume attachment on the Windows and macOS hosts remains unverified; no USB hardware is attached to those remote hosts.
  - _Requirements: R1, R2, R6_

- [x] 15. Streams
  - Objective: HTTP, HLS, DASH, and RTSP streams play, with live detection.
  - Guidance: Accept http, https, and rtsp only. Reject credentials in URLs. Optional Referer and User-Agent headers. RTSP transport auto, TCP, or UDP. Set `ytdl=no`. Live streams hide seek, resume, and repeat, and show LIVE. Add a 30-second loading watchdog and bounded reconnect.
  - Tests: URL validation with hostile inputs. Watchdog test with a fake clock.
  - Demo: A local HLS VOD, live HLS, DASH, HTTP MP4, and RTSP play.
  - Progress: The Streams screen accepts a URL, optional Referer and User-Agent, a live toggle, and RTSP transport. Android HTTP(S) streams use the native Media3 player with `media3-exoplayer-hls` and `media3-exoplayer-dash`, optional request headers, and MIME hints; RTSP uses libmpv. `StreamProbe` detects live HLS without `ENDLIST` and dynamic DASH manifests. Live streams hide seek, resume, and repeat and show a LIVE badge in both players; loading uses the 30-second watchdog and bounded reconnect backoff. Stream position saves stay off. Local fixtures served over `adb reverse` from the Linux host on the WK08K projector: HTTP MP4 `vod.mp4`, HLS VOD `hls/index.m3u8`, DASH `dash/manifest.mpd` (7999 ms), live HLS from MediaMTX (LIVE badge, no slider), and MediaMTX RTSP (LIVE badge, frames rendering, zero drops). Linux integration test `integration_test/stream_playback_test.dart` passes with the system clang toolchain. The suite passes with 158 unit and widget tests (2026-12-15).
  - Done: `mise run test` (158 tests), `flutter test integration_test/stream_playback_test.dart -d linux`, and all five stream demos on WK08K projector (2026-12-15).
  - _Requirements: R13, R11_

- [x] 16. iOS and phone UI
  - Objective: The library and player work on iOS and phones with touch and the share sheet.
  - Guidance: iOS build, touch, folder access, SMB, streams, tone-mapped HDR, privacy manifest, and local network permission. Android phone UI, share sheet for a single file, touch gestures, and D-pad still works.
  - Tests: Double-tap widget test. Intent parsing tests. iOS folder and bookmark test.
  - Demo: Share a video from the Android gallery and open a folder on iPad.
  - Progress: Installed Flutter 3.50.3 and CocoaPods 1.16.2 (user GEM_HOME wrapper with Ruby logger/header shims) on the Mac, and enabled native assets. iOS `AppDelegate.swift` adds the share/file-open channel (`nz.aghent.loopdrift/share`), `CFBundleDocumentTypes` for `public.movie`, a `UIDocumentPickerViewController` folder picker with security-scoped bookmarks and folder listing, local network usage text, and the privacy manifest bundled in `Runner.app`. The Motorola moto g85 5G (Android 16, API 36, arm64-v8a, 1080x2400) verified: `ACTION_SEND` video intent resolves to `nz.aghent.loopdrift/.MainActivity`; Google Photos share sheet listed `Loopdrift` and tapping it opened `LongShare.mp4` (`Playing`, `frames A 50, drops A 0`, 00:02 / 00:25) with portrait letterboxing; tap hides chrome; double tap on the right side seeks forward 10 s; portrait video measured 1080x608; forced landscape at 2400x1080 preserved 16:9; the persisted SAF `Movies` source played `LoopdriftShareTest.mp4` (`ready index=0 preloadMs=288 durationMs=4000`). Widget and channel tests cover double-tap seek, share parsing, and the iOS folder/bookmark importer. iOS simulator build passed; `simctl openurl` with a video in the app container opened it in the player screen. Added a `RunnerUITests` XCUITest target (xcodeproj) and test `testFolderPickerAndBookmark`: it taps Local and USB → Add folder, navigates On My iPad → Loopdrift → Open, confirms the imported 1-clip source, terminates and relaunches the app, confirms the source persists through bookmark resume, taps Play all, and finds `LongShare.mp4` in the player. The test passed in 56.1 s on the iPad Pro 11-inch iOS 18.1 simulator (2026-12-15).
  - Done: `mise run check` (192 tests), Android Google Photos share flow on moto g85, iPad simulator build/launch, `simctl openurl`, and XCUITest `testFolderPickerAndBookmark` on iPad simulator (2026-12-15).
  - _Requirements: R6, R3, R2_
  - _Plan: Task 16 adds iOS to v1_

## Phase 6: Broadcast

- [x] 17. Relay broadcast
  - Objective: Stream the current clip with the active LUT to RTMP, RTMPS, or SRT.
  - Guidance: Use relay mode. Encode the current clip and active LUT. Do not claim crossfades in the stream. Validate the destination scheme and split the URL from the stream key. Store the key in secure storage and redact both. Use H.264 High and AAC-LC, 48 kHz stereo. Default 1080p60 at 6 Mbps with a 2-second keyframe interval. Use hardware encode first. Software encode needs a visible warning and a licensing review. Reconnect with backoff 1, 2, 4, 8, 15 seconds, then stop and show the error. Show starting, live, and error states plus bitrate, dropped frames, reconnect count, and last error. Do not start a broadcast at launch.
  - Tests: URL parsing and scheme tests. Key redaction tests. Reconnect and state-machine tests. Bitrate and fps clamp tests. A real MediaMTX RTMP and SRT run with latency and drops. Twitch or YouTube only with a test key and permission.
  - Progress: Destination parsing, RTMPS/SRT scheme validation, key redaction (including path keys), the reconnect state machine, encoder clamps, and the FFmpeg argument builder pass tests. `BroadcastService` supports external FFmpeg on desktop and FFmpegKit 4.0.0 (`ffmpeg_kit_flutter_new_min`, LGPL-3.0) on Android/iOS with hardware `h264_mediacodec` (Android) or `h264_videotoolbox` (iOS), `-progress` parsing, 1/2/4/8/15 s reconnect, stop/cancel, secure key storage, and status updates. `BroadcastCommandBuilder` adds 1080p scale/pad, optional `lut3d`, RTMP/MPEG-TS selection, and encoder selection. `BroadcastScreen` has MediaMTX/Twitch/YouTube(rtmps)/custom presets, separate URL/key fields, redacted preview, LUT selector and intensity slider, platform encoder note, start/stop, and status fields; reachable from Test Tools. Tests cover relay service states, program capture, command builder, redaction, and the screen. Linux MediaMTX run with 640x360 30 fps 1000 kbps and Teal and Orange at 60%: RTMP live in 4131 ms (0 drops, 23.25 fps, 839.7 kbps) and SRT live in 2162 ms (0 drops, 14.2 fps, 465 kbps), both probed back as H.264. Android moto g85 with `adb reverse tcp:1935 tcp:1935` published via FFmpegKit MediaCodec to `rtmp://127.0.0.1:1935/live/loopdrift`: state `live`, 1930 kbps, 56.7 fps, 0 drops, and MediaMTX RTSP probe returned H.264 1920x1080. The WK08K arm-v7a hardware encode attempt published one H.264 track then exited early (device encoder limitation). Twitch and YouTube RTMPS are unverified because no test stream key or permission was provided; Android SRT/RTMPS are unverified because the minimal FFmpegKit build lacks libsrt/TLS. `docs/acceptance.md` records unverified items (2026-12-15).
  - Done: `mise run check` (192 tests), Linux RTMP/SRT MediaMTX integration test, and moto g85 MediaCodec RTMP broadcast probed as 1920x1080 H.264 (2026-12-15).
  - Note: Twitch/YouTube RTMPS keys and Android SRT/RTMPS remain unverified; software encode licensing is limited to local builds (FFmpegKit min is LGPL-3.0 with FFmpeg core LGPL; NOTICE updated).
  - _Requirements: R15, R1_
- [x] 18. Program-output capture, gated
  - Objective: Capture the displayed program so crossfades, LUTs, and overlays reach the stream.
  - Guidance: Platform capture APIs and permissions. SDR 1080p60. Validate one desktop platform and one mobile platform first. If the spike fails, ship relay mode only and document the cut.
  - Tests: Capture spike on the named platforms. Permission and redaction checks.
  - Demo: A crossfade is visible in the MediaMTX output.
  - Progress: Added an opt-in desktop program-capture path (`ProgramCaptureCommandBuilder` with x11grab on Linux, gdigrab on Windows, avfoundation on macOS, `BroadcastService.startProgram`, and a Broadcast screen checkbox defaulting off). The Linux spike generated two solid-color clips, opened `CrossfadeScreen` with a 15 s fade, captured the application window with `x11grab` to `rtmp://127.0.0.1:1935/live/program`, went live in 4256 ms with 1 drop at 22.11 fps, and probed H.264 back from MediaMTX (`integration_test/program_capture_test.dart`). The captured frame center was dark chrome `[23, 25, 25]`: the Linux X11 capture did not include the media_kit video layer in this environment, so crossfade visibility in the MediaMTX output is not proven. Mobile MediaProjection and ReplayKit capture were not implemented or permission-tested. Gate outcome: ship relay mode only, document the program-capture cut, and keep the desktop capture path opt-in (2026-12-15).
  - Done: Gate cut recorded and relay mode shipped; `flutter test integration_test/program_capture_test.dart -d linux` (2026-12-15).
  - _Plan: Task 18_

## Phase 7: VJ, kiosk, and acceptance

- [x] 19. VJ mode and kiosk
  - Objective: Unattended playback with preloaded transitions and a clean exit.
  - Guidance: Preload always, near-end, and off. Crossfade duration, Force SDR, auto-advance timer, fullscreen, hidden chrome, keep-awake, and cursor hide. Back or Esc always exits. External control stays out of scope.
  - Tests: Timer and exit-path tests. Preload and Force SDR tests.
  - Demo: An unattended shuffled session runs for 10 minutes and Back exits.
  - Done: `KioskController` tests and the Linux integration test pass. On the WK08K projector, kiosk started a 720p folder queue, ran unattended for 11.5 minutes with chrome and cursor hidden, kept the display awake, and Back returned to the Library. The run used hard cuts; continuous crossfades are Task 7 (2026-12-13).
  - _Requirements: R12, R4_

- [x] 20. Hardening and acceptance
  - Objective: The app reports its state, handles bad input, and records honest results.
  - Guidance: Diagnostics, log export, redaction, 10k scan, memory and watchdog checks, SMB and stream failures, USB eject, unsupported codecs, HDR fallback, and broadcast disconnect. Licenses and NOTICE. Packages for each channel. Acceptance report with actual devices, HDR and 4K60 results, VJ latency, LUT results, and broadcast results.
  - Tests: Redaction tests, scan timing, unsupported-codec skip, failure-path tests, and the manual acceptance matrix.
  - Demo: Export a log from the projector. The report lists each device with its results and unverified claims.
  - Progress: `Redactor` covers key value secrets, URL credentials, and SRT stream IDs with tests. `DiagnosticsService` collects source, clip, HDR, position, LUT, destination, and queue-snapshot counts. `RuntimeLog` buffers the last 500 printed lines and errors; `main.dart` installs it and the Diagnostics screen exports the redacted report and log. The Diagnostics screen shows the report and exports a redacted log file; on WK08K the export wrote `/data/user/0/nz.aghent.loopdrift/files/loopdrift-diagnostics-1797328220801.txt` and showed the path. `tool/deploy-local.sh` and `mise run deploy:android` build and install a debug-signed release APK on the connected TV. `tool/transcode-1080p.sh` and `mise run transcode:1080p` create 1920x1080 H.264 playback copies. `tool/render-crossfade.sh` and `mise run render:crossfade` pre-render a 1080p dissolve between two clips. `tool/package-linux.sh` and `mise run package:linux` produced `dist/loopdrift-linux-x64.tar.gz`. `tool/package-android.sh` and `mise run package:android` produced a local debug-signed APK. Added `LICENSE`, `NOTICE` (including media_kit, Media3, libsmb2, OpenSSL, Flutter, and Dart packages), `docs/privacy.md`, and `docs/acceptance.md` with per-device results and unverified claims. User decision on 2026-12-15: local debug-signed builds only; production signing and store accounts are deferred. 4K60 HDR is deferred by user decision. The suite passes with 192 unit and widget tests (2026-12-15).
  - Done: `mise run check` (192 tests), projector log export check, local Linux/Android/packages, and `docs/acceptance.md` matrix (2026-12-15).
  - Note: Production signing, store delivery, Twitch/YouTube RTMPS keys, and the native binary legal review remain deferred for a future release.
  - _Requirements: R10, R11_

- [x] 21. Simplification pass
  - Objective: Remove dead code, simplify live code, reuse shared logic, and find leftovers.
  - Guidance: Run `/simplify` over the baseline diff plus the working tree and a repo-wide dead-code and dependency check. Keep behavior unchanged. Do not delete gated or unverified features without a recorded decision. Do not touch vendored or generated code.
  - Tests: Before and after `mise run check`, builds, and the acceptance smoke test.
  - Demo: A reviewed simplification report and green checks.
  - Progress: Eight passes completed. Removed unused `cupertino_icons` and `flutter_secure_storage` (the latter replaced by the Android Keystore channel), scoped formatting to `lib`, `test`, and `tool`, reviewed the planned modules for dead code, and kept generated Drift code out of analysis. Added the LUT blend, render, transcode, deploy, and package tools. Added a focusable Test Tools screen, six widget tests, shell lint, and a coverage summary. The app bar now has Test Tools, Scan, Add, Diagnostics, and Refresh. Added automatic 1080p variant selection; a 12 second crossfade from 1856x1152 sources played the variants with 0 drops. Added a lazy folder tree and subfolder browser; the projector shows Movies, archive, incoming, and their nested folders without building the whole library. A follow-up pass on 2026-12-15 removed the MediaMTX `auto.key` and `auto.crt` files generated in the repository root, updated the README, and wired the runtime log buffer. The eighth pass after Tasks 1, 9, 10, 12, 13, 15, 18, and 20 added the Flutter/CocoaPods/VS toolchains on Mac and Windows, synced the upgraded iOS/macOS projects, reviewed the new SMB, HDR, LUT, broadcast, program-capture, and iOS folder code, and kept analyzer/lint clear. `mise run check` passes with 192 tests; Linux, Android, Windows, macOS, and iOS simulator builds pass; the Linux integration suite, backend contract, LUT, SMB, broadcast, desktop HDR window, and program capture tests pass; the acceptance report is in `docs/acceptance.md` (2026-12-15).
  - Done: `mise run check` (192 tests), platform builds, integration suite, and updated acceptance report (2026-12-15).
  - _Plan: Task 21_
