# Changelog

## Unreleased

First public source. No release artifacts yet.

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
