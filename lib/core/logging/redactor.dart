class Redactor {
  const Redactor._();

  static final List<RegExp> _patterns = [
    RegExp(
      r'(password|passphrase|token|secret|stream[_-]?key|api[_-]?key)\s*[:=]\s*[^\s,;]+',
      caseSensitive: false,
    ),
    RegExp(
      r'([?&](?:key|stream|streamid|passphrase|password|token|secret|api[_-]?key|auth)=)[^&\s]+',
      caseSensitive: false,
    ),
    RegExp(
      r'((?:proxy-)?authorization|cookie)\s*[:=]\s*[^\r\n]+',
      caseSensitive: false,
    ),
    RegExp(
      r'(rtmp[s]?|rtsp|srt|smb|https?)://[^/\s@]+:[^/\s@]+@',
      caseSensitive: false,
    ),
    RegExp(r'(streamid=)[^&\s]+', caseSensitive: false),
  ];

  static String redact(String input) {
    var value = input;
    for (final pattern in _patterns) {
      value = value.replaceAllMapped(pattern, (match) {
        final text = match.group(0) ?? '';
        final separator = text.indexOf(RegExp(r'[:=]'));
        if (separator >= 0 && !text.contains('://')) {
          var end = separator + 1;
          while (end < text.length && (text[end] == ' ' || text[end] == '\t')) {
            end++;
          }
          return '${text.substring(0, end)}***';
        }
        if (text.contains('://')) {
          return text.replaceFirst(RegExp(r':[^/]*@'), ':***@');
        }
        return '***';
      });
    }
    return value;
  }
}
