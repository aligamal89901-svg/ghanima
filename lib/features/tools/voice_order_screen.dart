import 'dart:async';

import 'delivery_method_selector.dart';

import 'package:flutter/material.dart';

import '../../core/services/feature_service.dart';
import '../../core/theme/app_theme.dart';
import 'tools_theme.dart';

class VoiceOrderScreen extends StatefulWidget {
  const VoiceOrderScreen({super.key});
  @override
  State<VoiceOrderScreen> createState() => _VoiceOrderScreenState();
}

class _VoiceOrderScreenState extends State<VoiceOrderScreen> {
  String? _path;
  int _seconds = 0;
  Timer? _timer;
  bool _busy = false;
  String? _driverId;
  String? _recordedPath;
  int _recordedSeconds = 0;
  String? _method;
  List<Map<String, dynamic>> _drivers = [];

  @override
  void initState() {
    super.initState();
    _loadDrivers();
  }

  Future<void> _loadDrivers() async {
    try {
      final d = await FeatureService.voiceDrivers();
      if (mounted) setState(() => _drivers = d);
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_path == null) {
        final p = await FeatureService.startVoice();
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _seconds++);
        });
        if (mounted)
          setState(() {
            _path = p;
            _seconds = 0;
          });
      } else {
        _timer?.cancel();
        if (_seconds < 1) {
          await FeatureService.cancelVoice(_path!);
          if (mounted) {
            setState(() {
              _path = null;
              _busy = false;
            });
            ToolsUi.toast(context, 'أُلغي التسجيل القصير');
          }
          return;
        }
        await FeatureService.stopVoiceOnly();
        if (mounted)
          setState(() {
            _recordedPath = _path;
            _recordedSeconds = _seconds;
            _method = null;
            _path = null;
            _busy = false;
          });
        if (mounted)
          ToolsUi.toast(context, 'تم إيقاف التسجيل، اختر طريقة الإرسال');
      }
    } catch (e) {
      if (_path != null) await FeatureService.cancelVoice(_path!);
      if (mounted) {
        setState(() {
          _path = null;
        });
        ToolsUi.toast(context, 'تعذر التسجيل: $e');
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _sendRecorded() async {
    if (_recordedPath == null || _method == null) return;
    if (_method == DeliveryMethod.driver && _driverId == null) {
      ToolsUi.toast(context, 'اختر المندوب أولاً');
      return;
    }
    setState(() => _busy = true);
    final ok = await FeatureService.stopAndUploadVoice(
      _recordedPath!,
      _recordedSeconds,
      driverId: _driverId,
      method: _method!,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) {
        _recordedPath = null;
        _method = null;
        _seconds = 0;
      }
    });
    ToolsUi.toast(
      context,
      ok ? 'تم إرسال طلبك الصوتي حسب اختيارك ✓' : 'تعذّر الإرسال، حاول مجدداً',
    );
  }

  @override
  Widget build(BuildContext context) {
    final recording = _path != null;
    return ToolsUi.scaffold(
      title: 'طلب صوتي',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        children: [
          ToolsUi.card(
            child: Text(
              'سجّل طلبك بصوتك كما تكلم شخصاً: «ثلاثة كيلو رز، علبة تونة، وحليب». يصل مباشرة إلى الوجهة التي تختارها — المتجر أو مندوب محدد — ويجهزه لك.',
              style: ToolsUi.body,
            ),
          ),
          const SizedBox(height: 16),
          ToolsUi.card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('إلى من يصل صوتك؟', style: ToolsUi.title),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(
                        'المتجر',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 12,
                          color: _driverId == null
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                      ),
                      selected: _driverId == null,
                      selectedColor: AppColors.primary,
                      onSelected: (_) => setState(() => _driverId = null),
                    ),
                    for (final d in _drivers)
                      ChoiceChip(
                        label: Text(
                          d['name'] as String,
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 12,
                            color: _driverId == d['id']
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                        ),
                        selected: _driverId == d['id'],
                        selectedColor: AppColors.primary,
                        onSelected: (_) =>
                            setState(() => _driverId = d['id'] as String),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Center(
            child: GestureDetector(
              onTap: _busy ? null : _toggle,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: recording ? 132 : 116,
                height: recording ? 132 : 116,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: recording
                        ? [const Color(0xFFD32F2F), const Color(0xFFB71C1C)]
                        : [AppColors.primary, AppColors.primaryDark],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color:
                          (recording
                                  ? const Color(0xFFD32F2F)
                                  : AppColors.primary)
                              .withValues(alpha: 0.4),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      recording ? Icons.stop_rounded : Icons.mic_rounded,
                      color: Colors.white,
                      size: recording ? 44 : 38,
                    ),
                    if (recording) ...[
                      const SizedBox(height: 4),
                      Text(
                        '0:${_seconds.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              recording ? 'اضغط للإيقاف والإرسال' : 'اضغط لبدء التسجيل',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: recording
                    ? const Color(0xFFD32F2F)
                    : AppColors.textSecondary,
              ),
            ),
          ),
          if (_recordedPath != null) ...[
            const SizedBox(height: 20),
            DeliveryMethodSelector(
              value: _method,
              onChanged: (v) { setState(() { _method = v; }); },
            ),
            if (_method == DeliveryMethod.driver)
              const Text('اختر المندوب من القائمة أعلاه'),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: (_busy || _method == null) ? null : _sendRecorded,
                icon: const Icon(Icons.send_rounded),
                label: const Text('إرسال الطلب الصوتي'),
              ),
            ),
            TextButton(
              onPressed: () => setState(() {
                _recordedPath = null;
                _method = null;
                _seconds = 0;
              }),
              child: const Text('إلغاء التسجيل وإعادة المحاولة'),
            ),
          ],
        ],
      ),
    );
  }
}
