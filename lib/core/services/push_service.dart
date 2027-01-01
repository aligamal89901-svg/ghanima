import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_service.dart';
import '../branch_service.dart';

class PushService {
  static Future<String> deviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('push_device_id');
    if (id == null) {
      id = 'c_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecond}';
      await prefs.setString('push_device_id', id);
    }
    return id;
  }

  static Future<void> register({
    required String app,
    required String role,
    String? driverId,
  }) async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      final id = await deviceId();
      await SupabaseService.client.from('push_devices').upsert(
        {
          'device_id': id,
          'app': app,
          'role': role,
          'driver_id': driverId,
          'token': token,
          'branch_id': BranchService.selectedId,
          'updated_at': DateTime.now().toIso8601String(),
        },
        onConflict: 'device_id',
      );
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        await SupabaseService.client.from('push_devices').update({
          'token': newToken,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('device_id', id);
      });
    } catch (_) {}
  }

  static Future<void> attachCustomerDevice(String orderId) async {
    try {
      final id = await deviceId();
      await SupabaseService.client
          .from('orders')
          .update({'customer_device_id': id})
          .eq('id', orderId);
    } catch (_) {}
  }
}