const Map<String, String> _diacritics = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a', 'ā': 'a',
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o', 'ø': 'o', 'ō': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ū': 'u',
  'ñ': 'n', 'ç': 'c', 'ß': 'ss', 'ý': 'y', 'ÿ': 'y', 'ž': 'z', 'š': 's',
  'č': 'c', 'ř': 'r', 'ł': 'l', 'đ': 'd', 'ğ': 'g', 'ş': 's', 'ı': 'i',
};

String normalizeAnswer(String raw) {
  var s = raw.toLowerCase().trim();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    buf.write(_diacritics[ch] ?? ch);
  }
  s = buf.toString();
  s = s.replaceAll(RegExp(r"['’`]"), '');
  s = s.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  for (final article in ['the ', 'a ', 'an ']) {
    if (s.startsWith(article)) {
      s = s.substring(article.length).trim();
      break;
    }
  }
  return s;
}
