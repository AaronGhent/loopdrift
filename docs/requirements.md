# Requirements Document

> Repository note: this document came from the private working copy. Task status is in `docs/tasks.md`.

Feature: Loopdrift, a cross-platform video player

> Scope status: reconciled with the current plan on 2026-12-16. The plan at `docs/plan.md` is authoritative for v1 scope. The operational checklist and recorded results are in `tasks.md`; unverified claims are in `docs/acceptance.md`.

## Introduction
Loopdrift plays local, USB, network-share and stream video. It opens to a source picker, or takes a dropped file, folder or stream, and plays it with shuffle, repeat and resume. Android TV (the 1080p, 32-bit projector) was the first target. Phones, Windows, Linux, macOS and iOS/iPadOS are in scope. Web is outside v1.

## Decisions and assumptions
Decisions use the IDs from the planning rounds (Q1 to Q15). Items the spec depends on are listed first.

- Q3: Android reads local and USB files through MediaStore, with SAF as the fallback. Phones also use the folder picker where it works.
- Q4: Android TV uses Media3 for HDR clips and Media3/ExoPlayer for multi-clip SDR queues and kiosk; single-clip SDR and streams use media_kit/libmpv where noted below.
- Q5: iOS is in scope. Local debug-signed builds are the current release artifacts; production signing, store accounts and store delivery are deferred.
- Q6: Test hardware: the Windows 11 PC, the Mac build host, the Linux workstation, the Android TV projector, the moto g85 phone and the iPad simulator.
- Q7 (b): HDR code ships in v1. No HDR claim is made until a device verifies it.
- Q8: Gitea holds the source and defines the builds.
- Q9: The Windows PC has an RTX 30 series GPU, which decodes AV1 in hardware.
- Q10: A Motorola moto g85 5G (Android 16, arm64-v8a) is the Android phone test device.
- Q11 (a): Linux HDR code ships in v1, unverified.
- Q12: GitHub holds release files only. The source stays on Gitea.
- Q13: No extra research topics.
- Q14 ("y"): Follow Glowreel's conventions. Copy no files from Glowreel without approval.
- Q15: SMB test servers are Samba in Docker (verified), Windows file sharing and a NAS when available.

Assumptions:
- minSdk 29 (Android 10). Android 9 phones are out.
- App ID nz.aghent.loopdrift, name Loopdrift, Apache-2.0.
- Gitea 1.26.2 or newer.

Out of scope for v1: web, Dolby Vision, HDR10+ dynamic metadata, DRM (Widevine, FairPlay, PlayReady), audio-only libraries, casting, background playback, external VJ control protocols, mobile program-output capture, production signing/store delivery, and any 4K60 HDR claim until a 4K HDR display exists.

## Glossary
- **Engine:** a playback implementation: mpv through media_kit, Media3/ExoPlayer, or the separate libmpv window.
- **Source:** a place clips come from. Its kind is `mediaStore`, `folder`, `saf`, `ios_folder`, `smb` or `stream`.
- **HDR-flagged clip:** a clip whose probe reports a PQ or HLG transfer.
- **Loopback range server:** a Dart HTTP server on 127.0.0.1 that serves SMB and other non-direct sources to the engines with byte ranges.
- **Gate:** a task whose failure changes the plan.

## Requirements

#### R1. Sources
**User story:** As a viewer, I want to add local folders, USB drives, SMB shares and streams, so that everything plays from one app.

Acceptance criteria:
1. THE system SHALL support folder, mediastore, SAF, iOS folder, SMB and stream sources.
2. WHEN the app restarts, THE system SHALL keep every source and its cached clips.
3. THE stream source SHALL accept HTTP, HLS, DASH and RTSP URLs.
4. WHEN a source's volume or share disappears, THE system SHALL mark the source offline and keep its cached index.
5. THE scanner SHALL handle a 10,000-file tree without freezing the UI.

#### R2. Android storage
**User story:** As a phone or TV viewer, I want my local and USB videos found on their own, so that I don't depend on a folder picker that may not work.

Acceptance criteria:
1. THE Android app SHALL list videos from every attached storage volume through MediaStore.
2. ON phones, THE app SHALL offer the system folder picker where it works.
3. ON Google TV, THE app SHALL NOT depend on the folder picker, because the projector's picker is a stub.
4. THE scanner SHALL skip the `._` files that macOS leaves on exFAT volumes.
5. THE Android app SHALL request READ_MEDIA_VIDEO on API 33 and newer, and READ_EXTERNAL_STORAGE on API 29 to 32.

#### R3. Engines
**User story:** As a viewer, I want each clip to play with the engine that suits it, so that SDR plays everywhere and HDR is ready where a display can show it.

