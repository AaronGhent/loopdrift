# Design: Loopdrift

> Repository note: this document came from the private working copy. Task status is in `docs/tasks.md`.

> Scope status: reconciled with the plan on 2026-12-16. The plan at `docs/plan.md` is authoritative for scope and design. The reconciled operational checklist is `tasks.md`; recorded device results and unverified claims are in `docs/acceptance.md`.

Implements `requirements.md`. Source: the plan at `docs/plan.md`. The earlier exploratory plan was removed from the repository, and `docs/plan.md` wins over it. Each task in `tasks.md` names the requirements or plan task it covers.

## Implementation status

Verified through 2026-12-15:

- Android multi-clip playback and kiosk use a native Media3/ExoPlayer two-slot path with `TextureView` alpha dissolves. 1080p H.264 crossfade and 1080p HEVC playback drop 0 frames; a 500-entry stress run stayed stable for five minutes. Single-clip playback and desktop use media_kit.
- Android HDR-flagged clips use Media3 in a `SurfaceView` through hybrid composition with media_kit SDR tone-map fallback. HDR output remains unverified because `screencap` cannot capture the SurfaceView layer and no HDR display is attached.
- Desktop HDR opens a separate libmpv window with `gpu-next`; the open, return and position-save path passes on Linux and Windows 11. HDR display output remains unverified.
- LUTs are live on Android native paths through an AGSL `RuntimeShader` `RenderEffect` on both `TextureView`s and on media_kit paths through `lavfi=[lut3d=file=...]`. HDR bypasses LUTs by default.
- Android HTTP(S), HLS and DASH streams use native Media3; RTSP and desktop streams use media_kit/libmpv. HTTP MP4, HLS VOD, live HLS, DASH and RTSP were verified on the WK08K projector; DASH on desktop is unverified.
- MediaStore and SAF cover Android storage, SMB uses `dart_smb2` 0.5.3 with libsmb2 and the loopback range server, and volume discovery covers Linux, Windows and macOS. iOS folder picker and security-scoped bookmarks pass on the iPad simulator.
- Broadcast ships relay mode on desktop FFmpeg and Android/iOS FFmpegKit; RTMP and SRT to MediaMTX were verified on Linux and RTMP MediaCodec on the moto g85. Program capture is cut to an opt-in desktop path after the crossfade-capture gate failed.
- Secure storage uses an Android Keystore AES/GCM channel with a 0600 file fallback when the platform channel is absent. iOS and desktop use the fallback unless a platform channel is added.
- Tests: 192 unit and widget tests, with recorded Linux integration tests for backend contract, LUT playback, SMB, streams, broadcast relay, desktop HDR window and program capture. Platform builds pass on Linux, Android, Windows, macOS and the iOS simulator.
- Unverified or deferred: HDR output on any device, 4K60/HDR60, Twitch/YouTube RTMPS, Android SRT/RTMPS, physical USB on Windows/macOS, iOS physical-device behavior, Gitea CI run, production signing/store delivery and native binary legal review.

## Background
Research findings the design depends on:
- MediaStore's `getExternalVolumeNames` returns one name per attached storage device, so a USB drive can be queried like internal storage. (Android MediaStore reference)
- The projector is an XGIMI WK08K. Retail listings say 1080p. Glowreel's README says it is 32-bit, runs Android 14, and its folder picker does nothing.
- Glowreel's emulator script uses `system-images;android-30;android-tv;x86`. That image is 32-bit, and Flutter can't target it, so the TV emulator needs an x86_64 Android TV image. The script's default GPU mode is `swiftshader_indirect`, which is software rendering. Glowreel's README says video can stay black under it. Try host GPU mode first.
- media_kit's Android libmpv build includes armeabi-v7a, arm64-v8a, x86 and x86_64. The workspace pins media_kit 1.2.6 and Flutter 3.50.3.
- Flutter's Android targets are ARM 32-bit, ARM 64-bit and x86-64. (Flutter Android deployment docs)
- Flutter's hybrid composition gives correct SurfaceView support. The texture layer loses SurfaceView accessibility. (Flutter Android platform views docs)
- desktop_drop accepts files, folders, text and URLs on Windows, Linux and macOS.
- libsmb2 is LGPL-2.1. It supports SMB 2 and 3, signing, and SMB3 encryption with NTLM. Authentication and encryption need a cryptographically secure random source. (libsmb2 README)
- Gitea's act_runner runs jobs directly on Linux, macOS and Windows. It needs Gitea 1.26.2 or newer. (gitea.com/gitea/act_runner)
- mpv's `loop-file=N` replays the file N times after the first play, so repeat R maps to `loop-file=R-1`. Without a window ID (`wid`), mpv opens its own window. (mpv manual)
- Google Play charges a US$25 one-time fee and requires ID verification. Personal accounts must meet testing requirements before publishing. The tester count is not verified. (Play Console registration guide)
- On the Linux workstation, `/dev/kvm` exists, and the emulator and an API 37 phone image are installed. The NDK and CMake are not installed.

