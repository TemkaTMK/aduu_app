import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class HorseImage extends StatelessWidget {
  final String imageUrl;
  final File? localFile;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final VoidCallback? onBroken;
  final Color backgroundColor;
  final double iconSize;

  const HorseImage({
    super.key,
    this.imageUrl = '',
    this.localFile,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.onBroken,
    this.backgroundColor = const Color(0xFFEAE7FF),
    this.iconSize = 38,
  });

  @override
  Widget build(BuildContext context) {
    Widget child;

    if (localFile != null) {
      child = Image.file(
        localFile!,
        width: width,
        height: height,
        fit: fit,
      );
    } else if (imageUrl.trim().isNotEmpty) {
      child = CachedNetworkImage(
        imageUrl: imageUrl.trim(),
        width: width,
        height: height,
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 180),
        placeholder: (_, __) => _placeholder(),
        errorWidget: (_, __, ___) {
          if (onBroken != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) => onBroken!.call());
          }
          return _fallback();
        },
      );
    } else {
      child = _fallback();
    }

    final wrapped = Container(
      width: width,
      height: height,
      color: backgroundColor,
      child: child,
    );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: wrapped);
    }
    return wrapped;
  }

  Widget _placeholder() {
    return const Center(
      child: SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }

  Widget _fallback() {
    return Center(
      child: Icon(
        Icons.pets_rounded,
        size: iconSize,
        color: const Color(0xFF6D5DF6),
      ),
    );
  }
}