Acceptance criteria:
1. ON Android, multi-clip SDR queues and kiosk SHALL use the native Media3/ExoPlayer two-slot path; single-clip SDR SHALL use media_kit where resume and controls are required.
2. ON Android TV, HDR-flagged clips SHALL use Media3 in a SurfaceView with hybrid composition and fall back to media_kit SDR tone mapping when Media3 cannot open the clip.
3. ON phones and iOS, HDR clips SHALL be tone-mapped and SHALL NOT claim HDR output.
4. ON desktop, SDR clips SHALL play through media_kit and HDR-flagged clips SHALL open in a separate libmpv window.
5. AT ANY TIME, only one backend family SHALL own the program output; transition decks are internal to that backend.

#### R4. Queue
**User story:** As a viewer, I want shuffle, repeat, next and previous to behave predictably, so that a long folder plays the way I set it.

Acceptance criteria:
1. THE queue SHALL support global shuffle, folder shuffle and sequential order.
2. WHILE folder shuffle is on, THE queue SHALL keep each folder's clips together.
3. THE repeat setting SHALL be 1, 2, 3 or infinite for each clip. N plays SHALL map to mpv `loop-file=N-1`, and infinite SHALL map to `inf`.
4. WHEN the user presses Next, THE queue SHALL advance, even during infinite repeat.
5. WHEN the user presses Previous and the clip is past 3 seconds, THE queue SHALL restart the clip. Otherwise it SHALL go to the previous clip.
6. WHEN a file is dropped, THE queue SHALL play it first, then the rest of its folder in the current shuffle mode.

#### R5. Resume
**User story:** As a viewer, I want each clip to pick up where I stopped, and the last queue to come back after a restart.

Acceptance criteria:
1. WHILE a clip plays, THE system SHALL save its position every 5 seconds and on pause, stop, background and exit.
2. THE system SHALL NOT resume a live stream, or a saved position within 5 seconds of the start or within 10 seconds of the end.
3. WHEN a clip's size or modification time has changed, THE system SHALL discard its saved position.
4. THE system SHALL resume only the first play of a clip. Repeat loops SHALL start from the beginning.
5. WHEN a clip resumes, THE system SHALL show a Resumed badge with a Start over action.
6. WHEN the app launches, THE system SHALL offer a Continue prompt that restores the last queue.

#### R6. Input
**User story:** As a viewer on any device, I want controls that suit that device, so that I can use the app without a mouse or a touch screen.

Acceptance criteria:
1. ON Google TV, THE system SHALL move focus with the D-pad and SHALL show a visible focus ring.
2. ON phones, a tap SHALL toggle the controls, and a double tap SHALL seek 10 seconds.
3. ON desktop, THE system SHALL accept keyboard shortcuts for space, the arrow keys, F, M and Esc.
4. ON desktop, THE system SHALL accept dropped files, folders, text and URLs.
5. ON phones, THE system SHALL accept a single video from the share sheet.

#### R7. HDR
**User story:** As a viewer with an HDR display, I want HDR clips to play in HDR when the app has proved it works, and I want the app to be honest about what it has verified.

Acceptance criteria:
1. THE system SHALL ship HDR code for Android TV, Windows, Linux and macOS in v1.
2. THE system SHALL NOT claim HDR output for any platform until a display verifies it.
3. THE system SHALL mark a clip HDR when its transfer is PQ or HLG. A 10-bit or BT.2020 signal alone SHALL NOT mark a clip HDR.
4. THE system SHALL NOT claim 4K60 HDR until a 4K HDR display has verified it.

#### R8. Distribution
**User story:** As the maintainer, I want local packages and a defined CI path, so that each platform has a reproducible build.

Acceptance criteria:
1. THE project SHALL build Linux, Android, Windows, macOS and iOS artifacts.
2. THE project SHALL produce local debug-signed Linux and Android packages as the current release artifacts.
3. THE project SHALL defer production signing, store accounts and store delivery until approved.
4. Web SHALL remain outside v1.

#### R9. Repositories and CI
**User story:** As the maintainer, I want the source and the builds to stay on my own Gitea, so that only release files go to GitHub.

Acceptance criteria:
1. THE source SHALL stay on Gitea.
2. THE build system SHALL define Gitea runner jobs for Linux, Windows and macOS.
3. WHEN a commit is pushed to master, THE CI SHALL build every target.
4. THE release job SHALL create a GitHub release draft only after the user approves it.

#### R10. Privacy
**User story:** As a user, I want the app to stay quiet on my network, so that my viewing stays private.

Acceptance criteria:
1. THE app SHALL NOT include analytics or crash-reporting packages. A CI check SHALL fail the build if one appears.
2. THE app SHALL NOT make network calls at startup.
3. THE app SHALL NOT write credentials to logs, URLs or diagnostics.

#### R11. Acceptance devices
**User story:** As the maintainer, I want to know which device each claim was tested on.

Acceptance criteria:
1. THE acceptance report SHALL list each tested device and host, including the projector, phone, Windows PC, Linux workstation, Mac and iPad simulator, with its results.
2. THE report SHALL mark HDR and 4K60 results as unverified until a display verifies them.
3. THE report SHALL list deferred, cut and unverified features.

