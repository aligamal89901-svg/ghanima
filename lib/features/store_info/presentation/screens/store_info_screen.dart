import 'package:flutter/material.dart';

import '../../../../core/branch_service.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/supabase_service.dart';
import '../../data/models/store_info.dart';

class StoreInfoScreen extends StatefulWidget {
  StoreInfoScreen({super.key});

  @override
  State<StoreInfoScreen> createState() => _StoreInfoScreenState();
}

class _StoreInfoScreenState extends State<StoreInfoScreen> {
  late Future<StoreInfo?> _infoFuture;

  @override
  void initState() {
    super.initState();
    _infoFuture = SupabaseService.fetchStoreInfo();
  }

  /// رقم للعرض بدون رمز الدولة (967) — بأمان لو كان الرقم قصيراً أو فارغاً.
  static String _shortPhone(String p) => p.length > 3 ? p.substring(3) : p;

  Future<void> _openUrl(Uri uri) async {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<StoreInfo?>(
          future: _infoFuture,
          builder: (context, snapshot) {
            final info = snapshot.data ?? StoreInfo.current;

            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator());
            }

            return Stack(
              children: [
                Positioned(
                  top: -70,
                  right: -50,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  bottom: -60,
                  left: -40,
                  child: Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.07),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                ListView(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _buildTopBar(),
                    SizedBox(height: 12),
                    _buildHero(info),
                    SizedBox(height: 16),
                    _buildLocationCard(info),
                    SizedBox(height: 16),
                    _buildHoursCard(info),
                    SizedBox(height: 16),
                    _buildContactCard(info),
                    SizedBox(height: 20),
                    Center(
                      child: Text(
                        '${AppConstants.storeName} · v${AppConstants.appVersion}',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(0, 8, 8, 8),
      child: Row(
        children: [
          BackButton(color: AppColors.primary),
          SizedBox(width: 4),
          Expanded(
            child: Text(
              'معلومات المتجر',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(StoreInfo info) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Image.asset(
            BranchService.selected.logoUrl,
            width: double.infinity,
            fit: BoxFit
                .contain, // تم إزالة height: 180 لتظهر الصورة كاملة بدون قص
          ),
        ),
        Transform.translate(
          offset: Offset(0, -20),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    info.name,
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    info.tagline,
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _TagChip(label: 'مواد غذائية'),
                      SizedBox(width: 8),
                      _TagChip(label: 'كماليات'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(Widget child) {
    return Container(
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _cardHeader(IconData icon, String title, List<Color> gradient) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradient,
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
        SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildLocationCard(StoreInfo info) {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(Icons.location_on_outlined, 'موقعنا', [
            AppColors.primary,
            AppColors.primaryDark,
          ]),
          SizedBox(height: 14),
          if (info.address.trim().isNotEmpty) ...[
            Text(
              info.address,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                height: 1.7,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 14),
          ],
          if (info.mapUrl.trim().isNotEmpty)
            GestureDetector(
              onTap: () => _openUrl(Uri.parse(info.mapUrl)),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.map_outlined, size: 18, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'افتح الخريطة',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHoursCard(StoreInfo info) {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(Icons.access_time_filled, 'أوقات العمل', const [
            Color(0xFFE8833A),
            Color(0xFFC2571B),
          ]),
          SizedBox(height: 14),
          if (info.shifts.isEmpty)
            _emptyLine('لم تُضف أوقات العمل لهذا الفرع بعد.')
          else ...[
            for (int i = 0; i < info.shifts.length; i++) ...[
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.schedule,
                        size: 18,
                        color: AppColors.secondary,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            info.shifts[i].label,
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '${info.shifts[i].openTime} — ${info.shifts[i].closeTime}',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (i < info.shifts.length - 1) SizedBox(height: 10),
            ],
          ],
          SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.secondary.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: AppColors.secondary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    info.politeNote,
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard(StoreInfo info) {
    // نعرض فقط الفترات التي لها رقم فعلي، حتى لا يظهر صف بلا رقم.
    final shifts = info.shifts.where((s) => s.phone.trim().isNotEmpty).toList();
    final hasShopPhone = info.shopPhone.trim().isNotEmpty;
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(Icons.call_outlined, 'تواصل معنا', const [
            Color(0xFF2E9E63),
            Color(0xFF1E6E42),
          ]),
          SizedBox(height: 14),
          if (shifts.isEmpty && !hasShopPhone)
            _emptyLine('لم تُضف أرقام التواصل لهذا الفرع بعد.')
          else ...[
            for (int i = 0; i < shifts.length; i++) ...[
              _buildShiftContact(shifts[i]),
              if (i < shifts.length - 1) SizedBox(height: 10),
            ],
            if (hasShopPhone) ...[
              if (shifts.isNotEmpty) SizedBox(height: 10),
              _buildShopContact(info.shopPhone),
            ],
          ],
        ],
      ),
    );
  }

  /// سطر هادئ يوضح أن بيانات هذا الفرع لم تُضف بعد (بدل بيانات فرع آخر).
  Widget _emptyLine(String text) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildShiftContact(StoreShift shift) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  shift.label,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                _shortPhone(shift.phone),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          Row(
            children: [
              if (shift.phone.trim().isNotEmpty)
                Expanded(
                  child: _ActionButton(
                    label: 'اتصال',
                    icon: Icons.call,
                    gradient: [AppColors.primary, AppColors.primaryDark],
                    onTap: () => _openUrl(Uri.parse('tel:+${shift.phone}')),
                  ),
                ),
              if (shift.phone.trim().isNotEmpty &&
                  (shift.whatsapp ?? '').trim().isNotEmpty)
                SizedBox(width: 8),
              if ((shift.whatsapp ?? '').trim().isNotEmpty)
                Expanded(
                  child: _ActionButton(
                    label: 'واتساب',
                    icon: Icons.chat_bubble_outline,
                    gradient: const [Color(0xFF25D366), Color(0xFF1DA851)],
                    onTap: () =>
                        _openUrl(Uri.parse('https://wa.me/${shift.whatsapp}')),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShopContact(String phone) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'رقم المحل (اتصال فقط)',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                phone.length > 3 ? phone.substring(3) : phone,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          _ActionButton(
            label: 'اتصل بالمحل',
            icon: Icons.call,
            gradient: [AppColors.primary, AppColors.primaryDark],
            onTap: () => _openUrl(Uri.parse('tel:+$phone')),
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;

  const _TagChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<Color> gradient;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
