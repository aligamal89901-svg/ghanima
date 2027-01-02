import 'package:flutter_test/flutter_test.dart';
import 'package:ghanima/core/deep_link.dart';

void main() {
  setUp(DeepLink.clear);

  test('رابط المنتج يحمل المعرّف والمحل', () {
    final url = DeepLink.productUrl(id: '240120152732', branch: 2);
    expect(url, startsWith('https://aligamal89901-svg.github.io/ghanima/?p='));
    expect(url, contains('b=2'));
    expect(DeepLink.capture(Uri.parse(url)), isTrue);
    expect(DeepLink.productId, '240120152732');
    expect(DeepLink.branchId, 2);
  });

  test('شكل المسار /product/<id> يشتغل أيضاً', () {
    final ok = DeepLink.capture(
      Uri.parse('https://aligamal89901-svg.github.io/ghanima/product/abc123'),
    );
    expect(ok, isTrue);
    expect(DeepLink.productId, 'abc123');
    expect(DeepLink.branchId, isNull);
  });

  test('رابط بدون منتج لا يفتح شي', () {
    expect(DeepLink.capture(Uri.parse('https://example.com/?utm=1')), isFalse);
    expect(DeepLink.hasProduct, isFalse);
  });
}
