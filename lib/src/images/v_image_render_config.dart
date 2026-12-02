import 'package:flutter/widgets.dart';

/// Decode sizing and presentation shared across image sources.
class VImageRenderConfig {
  const VImageRenderConfig({
    this.cacheWidth,
    this.cacheHeight,
    this.filterQuality = FilterQuality.medium,
    this.gaplessPlayback = true,
    this.fadeInDuration = const Duration(milliseconds: 300),
    this.fadeInCurve = Curves.easeOut,
  }) : assert(cacheWidth == null || cacheWidth > 0),
       assert(cacheHeight == null || cacheHeight > 0);

  /// Optional decode width in pixels, independent of the layout width.
  final int? cacheWidth;

  /// Optional decode height in pixels, independent of the layout height.
  final int? cacheHeight;

  final FilterQuality filterQuality;
  final bool gaplessPlayback;
  final Duration fadeInDuration;
  final Curve fadeInCurve;

  static const thumbnail = VImageRenderConfig(
    cacheWidth: 200,
    filterQuality: FilterQuality.low,
    fadeInDuration: Duration(milliseconds: 200),
  );

  static const fullImage = VImageRenderConfig();

  static const gallery = VImageRenderConfig(
    cacheWidth: 300,
    fadeInDuration: Duration(milliseconds: 250),
  );
}