## Proposed Solution

```mermaid
flowchart LR
  UI["Flutter UI"] --> S["PlaybackSession queue repeat resume"]
  S --> B{Backend}
  B -->|"Android multi-clip SDR"| M3["Media3 TextureView two-slot"]
  B -->|"Android TV HDR"| M3H["Media3 SurfaceView"]
  B -->|"Single-clip SDR, desktop SDR, phones, iOS"| MK["mpv via media_kit"]
  B -->|"Desktop HDR"| W["Separate libmpv window"]
  S --> DB[("Drift SQLite")]
  DB --> SC["Scanners"]
  SC --> MS["MediaStore scanner (Kotlin)"]
  SC --> FS["Filesystem scanner (Dart isolate)"]
  SMB["dart_smb2 / libsmb2 worker"] --> LB["Loopback range server"]
  LB --> MK
  LB --> M3
  LB --> M3H
  M3 --> BC["Broadcast relay encoder"]
  M3H --> BC
  MK --> BC
```

Key decisions:
- One `PlaybackSession` owns the queue and the active/standby deck state. The UI does not know which engine renders a clip.
- Android multi-clip SDR queues and kiosk use the native Media3 two-slot path; single-clip SDR, streams and desktop SDR use media_kit. Only one backend family owns the program at a time.
- Android HDR detection uses `MediaExtractor`, so the probe needs no engine. Android TV HDR uses Media3 in a `SurfaceView` with Flutter controls over it and falls back to media_kit SDR tone mapping on failure.
- Desktop SDR uses media_kit. Desktop HDR opens a separate in-process libmpv window with mpv controls and returns at the saved position.
- SMB playback uses `dart_smb2` (libsmb2) in a worker isolate and the tokenized loopback range server on 127.0.0.1.
- LUTs blend to a cached `.cube` by hash and intensity; Android native paths apply an AGSL shader and media_kit paths use `lavfi lut3d`. HDR bypasses LUTs by default.
- Broadcast v1 is relay mode through external FFmpeg on desktop and FFmpegKit on Android/iOS. Program output capture is cut to an opt-in desktop path after the gate failed.
- Secure storage uses a platform `secret_store` channel with a 0600 fallback file when the channel is absent.

## Gates
A failure at a gate changes the plan. Each gate is a task in `tasks.md`.
- **Task 3:** libmpv 1080p SDR on the 32-bit projector dropped about 8.5 fps, so Android multi-clip and kiosk moved to the native Media3 two-slot path; media_kit remains for single-clip playback.
- **Task 4:** MediaStore listed the exFAT USB volume and played a clip; the gate passed. SAF remains the fallback.
- **Task 9:** Android TV HDR through Media3 showed no evidence of dropped frames and stays in v1. Visual HDR output is unverified.
- **Task 10:** The desktop libmpv HDR window opened and returned the position on Linux and Windows 11 and stays in v1; HDR display output is unverified.
- **Task 11:** 4K60 validation is deferred by user decision; no 4K60 HDR claim is made.
- **Task 18:** The Linux program-capture spike did not capture the video layer, so crossfade capture failed. Relay mode ships; desktop capture remains opt-in and mobile capture is not implemented.

## Changes from the original plan
- Google TV came before phones and desktops as a de-risking order, not as reduced platform scope.
- MediaStore replaces the SAF tree as the primary Android storage path; SAF remains the fallback.
- Android multi-clip SDR and kiosk use a native Media3 two-slot revision after media_kit missed 1080p frame pacing.
- The HDR window runs libmpv in-process. There is no separate mpv process, JSON IPC bridge or pipe.
- minSdk is 29 (Android 10), since removable-volume discovery needs it.
- Linux HDR code ships unverified (Q11 a). The Ubuntu 22.04 Wayland HDR claim is dropped.
- Flutter is pinned to 3.50.3 in `mise.toml`, replacing 3.35.1.
- CI defines Gitea runner jobs; GitHub holds release files only.
- iOS is in scope; web is out of v1.
- Local debug-signed builds are the current release artifacts; production signing, store delivery and 4K60 HDR validation are deferred.

