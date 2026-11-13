import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/supabase_service.dart';
import 'data/models/delivery_model.dart';
import 'data/models/message_model.dart';

class ChatController extends ChangeNotifier {
  final SupabaseClient _client = SupabaseService.client;
  String? _deliveryId;
  Delivery? _delivery;
  final List<ChatMessage> _messages = [];
  RealtimeChannel? _msgChannel;
  RealtimeChannel? _delChannel;
  Timer? _pollTimer;
  bool _sending = false;

  Delivery? get delivery => _delivery;
  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get sending => _sending;
  bool get chatOpen => _delivery?.chatEnabled ?? false;
  bool get ended => _delivery?.ended ?? false;

  Future<void> open(String deliveryId) async {
    _deliveryId = deliveryId;
    await refreshDelivery();
    _messages.clear();
    final rows = await SupabaseService.fetchMessages(deliveryId);
    _messages.addAll(rows.map((r) => ChatMessage.fromRow(r)));
    notifyListeners();
    _subscribe(deliveryId);
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) => _pollRefresh());
  }

  Future<void> _pollRefresh() async {
    if (_deliveryId == null) return;
    try {
      final rows = await SupabaseService.fetchMessages(_deliveryId!);
      final fresh = rows.map((r) => ChatMessage.fromRow(r)).toList();
      bool changed = fresh.length != _messages.length;
      if (!changed) {
        for (int i = 0; i < fresh.length; i++) {
          if (fresh[i].id != _messages[i].id) {
            changed = true;
            break;
          }
        }
      }
      if (changed) {
        _messages.clear();
        _messages.addAll(fresh);
        notifyListeners();
      }
      final dRow = await SupabaseService.fetchDeliveryById(_deliveryId!);
      if (dRow != null) {
        final d = Delivery.fromRow(dRow);
        if (_delivery == null || d.chatEnabled != _delivery!.chatEnabled || d.status != _delivery!.status) {
          _delivery = d;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> refreshDelivery() async {
    if (_deliveryId == null) return;
    final row = await SupabaseService.fetchDeliveryById(_deliveryId!);
    if (row != null) {
      _delivery = Delivery.fromRow(row);
      notifyListeners();
    }
  }

  void _subscribe(String deliveryId) {
    _msgChannel = _client
        .channel('messages_$deliveryId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'delivery_id', value: deliveryId),
          callback: (payload) {
            final msg = ChatMessage.fromRow(payload.newRecord);
            if (!_messages.any((m) => m.id == msg.id)) {
              _messages.add(msg);
              notifyListeners();
            }
          },
        )
        .subscribe();

    _delChannel = _client
        .channel('delivery_$deliveryId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'deliveries',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: deliveryId),
          callback: (payload) {
            _delivery = Delivery.fromRow(payload.newRecord);
            notifyListeners();
          },
        )
        .subscribe();
  }

  Future<bool> send({required String senderType, required String senderName, required String text}) async {
    if (_delivery == null || !chatOpen || text.trim().isEmpty) return false;
    _sending = true;
    notifyListeners();
    try {
      await SupabaseService.sendMessage(
        deliveryId: _delivery!.id,
        senderType: senderType,
        senderName: senderName,
        message: text.trim(),
      );
      _messages.clear();
      final rows = await SupabaseService.fetchMessages(_delivery!.id);
      _messages.addAll(rows.map((r) => ChatMessage.fromRow(r)));
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Send message error: $e');
      return false;
    } finally {
      _sending = false;
      notifyListeners();
    }
  }

  Future<void> endSession() async {
    if (_delivery == null) return;
    await SupabaseService.endDeliverySession(_delivery!.id);
    await refreshDelivery();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    if (_msgChannel != null) _client.removeChannel(_msgChannel!);
    if (_delChannel != null) _client.removeChannel(_delChannel!);
    super.dispose();
  }
}