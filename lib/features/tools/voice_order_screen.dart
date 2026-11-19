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

class _VoiceOrderScreenState extends State<VoiceOrderScreen> with SingleTickerProviderStateMixin {
  String? _path;
  bool _recording = false;
  bool _sending = false;
  int _sec = 0;
  Timer? _timer;
  String? _driverId;
  List<Map<String, dynamic>> _drivers = [];
  late final AnimationController _ring;

  @override
  void initState() {
    super.initState();
    _ring = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _loadDrivers();
  }

  Future<void> _loadDrivers() async {
    try {
      final d = await FeatureService.voiceDrivers();
      if (mounted) setState(() => _drivers = d);
    } catch (_) {}
  }

  Future<void> _start() async {
    try {
      final p = await FeatureService.startVoice();
      if (!mounted) return;
      setState(() { _path = p; _recording = true; _sec = 0; });
      _ring.repeat(reverse: true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(() => _sec++); });
    } catch (e) {
      if (mounted) ToolsUi.toast(context, '$e');
    }
  }

  Future<void> _stopSend() async {
    _timer?.cancel();
    _ring.stop();
    setState(() { _recording = false; _sending = true; });
    try {
      await FeatureService.stopAndUploadVoice(_path!, _sec, driverId: _driverId);
      if (mounted) {
        ToolsUi.toast(context, _driverId == null ? 'وصلت صوتيتك للمتجر' : 'وصلت صوتيتك للمندوب مباشرة');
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
    _ring.stop();
    await FeatureService.cancelVoice(_path ?? '');
    if (mounted) setState(() { _recording = false; _path = null; _sec = 0; });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ToolsUi.scaffold(
      title: 'الطلب الصوتي',
      body: Center(child: Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
        ToolsUi.card(child: Text('تكلم بطلبك كما تتكلم مع البقال:\n"يا شباب جهزوا لي كيس رز 5 كيلو وعلبتين حليب..."', textAlign: TextAlign.center, style: ToolsUi.body)),
        const SizedBox(height: 14),
        ToolsUi.card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('وين تحب يوصل طلبك؟', style: ToolsUi.title),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(
                label: Text('استلام من المتجر', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: _driverId == null ? Colors.white : AppColors.textPrimary)),
                selected: _driverId == null,
                selectedColor: AppColors.primary,
                onSelected: (_) => setState(() => _driverId = null),
              ),
              for (final d in _drivers)
                ChoiceChip(
                  label: Text(d['name'] as String, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, color: _driverId == d['id'] ? Colors.white : AppColors.textPrimary)),
                  selected: _driverId == d['id'],
                  selectedColor: AppColors.primary,
                  onSelected: (_) => setState(() => _driverId = d['id'] as String),
                ),
            ]),
          ]),
        ),
        const SizedBox(height: 24),
        AnimatedBuilder(
          animation: _ring,
          builder: (context, child) => Container(
            width: 150 + _ring.value * 14,
            height: 150 + _ring.value * 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.08 + (_recording ? _ring.value * 0.10 : 0)),
            ),
            child: child,
          ),
          child: Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: _recording ? [AppColors.primary, AppColors.primaryDark] : [AppColors.surface, AppColors.surface], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
              shape: BoxShape.circle,
              border: Border.all(color: _recording ? Colors.transparent : AppColors.divider, width: 1.5),
              boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: _recording ? 0.35 : 0.10), blurRadius: 22, offset: const Offset(0, 8))],
            ),
            child: GestureDetector(
              onTap: _recording ? _stopSend : (_sending ? null : _start),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded, size: 40, color: _recording ? Colors.white : AppColors.primary),
                  if (_recording) ...[
                    const SizedBox(height: 4),
                    Text('$_sec ث', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        if (_sending) CircularProgressIndicator(color: AppColors.primary),
        if (_recording && !_sending)
          GestureDetector(
            onTap: _cancel,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.divider)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.delete_outline_rounded, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text('إلغاء التسجيل', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              ]),
            ),
          ),
        const SizedBox(height: 12),
        Text(_recording ? 'اضغط الدائرة مرة ثانية للإنهاء والإرسال' : 'اضغط الدائرة وابدأ الكلام', style: ToolsUi.sub),
      ]))),
    );
  }
}