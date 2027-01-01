import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/category.dart';
import '../../data/models/offer.dart';

String toArabicDigits(String value) {
  const map = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value.split('').map((character) {
    final digit = int.tryParse(character);
    return digit == null ? character : map[digit];
  }).join();
}

class OfferCard extends StatefulWidget {
  final Offer offer;
  final Category? category;
  final VoidCallback onShopTap;

  OfferCard({
    super.key,
    required this.offer,
    required this.category,
    required this.onShopTap,
  });

  @override
  State<OfferCard> createState() => _OfferCardState();
}

class _OfferCardState extends State<OfferCard> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  (int, int, int) _remaining() {
    final difference = widget.offer.endAt.difference(_now);
    if (difference.isNegative) return (0, 0, 0);
    return (
      difference.inHours,
      difference.inMinutes % 60,
      difference.inSeconds % 60,
    );
  }

  String _two(int value) => toArabicDigits(value.toString().padLeft(2, '0'));

  bool get _hasImage =>
      widget.offer.imageUrl != null &&
      widget.offer.imageUrl!.startsWith('http');

  @override
  Widget build(BuildContext context) {
    final offer = widget.offer;
    final (hours, minutes, seconds) = _remaining();
    if (offer.isImageCard) {
      return Semantics(
        label: offer.title,
        button: true,
        child: GestureDetector(
          onTap: widget.onShopTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(36),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
              offer.imageUrl!,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [offer.colorStart, offer.colorEnd],
                  ),
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(16),
                child: Text(
                  offer.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
                ),
                // لمسة بلون الفرع فوق صورة العرض حتى لا تظهر صورة فرع بألوان الفرع الآخر.
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: AlignmentDirectional.bottomCenter,
                        end: AlignmentDirectional.topCenter,
                        colors: [
                          AppColors.primary.withValues(alpha: 0.42),
                          AppColors.primary.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.55],
                      ),
                    ),
                  ),
                ),
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(36),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [offer.colorStart, offer.colorEnd],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(
            color: offer.colorEnd.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: Stack(
          children: [
            PositionedDirectional(
              top: -26,
              end: -18,
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              bottom: -16,
              left: -8,
              child: Icon(
                widget.category?.icon ?? Icons.local_offer_outlined,
                size: 64,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _Badge(label: offer.badge),
                          SizedBox(width: 6),
                          Text(
                            '-${toArabicDigits('${offer.discountPercent}')}٪',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 4),
                      Text(
                        offer.title,
                        maxLines: 2, softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        offer.subtitle,
                        maxLines: 2, softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 10,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      SizedBox(height: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _TimeBox(value: _two(hours), label: 'س'),
                          const _Colon(),
                          _TimeBox(value: _two(minutes), label: 'د'),
                          const _Colon(),
                          _TimeBox(value: _two(seconds), label: 'ث'),
                          SizedBox(width: 8),
                          GestureDetector(
                            onTap: widget.onShopTap,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'تسوّق',
                                    style: TextStyle(
                                      fontFamily: AppTextStyles.fontFamily,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: offer.colorEnd,
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_left,
                                    size: 13,
                                    color: offer.colorEnd,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 84,
                    height: 84,
                    color: Colors.white.withValues(alpha: 0.14),
                    child: _hasImage
                        ? Image.network(
                            offer.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stack) => Icon(
                              widget.category?.icon ??
                                  Icons.local_offer_outlined,
                              color: Colors.white.withValues(alpha: 0.8),
                              size: 30,
                            ),
                          )
                        : Icon(
                            widget.category?.icon ?? Icons.local_offer_outlined,
                            color: Colors.white.withValues(alpha: 0.8),
                            size: 30,
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  const _Badge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  final String value;
  final String label;
  const _TimeBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 7,
              color: Colors.white.withValues(alpha: 0.75),
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _Colon extends StatelessWidget {
  const _Colon();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        ':',
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}
