import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ProductImage extends StatelessWidget {
  final String? url;
  final Color tint;
  final IconData fallbackIcon;
  final double? aspect;
  final double radius;
  final double paddingFactor;

  static final Map<String, Uint8List> _bytesCache = {};

  const ProductImage({
    super.key,
    required this.url,
    required this.tint,
    required this.fallbackIcon,
    this.aspect,
    this.radius = 14,
    this.paddingFactor = 0.08,
  });

  static Uint8List? _decode(String value) {
    final hit = _bytesCache[value];
    if (hit != null) return hit;
    try {
      final bytes = base64Decode(value);
      if (_bytesCache.length > 60) _bytesCache.clear();
      _bytesCache[value] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  Widget _raw({required BoxFit fit}) {
    final u = url;
    if (u == null || u.isEmpty) return _fallback();
    if (u.startsWith('http')) {
      return Image.network(
        u,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => _fallback(),
        loadingBuilder: (context, child, progress) => progress == null ? child : _fallback(),
      );
    }
    final bytes = _decode(u);
    if (bytes == null) return _fallback();
    return Image.memory(
      bytes,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }

  Widget _fallback() {
    return Center(child: Icon(fallbackIcon, color: AppColors.primary, size: 34));
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = url != null && url!.isNotEmpty && (url!.startsWith('http') || _decode(url!) != null);
    Widget frame = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [tint, tint.withValues(alpha: 0.45)],
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
          ),
        ),
        child: hasImage
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Transform.scale(
                    scale: 1.15,
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 0, sigmaY: 0, sigmaY: 18),
                      child: _raw(fit: BoxFit.contain),
                    ),
                  ),
                  Container(color: Colors.white,color: AppColors.surface.withValues(alpha: 0.62)),
                  Padding(
                    padding: EdgeInsets.all(paddingFactor * 100),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(radius * 0.8),
                      child: _raw(fit: BoxFit.contain),
                    ),
                  ),
                ],
              )
            : _fallback(),
      ),
    );
    if (aspect != null) frame = AspectRatio(aspectRatio: aspect!, child: frame);
    return frame;
  }
}