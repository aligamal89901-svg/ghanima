import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../chat_controller.dart';
import '../../data/models/message_model.dart';

class ChatScreen extends StatefulWidget {
  final String deliveryId;
  final String meType;
  final String meName;

  const ChatScreen({
    super.key,
    required this.deliveryId,
    required this.meType,
    required this.meName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final ChatController _chat;
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  Timer? _poll;

  Map<String, dynamic>? _order;
  String _partnerName = '';
  String? _partnerPhoto;
  String _partnerSubtitle = '';

  @override
  void initState() {
    super.initState();
    _chat = ChatController();
    _chat.open(widget.deliveryId);
    _loadMeta();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _loadMeta());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    _scroll.dispose();
    _chat.dispose();
    super.dispose();
  }

  Future<void> _loadMeta() async {
    final delivery = _chat.delivery;
    if (delivery == null) {
      await _chat.refreshDelivery();
      if (!mounted) return;
      setState(() {});
      return;
    }
    final orderRow = await SupabaseService.fetchOrderById(delivery.orderId);
    if (widget.meType == 'customer') {
      final driverRow = await SupabaseService.fetchDriverById(delivery.driverId);
      if (!mounted) return;
      setState(() {
        _order = orderRow;
        _partnerName = (driverRow?['name'] as String?) ?? 'المندوب';
        _partnerPhoto = driverRow?['photo_url'] as String?;
        _partnerSubtitle = (driverRow?['vehicle_type'] as String?) == 'car' ? 'سيارة' : 'دراجة نارية';
      });
    } else {
      if (!mounted) return;
      setState(() {
        _order = orderRow;
        _partnerName = (orderRow?['customer_name'] as String?) ?? 'العميل';
        _partnerSubtitle = 'عميل';
      });
    }
  }

  Future<void> _send() async {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    final ok = await _chat.send(
      senderType: widget.meType,
      senderName: widget.meName,
      text: text,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فشل إرسال الرسالة، حاول مجددًا.')),
      );
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _confirmEndSession() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'إنهاء الجلسة',
          style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        content: const Text(
          'بعد الإنهاء ستُقفل المحادثة نهائيًا لهذا الطلب ولن يتمكن الطرفان من إرسال رسائل جديدة.',
          style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('تراجع', style: TextStyle(fontFamily: AppTextStyles.fontFamily, color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _chat.endSession();
            },
            child: const Text('إنهاء وتسليم', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontWeight: FontWeight.w700, color: Color(0xFFD32F2F))),
          ),
        ],
      ),
    );
  }

  String get _orderStatusLabel {
    final s = _order?['status'] as String?;
    switch (s) {
      case 'received':
        return 'تم الاستلام';
      case 'reviewing':
        return 'قيد المراجعة';
      case 'preparing':
        return 'جاري التجهيز';
      case 'ready':
        return 'جاهز للاستلام';
      case 'completed':
        return 'مكتمل';
      case 'cancelled':
        return 'ملغي';
      default:
        return '—';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.background,
                border: Border.all(color: AppColors.divider),
              ),
              child: _partnerPhoto != null && _partnerPhoto!.isNotEmpty
                  ? ClipOval(
                      child: Image.network(
                        _partnerPhoto!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(Icons.person_outline, color: AppColors.primary, size: 20),
                      ),
                    )
                  : const Icon(Icons.person_outline, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _partnerName.isEmpty ? '...' : _partnerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    _chat.ended
                        ? 'جلسة منتهية'
                        : (_chat.chatOpen ? 'المحادثة مفتوحة · $_partnerSubtitle' : 'بانتظار تجهيز الطلب · $_partnerSubtitle'),
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 11,
                      color: _chat.ended
                          ? const Color(0xFFD32F2F)
                          : (_chat.chatOpen ? const Color(0xFF2E9E63) : AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: _chat,
        builder: (context, child) {
          return Column(
            children: [
              _buildOrderCard(),
              if (_chat.ended) _buildBanner('انتهت جلسة هذه المحادثة بعد التسليم.', Icons.lock_outline, const Color(0xFFD32F2F)),
              if (!_chat.ended && !_chat.chatOpen)
                _buildBanner('تُفتح المحادثة تلقائيًا عندما يصبح الطلب جاهزًا للاستلام.', Icons.hourglass_bottom, AppColors.secondary),
              if (!_chat.ended && _chat.chatOpen && widget.meType == 'driver' && _chat.delivery?.status == 'ready')
                _buildEndSessionButton(),
              Expanded(
                child: _chat.messages.isEmpty
                    ? const Center(
                        child: Text(
                          'لا توجد رسائل بعد.',
                          style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        itemCount: _chat.messages.length,
                        itemBuilder: (context, index) {
                          if (index == _chat.messages.length - 1) _scrollToBottom();
                          return _bubble(_chat.messages[index]);
                        },
                      ),
              ),
              _buildInputBar(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOrderCard() {
    if (_order == null) return const SizedBox.shrink();
    final total = double.tryParse(_order!['total'].toString()) ?? 0;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long_outlined, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'طلب ${_order!['id']}',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'الحالة: $_orderStatusLabel',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 10,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${total.toStringAsFixed(2)} ${AppConstants.currency}',
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBanner(String text, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEndSessionButton() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: GestureDetector(
        onTap: _confirmEndSession,
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFD32F2F)),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle_outline, size: 18, color: Color(0xFFD32F2F)),
              SizedBox(width: 8),
              Text(
                'إنهاء الجلسة وتسليم الطلب',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFD32F2F),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bubble(ChatMessage m) {
    final mine = m.senderType == widget.meType;
    return Align(
      alignment: mine ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          gradient: mine
              ? const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                )
              : null,
          color: mine ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: mine ? null : Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m.text,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: mine ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              m.timeLabel,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 9,
                color: mine ? Colors.white.withValues(alpha: 0.7) : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    final enabled = _chat.chatOpen && !_chat.ended;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              enabled: enabled,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: enabled ? 'اكتب رسالتك...' : 'المحادثة غير متاحة حاليًا',
                hintStyle: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: enabled ? _send : null,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: enabled
                    ? const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                      )
                    : null,
                color: enabled ? null : AppColors.background,
                shape: BoxShape.circle,
              ),
              child: _chat.sending
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Icon(
                      Icons.send_rounded,
                      size: 20,
                      color: enabled ? Colors.white : AppColors.textSecondary,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}