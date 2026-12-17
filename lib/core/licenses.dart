import 'package:flutter/foundation.dart';

var _nativeLicensesRegistered = false;

/// Adds the native components to the licence page. Dart package licences are
/// listed by Flutter itself. The full notices are in the NOTICE file.
void registerNativeLicenses() {
  if (_nativeLicensesRegistered) return;
  _nativeLicensesRegistered = true;
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['FFmpeg, libmpv, and libass (through media_kit)'],
      'These native libraries ship inside the media_kit packages. mpv and '
      'FFmpeg are GPL or LGPL depending on the build. libass is ISC. The '
      'licence texts and source references are in NOTICE and in the release '
      'archive.',
    );
    yield const LicenseEntryWithLineBreaks(
      ['libsmb2 and OpenSSL (through dart_smb2)'],
      'libsmb2 is licensed under the LGPL 2.1 or later. OpenSSL is licensed '
      'under the Apache License 2.0. See NOTICE for the source references.',
    );
    yield const LicenseEntryWithLineBreaks(
      ['FFmpegKit Flutter plugin (ffmpeg_kit_flutter_new_full)'],
      'Licensed under the LGPL 3.0. The bundled FFmpeg build contains no GPL '
      'codecs.',
    );
  });
}
