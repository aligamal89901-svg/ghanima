import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/feature_service.dart';
import 'tools_theme.dart';

class VoiceOrderScreen extends StatefulWidget {
  const VoiceOrderScreen({super.key});
  @override
  State<VoiceOrderScreen> createState() => _VoiceOrderScreenState();
}

class _VoiceOrderScreenState extends State<VoiceOrderScreen> {
  String? _path;
  bool _recording = false;
  bool _sending = false;
  int _sec = 0;
  Timer? _timer;

  Future<void> _start() async {
    try {
      final p = await FeatureService.startVoice();
      if (!mounted) return;
      setState(() { _path = p; _recording = true; _sec = 0; });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(() => _sec++); });
    } catch (e) {
      if (mounted) ToolsUi.toast(context, '$e');
    }
  }

  Future<void> _stopSend() async {
    _timer?.cancel();
    setState(() { _recording = false; _sending = true; });
    try {
      await FeatureService.stopAndUploadVoice(_path!, _sec);
      if (mounted) {
        ToolsUi.toast(context, 'وصلت صوتيتك للمتجر — ستصلك الفاتورة للموافقة');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ToolsUi.toast(context, 'فشل الإرسال: $e');
      }
    }
  }

  Future<void> _cancel() async {
    _timer?.cancel();
    await FeatureService.cancelVoice(_path ?? '');
    if (mounted) setState(() { _recording = false; _path = null; _sec = 0; });
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return ToolsUi.scaffold(
      title: '🎙️ الطلب الصوتي',
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        ToolsUi.card(child: Text('تكلم بطلبك كما تتكلم مع البقال:\n"يا شباب جهزوا لي كيس رز 5 كيلو وعلبتين حليب..."', textAlign: TextAlign.center, style: ToolsUi.body)),
        const SizedBox(height: 28),
        if (_recording) Text('$_sec ث', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: AppColors.primary, fontFamily: AppTextStyles.fontFamily)),
        const SizedBox(height: 18),
        if (!_recording && !_sending)
          FloatingActionButton.large(heroTag: 'rec', backgroundColor: AppColors.secondary, onPressed: _start, child: const Icon(Icons.mic_rounded, size: 40, color: Colors.white)),
        if (_recording) Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          FloatingActionButton(heroTag: 'stop', backgroundColor: AppColors.primary, onPressed: _stopSend, child: const Icon(Icons.send_rounded, color: Colors.white)),
          const SizedBox(width: 20),
          FloatingActionButton(heroTag: 'cancel', backgroundColor: AppColors.textSecondary, onPressed: _cancel, child: const Icon(Icons.delete_rounded, color: Colors.white)),
        ]),
        if (_sending) CircularProgressIndicator(color: AppColors.primary),
        const SizedBox(height: 20),
        Text(_recording ? 'اضغط إرسال عند الانتهاء' : 'اضغط الميكروفون وابدأ الكلام', style: ToolsUi.sub),
      ]))),
    );
  }
}