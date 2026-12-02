import 'package:flutter/widgets.dart';

import '../v_platform_file.dart';
import 'v_image_render_config.dart';
import 'v_platform_image_builder.dart';
import 'v_resolved_image_url.dart';

/// Displays a profile image or initials in a circle or rounded square.
///
/// The fallback is visible without a [source], while it loads, and if it
/// fails. Image loading and cache behavior come from [VPlatformImageBuilder].
class VPlatformAvatarImage extends StatelessWidget {
  const VPlatformAvatarImage({
    super.key,
    this.source,
    this.name,
    this.initials,
    this.size = 40,
    this.borderRadius,
    this.backgroundColor = const Color(0xFFE8EDF2),
    this.initialsStyle,
    this.fallback,
    this.semanticLabel,
    this.excludeFromSemantics = false,
    this.fit = BoxFit.cover,
    this.config = VImageRenderConfig.thumbnail,
    this.cacheNetworkImages = true,
    this.resolveProtected = true,
    this.protectedResolver,
    this.headers,
    this.isProtected = false,
    this.cacheKey,
    this.cacheNamespace,
    this.cacheProtectedImages = false,
  }) : assert(size > 0 && size < double.infinity);

  final VPlatformFile? source;

  /// Provides the default accessibility label and initials.
  final String? name;

  /// Overrides the initials derived from [name].
  final String? initials;

  final double size;

  /// Defaults to a circle. Supply a radius to create a rounded square.
  final BorderRadiusGeometry? borderRadius;

  final Color backgroundColor;
  final TextStyle? initialsStyle;

  /// Replaces the default initials throughout the avatar's loading lifecycle.
  final Widget? fallback;

  final String? semanticLabel;
  final bool excludeFromSemantics;
  final BoxFit fit;
  final VImageRenderConfig config;
  final bool cacheNetworkImages;
  final bool resolveProtected;
  final VProtectedImageResolver? protectedResolver;
  final Map<String, String>? headers;
  final bool isProtected;
  final String? cacheKey;
  final String? cacheNamespace;
  final bool cacheProtectedImages;

  static final _wordSeparator = RegExp(r'\s+', unicode: true);

  String _displayInitials() {
    final override = initials;
    if (override != null) return override.trim();
    final fullName = name?.trim();
    if (fullName == null || fullName.isEmpty) return '';

    final words = fullName.split(_wordSeparator);
    final first = words.first.characters.first;
    final last = words.length > 1 ? words.last.characters.first : '';
    return '$first$last'.toUpperCase();
  }

  Widget _buildFallback(BuildContext context) {
    final customFallback = fallback;
    if (customFallback != null) return Center(child: customFallback);

    final label = _displayInitials();
    if (label.isEmpty) return const SizedBox.expand();

    return Padding(
      padding: EdgeInsets.all(size * 0.15),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
          style: TextStyle(
            fontSize: size * 0.4,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF263746),
          ).merge(initialsStyle),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = source;
    final content = SizedBox.square(
      dimension: size,
      child: ColoredBox(
        color: backgroundColor,
        child: image == null
            ? _buildFallback(context)
            : VPlatformImageBuilder(
                source: image,
                width: size,
                height: size,
                fit: fit,
                config: config,
                excludeFromSemantics: true,
                placeholder: _buildFallback,
                errorBuilder: (context, error, stackTrace) =>
                    _buildFallback(context),
                cacheNetworkImages: cacheNetworkImages,
                resolveProtected: resolveProtected,
                protectedResolver: protectedResolver,
                headers: headers,
                isProtected: isProtected,
                cacheKey: cacheKey,
                cacheNamespace: cacheNamespace,
                cacheProtectedImages: cacheProtectedImages,
              ),
      ),
    );
    final radius = borderRadius;
    final avatar = radius == null
        ? ClipOval(child: content)
        : ClipRRect(borderRadius: radius, child: content);
    if (excludeFromSemantics) return ExcludeSemantics(child: avatar);

    final fullName = name?.trim().replaceAll(_wordSeparator, ' ') ?? '';
    return Semantics(
      image: true,
      label: semanticLabel ?? (fullName.isEmpty ? null : fullName),
      excludeSemantics: true,
      child: avatar,
    );
  }
}
