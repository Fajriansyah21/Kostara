import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/penghuni_provider.dart';

class PrivateImage extends StatefulWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius borderRadius;
  final String? label;
  final bool enablePreview;

  const PrivateImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.label,
    this.enablePreview = true,
  });

  @override
  State<PrivateImage> createState() => _PrivateImageState();
}

class _PrivateImageState extends State<PrivateImage> {
  Future<Uint8List>? _imageFuture;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(covariant PrivateImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _loadImage();
    }
  }

  void _loadImage() {
    final url = widget.url;
    if (url == null || url.trim().isEmpty) {
      _imageFuture = null;
      return;
    }
    _imageFuture = context.read<PenghuniProvider>().fetchPrivateBytes(url);
  }

  void _retry() {
    if (!mounted) return;
    setState(_loadImage);
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.url;
    if (url == null || url.trim().isEmpty) {
      return _buildFrame(
        _buildPlaceholder(),
      );
    }

    final imageFuture = _imageFuture;
    if (imageFuture == null) {
      return _buildFrame(_buildPlaceholder());
    }

    return FutureBuilder<Uint8List>(
      future: imageFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildFrame(
            const Center(
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return _buildFrame(
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.broken_image_outlined, size: 24),
                const SizedBox(height: 6),
                const Text('Foto gagal dimuat', textAlign: TextAlign.center),
                TextButton(onPressed: _retry, child: const Text('Coba Lagi')),
              ],
            ),
          );
        }

        final bytes = snapshot.data!;
        final image = ClipRRect(
          borderRadius: widget.borderRadius,
          child: Image.memory(
            bytes,
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
            gaplessPlayback: true,
          ),
        );

        if (!widget.enablePreview) return image;
        return GestureDetector(
          onTap: () => _showPreview(bytes),
          child: image,
        );
      },
    );
  }

  Widget _buildFrame(Widget child) {
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: Container(
        width: widget.width,
        height: widget.height,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        alignment: Alignment.center,
        child: child,
      ),
    );
  }

  Widget _buildPlaceholder() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.image_not_supported_outlined, size: 24),
        SizedBox(height: 6),
        Text('Belum ada foto', textAlign: TextAlign.center),
      ],
    );
  }

  Future<void> _showPreview(Uint8List bytes) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text(widget.label ?? 'Pratinjau foto'),
            actions: [
              IconButton(
                tooltip: 'Tutup',
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 5,
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}
