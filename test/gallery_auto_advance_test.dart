import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghanima/features/cart/cart_controller.dart';
import 'package:ghanima/features/favorites/favorite_controller.dart';
import 'package:ghanima/features/home/data/models/category.dart';
import 'package:ghanima/features/home/data/models/product.dart';
import 'package:ghanima/features/home/presentation/screens/product_details_screen.dart';

/// صورة PNG صغيرة base64 حتى لا يحتاج الاختبار شبكة.
const String _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8AAAwAB/wD/6Bb3AAAAAElFTkSuQmCC';

Widget _screen(Product product) {
  return MaterialApp(
    home: ProductDetailsScreen(
      product: product,
      category: Category(
        id: product.categoryId,
        name: 'عناية شخصية',
        icon: Icons.spa,
        color: const Color(0xFFC2185B),
      ),
      cart: CartController(),
      favorites: FavoriteController(),
    ),
  );
}

Future<void> _loadFonts() async {
  final loader = FontLoader('IBM Plex Sans Arabic');
  for (final name in const [
    'Regular',
    'Medium',
    'SemiBold',
    'Bold',
  ]) {
    final file = File('assets/fonts/IBMPlexSansArabic-$name.ttf');
    final bytes = await file.readAsBytes();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('التمرير التلقائي يتنقل بين الصور ولا يهبط على صفحة الفيديو',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final product = Product(
      id: 'p-test',
      name: 'منتج تجريبي',
      price: 2400,
      unit: '200 مل',
      categoryId: 'c1',
      description: 'وصف تجريبي',
      imageUrl: _png,
      images: const [_png, _png],
      videos: const ['https://example.com/v.mp4'],
    );

    await tester.pumpWidget(_screen(product));
    await tester.pump(const Duration(milliseconds: 700));

    // 3 صور + فيديو واحد = أربع صفحات، نبدأ على الأولى.
    expect(find.text('1 / 4'), findsOneWidget);

    Future<void> waitAutoAdvance() async {
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 600));
    }

    await waitAutoAdvance();
    expect(find.text('2 / 4'), findsOneWidget);

    await waitAutoAdvance();
    expect(find.text('3 / 4'), findsOneWidget);

    // بعد الصورة الثالثة يرجع للأولى، ولا ينتقل إلى صفحة الفيديو (4 / 4).
    await waitAutoAdvance();
    expect(find.text('1 / 4'), findsOneWidget);
    expect(find.text('4 / 4'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('الفيديو يوصل له بالسحب اليدوي فقط', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final product = Product(
      id: 'p-test-2',
      name: 'منتج تجريبي',
      price: 2400,
      unit: '200 مل',
      categoryId: 'c1',
      description: 'وصف تجريبي',
      imageUrl: _png,
      images: const [_png, _png],
      videos: const ['https://example.com/v.mp4'],
    );

    await tester.pumpWidget(_screen(product));
    await tester.pump(const Duration(milliseconds: 700));

    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(PageView), const Offset(-380, 0));
      await tester.pump(const Duration(milliseconds: 600));
    }

    expect(find.text('4 / 4'), findsOneWidget);
    // صفحة الفيديو فيها زر تشغيل وملصق «فيديو»، وما فيهاش صفحة منفصلة.
    expect(find.text('فيديو'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
