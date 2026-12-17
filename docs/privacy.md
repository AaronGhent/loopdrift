# Privacy

Loopdrift has no analytics, crash reporting, advertising, or telemetry code. It makes no network requests at startup.

Data handled by the app stays on the device unless you start an action that needs the network:

- Library sources, clips, saved playback positions, queue snapshots, LUT records, and broadcast destinations are stored in the local SQLite database.
- SMB passwords are stored through `SecretStore`. On Android they are encrypted with a key held in the Android Keystore. On iOS and macOS they are stored in the Keychain, on Windows in Credential Manager, and on Linux in libsecret. If the platform secret store is unavailable, the app falls back to a `secrets.json` file in the app support folder; on macOS and Linux that file has owner-only permissions and is not encrypted. Broadcast stream keys are never saved; you enter them before each start. No secret is stored in the database or written to logs.
- Stream and SMB connections go only to addresses you enter. Request headers you set are sent only to that stream host.
- Broadcast relay connections go only to destinations you add.
- Shared videos from the Android share sheet are read with the temporary URI permission granted by the share intent. The app does not copy or upload the file.
- Folders selected with Android SAF keep a persisted read permission managed by Android. The folder tree URI is saved in the source configuration.
- `Export redacted log` writes a local diagnostics file on your device. Stream keys, passwords, URL credentials, authorization headers, and SRT stream IDs are redacted before writing.

Permissions used on Android:

- Internet and network state for streams, SMB, and broadcast.
- Wake lock for kiosk playback.
- Video/storage read access for MediaStore scanning.
- The app has no location, contacts, microphone, camera, or telephony permissions.

Removing app data or uninstalling the app removes the local database, settings, saved positions, and logs. Exported diagnostics files remain where you saved them until you delete them.