#### R12. Kiosk
**User story:** As a display owner, I want unattended fullscreen playback, so that the app can run as signage or an ambient screen.

Acceptance criteria:
1. WHILE kiosk mode is on, THE system SHALL play fullscreen, auto-advance, hide the chrome after 3 seconds and hide the cursor.
2. WHILE kiosk mode is on, THE system SHALL keep the display awake.
3. THE system SHALL exit kiosk mode on Back or Esc at any time.

#### R13. Streams
**User story:** As a viewer, I want to play web and live streams from a URL, so that I can watch them without a file.

Acceptance criteria:
1. THE stream form SHALL accept http, https and rtsp URLs only.
2. THE stream form SHALL reject URLs that contain credentials.
3. THE stream form SHALL offer optional Referer and User-Agent headers, and an RTSP transport of auto, TCP or UDP.
4. THE system SHALL set `ytdl=no` on every stream.
5. WHEN a live stream plays, THE system SHALL hide seek, resume and repeat, and show LIVE.
6. IF a stream takes more than 30 seconds to load, THEN THE system SHALL stop waiting and show a loading error.

#### R14. SMB
**User story:** As a viewer with a NAS, I want to browse and play SMB shares on every platform.

Acceptance criteria:
1. THE system SHALL read SMB shares through libsmb2 (`dart_smb2`) in a worker isolate and serve them through the loopback range server on Android and desktop; iOS support is unverified.
2. THE SMB client SHALL require signing and SHALL use SMB3 encryption where the server supports it.
3. THE SMB client SHALL NOT negotiate SMB1.
4. THE loopback range server SHALL bind to 127.0.0.1, SHALL use a random token per item, and SHALL serve only the files it was given.
5. WHEN a share becomes unreachable, THE system SHALL mark the source offline, retry with backoff, and resume playback at the saved position after reconnect.
6. THE system SHALL also allow mounted OS shares as folder sources on desktop.
7. THE system SHALL store SMB passwords in secure storage, never in URLs or logs.

#### R15. Broadcast
**User story:** As a VJ, I want to stream the current clip with the active LUT to MediaMTX, Twitch or YouTube, so that remote viewers see the program.

Acceptance criteria:
1. Relay mode SHALL encode the current clip and active LUT to RTMP, RTMPS or SRT; transitions appear as cuts and crossfades are not claimed in the stream.
2. THE system SHALL validate the destination scheme, split URL and stream key, store keys in secure storage and redact them in logs and diagnostics.
3. THE system SHALL default to H.264 High and AAC-LC at 48 kHz stereo, 1080p60 and 6 Mbps with a 2-second keyframe interval, clamp unsupported settings, prefer hardware encode, and show a visible warning with a licensing review for software encode.
4. THE system SHALL reconnect with backoff 1, 2, 4, 8, 15 seconds, then stop and show the error; it SHALL show starting, live and error states with bitrate, dropped frames, reconnect count and last error, and SHALL NOT start at launch.
5. Program-output capture SHALL be gated and opt-in; after the failed crossfade-capture gate, v1 SHALL ship relay mode only with the desktop capture path opt-in and documented as a cut.

#### R16. LUTs
**User story:** As a VJ, I want bundled and imported LUTs with adjustable intensity, so that I can grade clips without external tools.

Acceptance criteria:
1. THE app SHALL bundle only the six owned LUTs and SHALL NOT bundle the Presetpro or Stockpresets files.
2. THE app SHALL parse and validate `.cube` files with `LUT_3D_SIZE` from 2 to 64, finite RGB triples and a size cap, and SHALL reject malformed files without crashing.
3. THE app SHALL list bundled and imported LUTs, offer an intensity slider, persist the selection, generate and cache blended LUTs by hash and intensity, and apply the same state to both decks.
4. THE app SHALL bypass LUTs for HDR by default and offer tone-map and grade in Force SDR mode; the HDR LUT limitation SHALL be documented in the UI.

#### R17. VJ transitions
**User story:** As a VJ, I want preloaded cuts and crossfades with predictable fallback, so that a shuffled queue plays without visible decode stalls.

Acceptance criteria:
1. THE SDR transition engine SHALL use two decks with preload policies always, near-end and off, and SHALL support cut, crossfade, repeat in place and failure fallback.
2. IF the standby deck is not ready, THEN THE system SHALL show a loading state or cut to black and log the miss.
3. Transitions involving HDR SHALL cut unless Force SDR is enabled; Force SDR SHALL tone-map and SHALL be labelled clearly.
4. VJ controls SHALL expose preload policy, crossfade duration, Force SDR, auto-advance timer, fullscreen, hidden chrome, keep-awake and cursor hide, with Back or Esc always exiting.
5. External VJ control protocols SHALL remain out of scope in v1.

## Research inputs
- No extra research topics (Q13).
- Glowreel is a read-only reference for conventions (Q14). No file is copied from it without approval.
- video-clip-editor is a LUT and crossfade reference only. The six generated LUTs are the only approved LUT assets.
