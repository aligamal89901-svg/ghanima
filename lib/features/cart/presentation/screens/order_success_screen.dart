import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ghanima_mascot.dart';
import '../../../../core/widgets/micro.dart';
import '../../../orders/orders_controller.dart';
import '../../../orders/data/models/order_model.dart';
import '../../../orders/presentation/screens/order_tracking_screen.dart';

class OrderSuccessScreen extends StatefulWidget {
  final OrderModel order;
  final OrdersController orders;
  final VoidCallback onBackToHome;

  const OrderSuccessScreen({
    super.key,
    required this.order,
    required this.orders,
    required this.onBackToHome,
  });

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen> with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _lottieController;
  bool _showTracking = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _controller.forward();
    _lottieController = AnimationController(vsync: this);
    _lottieController.addListener(_onLottieTick);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) BurstOverlay.show(context);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _lottieController.dispose();
    super.dispose();
  }

  void _onLottieLoaded(LottieComposition composition) {
    _lottieController.duration = composition.duration;
    if (composition.duration <= const Duration(seconds: 1)) {
      if (mounted && !_showTracking) setState(() => _showTracking = true);
    }
    _lottieController.forward(from: 0);
  }

  void _onLottieTick() {
    final duration = _lottieController.duration;
    if (duration == null || _showTracking || !mounted) return;
    final remaining = duration * (1 - _lottieController.value);
    if (remaining <= const Duration(seconds: 1)) {
      setState(() => _showTracking = true);
    }
  }

  void _openTracking() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => OrderTrackingScreen(order: widget.order, orders: widget.orders),
      ),
    );
  }

  void _goHome() {
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => _HomeGate(onHome: widget.onBackToHome)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
                  child: Lottie.asset('assets/animations/Order_success.json', width: 150, height: 150, fit: BoxFit.contain, controller: _lottieController, onLoaded: _onLottieLoaded, errorBuilder: (c, e, s) { WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted && !_showTracking) setState(() => _showTracking = true); }); return const GhanimaMascot(size: 150, mood: MascotMood.happy); }),
                ),
                const SizedBox(height: 20),
                Text('تم استلام طلبك!', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                  child: Text('رقم الطلب: ${widget.order.id}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ),
                const SizedBox(height: 14),
                AnimatedCounter(
                  value: widget.order.total,
                  decimals: 2,
                  suffix: ' ريال',
                  style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.primary),
                ),
                const SizedBox(height: 10),
                Text('سيتم تجهيز طلبك للاستلام.', textAlign: TextAlign.center, style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 14, color: AppColors.textSecondary, height: 1.6)),
                const SizedBox(height: 28),
            AnimatedOpacity(opacity: _showTracking ? 1 : 0, duration: const Duration(milliseconds: 300), child: IgnorePointer(ignoring: !_showTracking, child:
                Pressable(
                  onTap: _openTracking,
                  child: Container(
                    height: 52,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6))],
                    ),
                    alignment: Alignment.center,
                    child: const Text('تتبع الطلب', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
                )),
            const SizedBox(height: 12),
                Pressable(
                  onTap: _goHome,
                  child: Container(
                    height: 52,
                    width: double.infinity,
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.divider)),
                    alignment: Alignment.center,
                    child: Text('العودة للرئيسية', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeGate extends StatelessWidget {
  final VoidCallback onHome;
  const _HomeGate({required this.onHome});
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => onHome());
    return const Scaffold(body: SizedBox.shrink());
  }
}
