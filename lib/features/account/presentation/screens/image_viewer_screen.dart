import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import '../../../../core/theme/app_theme.dart';

class ImageViewerScreen extends StatefulWidget {
  final String url;

  const ImageViewerScreen({super.key, required this.url});

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen> {
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final request = await HttpClient().getUrl(Uri.parse(widget.url));
      final response = await request.close();
      final chunks = <int>[];
      await response.forEach((chunk) => chunks.addAll(chunk));
      final bytes = Uint8List.fromList(chunks);
      final result = await ImageGallerySaver.saveImage(
        bytes,
        name: 'ghanima_${DateTime.now().millisecondsSinceEpoch}',
        quality: 100,
      );
      if (!mounted) return;
      final ok = result['isSuccess'] == true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'تم حفظ الصورة في المعرض.' : 'تعذر حفظ الصورة.',
            style: TextStyle(fontFamily: AppTextStyles.fontFamily),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل التحميل: $e', style: TextStyle(fontFamily: AppTextStyles.fontFamily))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('عرض الصورة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
        actions: [
          IconButton(
            icon: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.download_outlined, color: Colors.white),
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
      body: InteractiveViewer(
        maxScale: 5,
        child: Center(
          child: Image.network(
            widget.url,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : const Center(child: CircularProgressIndicator(color: Colors.white)),
            errorBuilder: (context, error, stack) => const Center(
              child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
            ),
          ),
        ),
      ),
    );
  }
}