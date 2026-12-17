# Changelog

## 0.1.0-alpha.1 - 2026-12-17

First alpha artifacts, debug-signed: Android APKs for arm64-v8a, armeabi-v7a and x86_64; Linux x64 tar.gz; Windows x64 zip. SHA256SUMS accompanies the release. Source is published at https://github.com/AaronGhent/loopdrift.


- Library, queue, shuffle, repeat, and resume across folders, MediaStore, SAF, SMB, and streams.
- Native Android multi-clip crossfade and single-clip playback. Media3 HDR path for Android TV.
- Desktop playback with media_kit, a separate libmpv window for HDR clips, and LUTs.
- Relay broadcast to RTMP, RTMPS, and SRT.
- Kiosk mode and diagnostics export with credential redaction.

Fixed before publication:

- Queue refill could replay the clip that had just ended in libraries of more than 20 clips.
- Shuffle and folder shuffle had no effect on the native Android crossfade path.
- Single-clip playback ignored the repeat count on Android.
- Android 10 and 11 could crash when a player opened without a LUT, because the call needs Android 12.
- MediaStore listing could crash the app when a query failed.
- LUT paths containing a colon failed in both ffmpeg and mpv.
- Removing an SMB source left its password in storage.
- The library database was stored in the user-visible Documents folder.

Fixed after the initial public source:

- Rescans no longer delete cached clips and resume positions when a root is missing or a listing is empty.
- Failed probes no longer overwrite stored HDR and codec metadata, and unchanged files skip re-probing.
- Broadcast errors, logs, runtime logs and headers now redact stream keys, URL path segments, query values and credentials.
- Desktop keyboard shortcuts now receive focus; verified Space pause/resume on Linux.
- Removed unused dual-deck and LUT blend cache code.
- Native crossfade and single-clip screens now use PlaybackSession for queue, repeat, resume and snapshots.
- Added ClipEntries indexes and Drift schema v1/v2 snapshots.
- Switched mobile FFmpegKit to the full package with TLS and SRT.
- Added platform secret stores: Keychain on iOS/macOS, Credential Manager on Windows, libsecret on Linux, with the restricted file as fallback.
- Removed the macOS App Sandbox entitlement for Developer ID builds.
- Excluded encrypted secret preferences from Android backup and device transfer.
- Marked RunnerUITests skipped in the shared iOS scheme and removed hard-coded clang paths.
