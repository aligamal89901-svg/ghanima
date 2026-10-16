import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/app_constants.dart';
import '../../../../core/theme/app_theme.dart';

class AboutAppScreen extends StatefulWidget {
  const AboutAppScreen({super.key});

  @override
  State<AboutAppScreen> createState() => _AboutAppScreenState();
}

class _AboutAppScreenState extends State<AboutAppScreen> with TickerProviderStateMixin {
  late AnimationController _bgController;
  late AnimationController _heroController;
  late AnimationController _cardsController;

  @override
  void initState() {
    super.initState();
    
    // 1. خلفية متحركة ببطء ونعومة
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    // 2. حركة طفو مستمرة للشعار
    _heroController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    // 3. حركة ظهور البطاقات المتتالية
    _cardsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    
    // بدء حركة البطاقات بعد تأخير بسيط لضمان سلاسة الدخول
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _cardsController.forward();
    });
  }

  @override
  void dispose() {
    _bgController.dispose();
    _heroController.dispose();
    _cardsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back_ios_new, color: AppColors.textPrimary, size: 18),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'عن التطبيق',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // الطبقة 1: الخلفية المتحركة (Animated Gradient Mesh)
          AnimatedBuilder(
            animation: _bgController,
            builder: (context, child) {
              return CustomPaint(
                size: Size.infinite,
                painter: _GradientMeshPainter(
                  animationValue: _bgController.value,
                  primaryColor: AppColors.primary,
                  secondaryColor: const Color(0xFF6A1B9A),
                ),
              );
            },
          ),
          
          // الطبقة 2: المحتوى الرئيسي
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 100, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildHeroSection(),
                const SizedBox(height: 40),
                _buildFeaturesGrid(),
                const SizedBox(height: 40),
                _buildFooter(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return AnimatedBuilder(
      animation: _heroController,
      builder: (context, child) {
        // معادلة جيبية لحركة طفو ناعمة للأعلى والأسفل
        final floatY = math.sin(_heroController.value * 2 * math.pi) * 10.0;
        return Transform.translate(
          offset: Offset(0, floatY),
          child: Column(
            children: [
              // الشعار بتأثير توهج (Glow)
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.primary, const Color(0xFF6A1B9A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.4),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(Icons.shopping_bag_rounded, size: 50, color: Colors.white),
                ),
              ),
              const SizedBox(height: 24),
              
              // اسم التطبيق بنص متدرج اللون (Gradient Text)
              ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  colors: [AppColors.primary, const Color(0xFF6A1B9A)],
                ).createShader(bounds),
                child: Text(
                  AppConstants.storeName,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Colors.white, // اللون هنا يتأثر بالـ ShaderMask
                  ),
                ),
              ),
              const SizedBox(height: 8),
              
              // الشعار النصي
              Text(
                AppConstants.storeTagline,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFeaturesGrid() {
    final features = [
      _FeatureData(
        icon: Icons.shopping_basket_rounded,
        title: 'سهولة الوصول',
        desc: 'تصفّح جميع منتجاتنا في مكان واحد، مصنّفة بوضوح لتصل إلى ما تحتاجه بسرعة.',
        color: AppColors.primary,
      ),
      _FeatureData(
        icon: Icons.inventory_2_rounded,
        title: 'توفر لحظي',
        desc: 'كل منتج يعرض حالته الفعلية، فلا تطلب شيئًا غير متوفر وتضيع وقتك.',
        color: const Color(0xFF2E9E63),
      ),
      _FeatureData(
        icon: Icons.local_offer_rounded,
        title: 'عروض متجددة',
        desc: 'خصومات حقيقية ومحدودة الوقت، نعلن عنها أولًا بأول لتستفيد منها قبل انتهائها.',
        color: const Color(0xFFE8833A),
      ),
      _FeatureData(
        icon: Icons.card_giftcard_rounded,
        title: 'سلال خاصة',
        desc: 'باقات موفّرة نجمعها لك في المناسبات، تحوي أفضل المنتجات بأسعار مخفضة.',
        color: const Color(0xFFC2185B),
      ),
    ];

    return Column(
      children: List.generate(features.length, (index) {
        return _buildFeatureCard(features[index], index);
      }),
    );
  }

  Widget _buildFeatureCard(_FeatureData feature, int index) {
    return AnimatedBuilder(
      animation: _cardsController,
      builder: (context, child) {
        // حساب التأخير الزمني لكل بطاقة لخلق تأثير متتالي (Staggered)
        final delay = index * 0.2;
        final start = delay.clamp(0.0, 1.0);
        final end = (delay + 0.3).clamp(0.0, 1.0);
        
        final animation = CurvedAnimation(
          parent: _cardsController,
          curve: Interval(start, end, curve: Curves.easeOutCubic),
        );
        
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.3),
              end: Offset.zero,
            ).animate(animation),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _GlassCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [feature.color, feature.color.withValues(alpha: 0.7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: feature.color.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(feature.icon, size: 28, color: Colors.white),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            feature.title,
                            style: const TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            feature.desc,
                            style: const TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 13,
                              height: 1.6,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        Container(
          height: 1,
          width: 60,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.transparent, AppColors.divider, Colors.transparent],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'صُمم بحب في حضرموت ❤️',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 12,
            color: AppColors.textSecondary.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'الإصدار ${AppConstants.appVersion}',
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _FeatureData {
  final IconData icon;
  final String title;
  final String desc;
  final Color color;

  _FeatureData({required this.icon, required this.title, required this.desc, required this.color});
}

/// بطاقة بتأثير الزجاج الضبابي (Glassmorphism)
class _GlassCard extends StatelessWidget {
  final Widget child;

  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.7), // شفافية عالية
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.4),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// رسام الخلفية المتحركة (Gradient Mesh)
class _GradientMeshPainter extends CustomPainter {
  final double animationValue;
  final Color primaryColor;
  final Color secondaryColor;

  _GradientMeshPainter({
    required this.animationValue,
    required this.primaryColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // الدائرة الأولى (تتحرك للأسفل)
    final path1 = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(
          size.width * 0.8,
          size.height * 0.2 + (animationValue * 40),
        ),
        radius: size.width * 0.6,
      ));
    
    final gradient1 = RadialGradient(
      colors: [primaryColor.withValues(alpha: 0.15), Colors.transparent],
    );
    paint.shader = gradient1.createShader(path1.getBounds());
    canvas.drawPath(path1, paint);

    // الدائرة الثانية (تتحرك للأعلى)
    final path2 = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(
          size.width * 0.2,
          size.height * 0.8 - (animationValue * 40),
        ),
        radius: size.width * 0.7,
      ));
    
    final gradient2 = RadialGradient(
      colors: [secondaryColor.withValues(alpha: 0.1), Colors.transparent],
    );
    paint.shader = gradient2.createShader(path2.getBounds());
    canvas.drawPath(path2, paint);
  }

  @override
  bool shouldRepaint(covariant _GradientMeshPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}