/// فهم نية «أضف للسلة» من رسالة عربية — منطق خالص بلا اعتماد على Flutter،
/// حتى يمكن اختباره مباشرة بـ dart run.
class AiIntent {
  /// تطبيع النص العربي: تشكيل وتطويل وأشكال الألف/التاء/الياء والترقيم.
  static String norm(String s) {
    var t = s.toLowerCase();
    t = t.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
    t = t
        .replaceAll(RegExp('[أإآٱ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');
    t = t.replaceAll(RegExp(r'[^\w\u0621-\u064A\s]'), ' ');
    t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t;
  }

  /// كلمات الأمر وكلمات السلة — تُستثنى من مطابقة أسماء المنتجات.
  static const Set<String> stop = {
    'حط',
    'حطي',
    'حطو',
    'حطوا',
    'حطوه',
    'حطه',
    'حطها',
    'حطهم',
    'حطهن',
    'اضف',
    'اضيف',
    'اضافه',
    'ضيف',
    'ضيفي',
    'ضيفه',
    'ضيفها',
    'ضيفهم',
    'ضيفهن',
    'زيد',
    'زيدي',
    'زود',
    'زوده',
    'زودها',
    'زيدهن',
    'زيدهم',
    'ابغى',
    'ابغي',
    'ابي',
    'ابا',
    'اريد',
    'ودي',
    'بدي',
    'ابغاه',
    'ابغاها',
    'ابغاهم',
    'ابغاهن',
    'محتاج',
    'محتاجه',
    'لو',
    'سمحت',
    'تكفى',
    'الله',
    'يعطيك',
    'العافيه',
    'من',
    'في',
    'على',
    'ع',
    'و',
    'او',
    'ثم',
    'مع',
    'عن',
    'الى',
    'الي',
    'لي',
    'لك',
    'لكم',
    'عندك',
    'عندكم',
    'الحين',
    'الان',
    'بعد',
    'برضو',
    'بس',
    'طيب',
    'تمام',
    'اوكيه',
    'اوكي',
    'ياريت',
    'ياليت',
    'فضلك',
    'السله',
    'سله',
    'بالسله',
    'للسله',
    'عالسله',
    'عليها',
    'العربه',
    'عربه',
    'بالعربه',
    'للعربه',
    'الطلب',
    'طلبي',
    'هذا',
    'هذي',
    'هذه',
    'ذا',
    'ذي',
    'هذولا',
    'كلها',
    'كلهم',
    'كله',
    'كلهن',
    'الاثنين',
    'ثنين',
    'الثلاثه',
    'الاثنتين',
  };

  static const Set<String> _addVerbs = {
    'حط',
    'حطي',
    'حطو',
    'حطوا',
    'حطوه',
    'حطه',
    'حطها',
    'حطهم',
    'حطهن',
    'اضف',
    'اضيف',
    'ضيف',
    'ضيفي',
    'ضيفه',
    'ضيفها',
    'ضيفهم',
    'ضيفهن',
    'زيد',
    'زيدي',
    'زود',
    'زوده',
    'زودها',
    'زيدهن',
    'زيدهم',
  };

  static const Set<String> _cartWords = {
    'السله',
    'سله',
    'بالسله',
    'للسله',
    'عالسله',
    'العربه',
    'عربه',
    'بالعربه',
    'للعربه',
  };

  static const Set<String> _pluralRef = {
    'حطهن',
    'حطهم',
    'ضيفهن',
    'ضيفهم',
    'كلهن',
    'كلهم',
    'كلها',
    'الاثنين',
    'ثنين',
    'الثلاثه',
    'هذولا',
  };

  static const List<String> _negations = [
    'لا تحط',
    'لا تضيف',
    'لا تضف',
    'ما ابي',
    'ما ابغى',
    'مو ابغى',
    'بدون',
    'الغ',
    'امسح',
    'شيل من السله',
    'لا تزيد',
  ];

  /// هل الرسالة تطلب إضافة منتج/منتجات للسلة؟
  static bool wantsAddToCart(String message) {
    final t = norm(message);
    if (t.isEmpty) return false;
    for (final n in _negations) {
      if (t.contains(n)) return false;
    }
    final words = t.split(' ').toSet();
    if (!words.any(_addVerbs.contains)) return false;
    final hasCart =
        words.any(_cartWords.contains) ||
        t.contains('في السله') ||
        t.contains('على السله') ||
        t.contains('ع السله') ||
        t.contains('لي ');
    if (hasCart) return true;
    // أمر مباشر بضمير الغائب يُفهم حتى بدون كلمة السلة.
    return words.any(_pluralRef.contains) ||
        words.contains('حطه') ||
        words.contains('حطها') ||
        words.contains('ضيفه') ||
        words.contains('ضيفها');
  }

  static bool isPluralRef(String message) {
    final words = norm(message).split(' ').toSet();
    return words.any(_pluralRef.contains);
  }

  /// كلمات الرسالة التي تصلح لمطابقة أسماء المنتجات.
  static List<String> keywords(String message) {
    final out = <String>[];
    for (final w in norm(message).split(' ')) {
      if (w.length < 2 || stop.contains(w) || out.contains(w)) continue;
      out.add(w);
    }
    return out;
  }

  /// كم يطابق اسم المنتج كلمات الرسالة.
  static int scoreName(String name, List<String> kws) {
    if (kws.isEmpty) return 0;
    final n = norm(name);
    var score = 0;
    for (final k0 in kws) {
      // «وكريم» تُطابق «كريم»: نجرّب الكلمة ومعها واو العطف.
      final variants = <String>[k0];
      if (k0.startsWith('و') && k0.length >= 4) variants.add(k0.substring(1));
      var best = 0;
      for (final k in variants) {
        if (k.length < 3) continue;
        var s = 0;
        if (n.contains(k)) {
          s = k.length >= 4 ? 3 : 2;
        } else if (k.length >= 5 && n.contains(k.substring(0, k.length - 1))) {
          s = 1;
        }
        if (s > best) best = s;
      }
      score += best;
    }
    return score;
  }

  /// اختيار البطاقات التي يقصدها العميل: الأفضل مطابقة، أو كل المطابقات
  /// عند إشارة الجمع («حطهن»)، أو الأقرب فقط عند غياب أي مطابقة.
  static List<int> pickIndices(
    List<String> names,
    String message, {
    int max = 3,
  }) {
    if (names.isEmpty) return const [];
    final kws = keywords(message);
    final plural = isPluralRef(message);
    final scored = List.generate(
      names.length,
      (i) => MapEntry(i, scoreName(names[i], kws)),
    )..sort((a, b) => b.value.compareTo(a.value));
    final best = scored.first.value;
    final out = <int>[];
    if (best > 0) {
      for (final e in scored) {
        if (plural ? e.value > 0 : e.value == best) out.add(e.key);
        if (out.length >= max) break;
      }
    } else if (plural) {
      out.addAll(scored.take(2).map((e) => e.key));
    } else {
      out.add(scored.first.key);
    }
    return out;
  }
}
