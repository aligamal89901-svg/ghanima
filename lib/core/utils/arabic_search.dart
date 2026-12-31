String normalizeArabic(String s) {
  var t = s.toLowerCase();
  t = t.replaceAll(RegExp(r'[\u064B-\u0652\u0670]'), '');
  t = t.replaceAll('أ', 'ا').replaceAll('إ', 'ا').replaceAll('آ', 'ا');
  t = t.replaceAll('ة', 'ه').replaceAll('ى', 'ي').replaceAll('ؤ', 'و').replaceAll('ئ', 'ي');
  t = t.replaceAll(RegExp(r'[^\u0600-\u06FFa-z0-9]'), '');
  return t;
}
bool arabicMatches(String haystack, String query) {
  final h = normalizeArabic(haystack);
  final words = query.split(RegExp(r'\s+')).map(normalizeArabic).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return true;
  // Any significant word matches (colloquial queries), exact phrase first.
  if (h.contains(normalizeArabic(query))) return true;
  return words.any((w) => h.contains(w));
}
