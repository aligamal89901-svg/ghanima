import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghanima/features/auth/presentation/screens/auth_screen.dart';
import 'package:ghanima/features/orders/data/models/order_model.dart';
import 'package:ghanima/features/splash/presentation/screens/placeholder_screen.dart';
import 'package:ghanima/main.dart'; import 'package:shared_preferences/shared_preferences.dart'; import 'package:supabase_flutter/supabase_flutter.dart';

void _usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(url: 'https://example.supabase.co', anonKey: 'test-anon-key');
  });
  testWidgets('Splash navigates to Auth and Google shows unavailable message',
      (tester) async {
    _usePhoneScreen(tester);
    await tester.pumpWidget(MyApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(AuthScreen), findsOneWidget);

    await tester.tap(find.text('تسجيل الدخول باستخدام Google'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(
      find.text('تسجيل الدخول عبر Google غير متوفر حاليًا. يمكنك المتابعة كضيف.'),
      findsOneWidget,
    );
  });

  testWidgets('Placeholder screen shows success message', (tester) async {
    await tester.pumpWidget(MaterialApp(home: PlaceholderScreen()));
    expect(find.text('تم تحميل التطبيق بنجاح'), findsOneWidget);
  });

  test('orderStatusLabel maps statuses to Arabic labels', () {
    expect(orderStatusLabel(OrderStatus.received), 'تم الاستلام');
    expect(orderStatusLabel(OrderStatus.reviewing), 'قيد المراجعة');
    expect(orderStatusLabel(OrderStatus.preparing), 'جاري التجهيز');
    expect(orderStatusLabel(OrderStatus.ready), 'جاهز للاستلام');
    expect(orderStatusLabel(OrderStatus.completed), 'مكتمل');
    expect(orderStatusLabel(OrderStatus.cancelled), 'ملغي');
  });
}
