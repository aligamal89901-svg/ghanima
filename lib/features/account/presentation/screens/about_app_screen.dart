import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';

class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _buildTopBar(),
            const SizedBox(height: 12),
            _buildHeader(),
            const SizedBox(height: 16),
            _buildAboutAppCard(),
            const SizedBox(height: 20),
            Center(
              child: Text(
                '${AppConstants.storeName} · v${AppConstants.appVersion}',
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(0, 8, 8, 8),
      child: Row(
        children: const [
          BackButton(color: AppColors.primary),
          SizedBox(width: 4),
          Expanded(
            child: Text(
              'عن التطبيق',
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

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.shopping_bag_outlined,
            size: 64,
            color: Colors.white,
          ),
          SizedBox(height: 12),
          Text(
            'تموينات غنيمة',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'كل اللي تحتاجه، أقرب لك',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutAppCard() {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader(
            Icons.info_outline,
            'عن التطبيق',
            const [Color(0xFF6A1B9A), Color(0xFF4A148C)],
          ),
          const SizedBox(height: 14),
          const Text(
            'نحن في غنيمة نحرص على تقديم تجربة تسوّق سهلة وممتعة، مصمّمة خصيصًا لراحتك.',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              height: 1.8,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          _aboutPoint(
            icon: Icons.shopping_basket_outlined,
            color: AppColors.primary,
            title: 'سهولة الوصول للمنتجات',
            desc: 'تصفّح جميع منتجاتنا في مكان واحد، مصنّفة بوضوح لتصل إلى ما تحتاجه بسرعة.',
          ),
          const SizedBox(height: 12),
          _aboutPoint(
            icon: Icons.inventory_2_outlined,
            color: const Color(0xFF2E9E63),
            title: 'معرفة التوفر لحظة بلحظة',
            desc: 'كل منتج يعرض حالته الفعلية، فلا تطلب شيئًا غير متوفر وتضيع وقتك.',
          ),
          const SizedBox(height: 12),
          _aboutPoint(
            icon: Icons.local_offer_outlined,
            color: const Color(0xFFE8833A),
            title: 'عروض متجددة باستمرار',
            desc: 'خصومات حقيقية ومحدودة الوقت، نعلن عنها أولًا بأول لتستفيد منها قبل انتهائها.',
          ),
          const SizedBox(height: 12),
          _aboutPoint(
            icon: Icons.card_giftcard_outlined,
            color: const Color(0xFFC2185B),
            title: 'سلال خاصة من حين لآخر',
            desc: 'باقات موفّرة نجمعها لك في المناسبات، تحوي أفضل المنتجات بأسعار مخفضة.',
          ),
        ],
      ),
    );
  }

  Widget _aboutPoint({
    required IconData icon,
    required Color color,
    required String title,
    required String desc,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                desc,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 11.5,
                  height: 1.6,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card(Widget child) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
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
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}