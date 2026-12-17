/// Escapes a `.cube` path for an FFmpeg `lut3d=file=` argument.
///
/// Used both as a plain ffmpeg `-vf` argument and inside mpv's
/// `lavfi=[...]` syntax. Checked with ffmpeg 7.1 and mpv 0.37 for colons,
/// commas and spaces: a colon needs two backslashes, a comma needs one, and a
/// space needs none. Windows separators become forward slashes first. Other
/// special characters get one backslash; that has not been tested.
String lut3dFilterPath(String path) {
  final normalized = path.replaceAll('\\', '/');
  final buffer = StringBuffer();
  for (final char in normalized.split('')) {
    switch (char) {
      case ':':
        buffer.write(r'\\:');
      case ',' || '[' || ']' || ';' || "'":
        buffer.write('\\$char');
      default:
        buffer.write(char);
    }
  }
  return buffer.toString();
}