## Data Model
Drift tables in `lib/data/database.dart`:
- `sources`: `id`, `kind` (`mediaStore`, `folder`, `saf`, `ios_folder`, `smb`, `stream`), `name`, `config_json`, `status` (`ready`, `scanning`, `offline`, `error`), `created_at`, `last_scan_at`, `clip_count`. The original `removable` kind is folded into `mediaStore` on Android and `folder` on desktop.
- `clips`: `id`, `source_id`, `key`, `rel_path`, `parent_path`, `name`, `locator`, `size_bytes`, `mtime_ms`, `duration_ms`, `width`, `height`, `video_codec`, `bit_depth`, `transfer`, `primaries`, `frame_rate`, `is_hdr`, `last_seen_scan`, `error_count`, `last_error`.
  - `locator` holds a content URI for `mediaStore`/`saf` clips, a file path for `folder`/`ios_folder` clips, an SMB relative path for `smb` clips, and the stream URL for `stream` sources.
- `positions`: `clip_key` (primary key, cascades from `clips.key`), `position_ms`, `duration_ms`, `updated_at`.
- `history`: `id`, `clip_key`, `played_at`.
- `queue_snapshots`: `id` (single row), `clip_keys_json` (ordered queue JSON), `current_index`, `shuffle_mode`, `repeat_count`, `updated_at`. It backs the Continue prompt in R5.6.
- `luts`: `id`, `name`, `path`, `hash` (unique), `bundled`, `created_at`.
- `broadcast_destination_entries`: `id`, `kind`, `name`, `url`, `key_ref`, `preset_json`, `created_at`.
- `settings`: key/value table for typed app settings.

Constraints: unique keys on `clips.key` and `luts.hash`; foreign keys enabled with cascade deletes from `sources` to `clips` and from `clips.key` to `positions.clip_key`; schemaVersion 1. Keep scan batches at 200 to 500 rows and delete stale rows only after a complete scan.

## Core Rules

### Shuffle
- Build the queue from clip IDs, not full clip objects.
- Global shuffle: Fisher-Yates over all clips. If the first clip equals the last one played, swap it with another random clip. Refill with a new shuffle when the queue runs out. Keep a recent history of about 20 clips, to avoid immediate repeats across refills when the library is large enough.
- Folder shuffle: group clips by immediate parent folder. Shuffle the folder order, shuffle the files inside each folder, then concatenate. Each folder's clips stay together (R4.2).
- Sequential: sort by relative path.
- Tapping a clip starts a session with that clip first, then the rest of the queue in the configured order.

### Repeat and queue
- Repeat is global and applies to each clip: 1, 2, 3 or infinite. The default is 1.
- N means N total plays. On mpv, N maps to `loop-file=N-1`, and infinite maps to `inf`. Put this mapping in one tested function.
- On Media3, count end-of-item events and seek to the start until the count is reached.
- Next always advances to the next queue item, even during infinite repeat.
- Previous restarts the current clip when its position is past 3 seconds. Otherwise it goes to the previous clip.

### Resume
- Save the position every 5 seconds while playing, and on pause, stop, background and app exit.
- Do not resume live streams. Do not resume a saved position within the first 5 seconds, or within 10 seconds of the end.
- Invalidate the saved position if the clip's size or `mtime` has changed.
- On load, seek to the saved position after the first playing or loaded event. Show a "Resumed" badge with a "Start over" action.
- Repeat loops after the first play start from the beginning. Resume applies only to the first play of a clip.

## Loopback Range Server
- Bind to `InternetAddress.loopbackIPv4` (127.0.0.1) on port 0. Use a random 128-bit token per item. No directory listing and no arbitrary path access.
- Implement `GET` and `HEAD` with `Range: bytes=start-end`, `bytes=start-` and `bytes=-suffix`. Send `Accept-Ranges`, `Content-Length` and `Content-Range`, and return 206 and 416.
- Byte sources use the generic `RangeSource` interface: local files and SMB files from the `dart_smb2` worker, with chunked reads. SAF and MediaStore content URIs are played through the native content path where supported; SMB playback resolves to the tokenized loopback URL.
- Close the server and all sources when the session ends. Reject requests without the token.
- Test with unit tests for range parsing, and with the SMB and range-path integration tests.

## Remaining verification and approvals
These items are recorded as unverified or deferred in `docs/acceptance.md` and do not reopen completed tasks:
- 4K HDR TV/Android TV device and Windows 11 HDR display for HDR output and 4K60 validation (4K60 deferred by user decision).
- Physical USB hardware on the Windows and macOS hosts.
- Physical iOS device testing; only the iPad simulator is verified.
- Twitch/YouTube RTMPS test keys and permission; Android SRT/RTMPS require an FFmpegKit build with libsrt/TLS.
- NAS and Windows SMB sharing for broader SMB coverage; large MKV and induced network-drop reconnect tests.
- Gitea runner installation so the CI workflow can run.
- Production signing, store accounts, and the native binary legal review.
