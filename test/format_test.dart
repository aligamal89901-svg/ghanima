import 'package:flutter_test/flutter_test.dart';
import 'package:ghanima/core/utils/format.dart';
void main() {
  test('money without decimals for integers', () {
    expect(600.toMoney(), '600');
    expect(1250.toMoney(), '1,250');
    expect(600.5.toMoney(), '600.5');
  });
  test('clean product name removes duplicate size', () {
    expect(cleanProductName('سكر 1 كجم 1 كجم'), 'سكر 1 كجم');
  });
}
