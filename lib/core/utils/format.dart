import '../../core/utils/format.dart';
/// تنسيق موحد للأموال والأرقام وأسماء المنتجات.
extension MoneyFormat on num {
  String toMoney() {
    final v = toDouble();
    final neg = v < 0;
    final abs = v.abs();
    String s;
    if (abs == abs.roundToDouble()) {
      s = abs.round().toString();
    } else {
      s = abs.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    final parts = s.split('.');
    final intPart = parts[0];
    final buf = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
      buf.write(intPart[i]);
    }
    final out = parts.length > 1 ? '${buf.toString()}.${parts[1]}' : buf.toString();
    return neg ? '-$out' : out;
  }
  String toRiyal() => '${toMoney()} ريال';
}
String formatMoney(num v) => v.toMoney();
String formatRiyal(num v) => v.toRiyal();
/// يزيل تكرار المقاس من اسم المنتج عند عرضه مع مقاس منفصل.
String cleanProductName(String name, [String? size]) {
  var n = name.trim().replaceAll(RegExp(r'\s+'), ' ');
  final sizes = <String>{};
  if (size != null && size.trim().isNotEmpty) sizes.add(size.trim());
  for (final m in RegExp(r'(\d+(?:\.\d+)?\s*(?:كجم|كيلو|جرام|غ|جم|لتر|مل|حبة|قطعة|علبة|كيس|kg|g|ml|l))', caseSensitive: false).allMatches(n)) {
    sizes.add(m.group(0)!);
  }
  for (final s in sizes) {
    final esc = RegExp.escape(s).replaceAll(' ', r'\s*');
    var count = 0;
    n = n.replaceAllMapped(RegExp(esc, caseSensitive: false), (m) {
      count++;
      return count == 1 ? m.group(0)! : '';
    });
  }
  n = n.replaceAll(RegExp(r'\(\s*\)'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
  n = n.replaceAll(RegExp(r'[\-–—/]+\s*$'), '').trim();
  return n.isEmpty ? name.trim() : n;
}
