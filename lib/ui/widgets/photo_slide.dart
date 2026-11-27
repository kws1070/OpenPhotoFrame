import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../domain/models/photo_entry.dart';

class PhotoSlide extends StatelessWidget {
  final PhotoEntry photo;
  final Size screenSize;
  final bool blurBorders;
  final bool cropToFill;

  const PhotoSlide({
    super.key,
    required this.photo,
    required this.screenSize,
    required this.blurBorders,
    this.cropToFill = false,
  });

  static ImageProvider createOptimizedProvider(File file, Size screenSize) {
    final targetSize = (screenSize.longestSide * 1.2).toInt();
    return ResizeImage(
      FileImage(file),
      width: targetSize,
      height: targetSize,
      policy: ResizeImagePolicy.fit,
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageProvider = createOptimizedProvider(photo.file, screenSize);

    if (cropToFill) {
      // Edge-to-edge: fill the whole screen, cropping whatever overflows,
      // for both portrait and landscape photos. No borders, no blur-pad.
      return Stack(
        fit: StackFit.expand,
        children: [
          Container(color: Colors.black),
          Image(
            image: imageProvider,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
          ),
        ],
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        if (blurBorders) ...[
          Image(image: imageProvider, fit: BoxFit.cover, gaplessPlayback: true),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(color: Colors.black.withOpacity(0.4)),
          ),
        ] else
          Container(color: Colors.black),
        Positioned.fill(
          child: Image(
            image: imageProvider,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
          ),
        ),
      ],
    );
  }
}
