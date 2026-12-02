import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../v_platform_file.dart';
import 'v_image_render_config.dart';
import 'v_platform_image_cache.dart';
import 'v_platform_image_provider_resolver.dart';
import 'v_resolved_image_url.dart';
import 'v_scoped_network_image_provider.dart';

/// Displays a platform file using its bytes, asset, native path, or URL.
///
/// An explicit [imageProvider] takes precedence over [source] and the URL
/// options. When both error builders are supplied, [retryBuilder] is used.
class VPlatformImageBuilder extends StatefulWidget {
  const VPlatformImageBuilder({
    super.key,
    required this.source,
    this.frameBuilder,
    this.semanticLabel,
    this.excludeFromSemantics = false,
    this.resolveProtected = true,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.config = const VImageRenderConfig(),
    this.cacheNetworkImages = true,
    this.placeholder,
    this.loadingBuilder,
    this.errorBuilder,
    this.retryBuilder,
    this.imageBuilder,
    this.imageProvider,
    this.protectedResolver,
    this.headers,
    this.isProtected = false,
    this.cacheKey,
    this.cacheNamespace,
    this.cacheProtectedImages = false,
  });

  final VPlatformFile source;
  final ImageFrameBuilder? frameBuilder;
  final String? semanticLabel;
  final bool excludeFromSemantics;
  final BoxFit? fit;
  final AlignmentGeometry alignment;
  final double? width;
  final double? height;
  final VImageRenderConfig config;
  final WidgetBuilder? placeholder;
  final ImageLoadingBuilder? loadingBuilder;
  final ImageErrorWidgetBuilder? errorBuilder;

  /// Builds the error UI with a callback that reloads the current image.
  final Widget Function(BuildContext, VoidCallback)? retryBuilder;

  /// Builds the image's presentation once its provider has decoded a frame.
  final Widget Function(BuildContext, ImageProvider<Object>)? imageBuilder;

  final ImageProvider<Object>? imageProvider;

  /// Whether a network request can use [protectedResolver].
  final bool resolveProtected;

  final VProtectedImageResolver? protectedResolver;
  final Map<String, String>? headers;

  /// Marks URLs that need private caching even without a signed query.
  final bool isProtected;

  /// Enables persistent caching on platforms that provide it.
  final bool cacheNetworkImages;

  /// Overrides the stable URL key for a specific object version or rendition.
  final String? cacheKey;

  /// A caller-owned, non-secret account or session identifier for caching.
  final String? cacheNamespace;

  /// Opts private images into persistent caching with a [cacheNamespace].
  final bool cacheProtectedImages;

  /// Convenience API also exported by v_chat_bubbles.
  static Widget build(
    VPlatformFile platformFile, {
    BoxFit fit = BoxFit.cover,
    ImageErrorWidgetBuilder? errorBuilder,
    ImageLoadingBuilder? loadingBuilder,
    double? width,
    double? height,
    VImageRenderConfig config = const VImageRenderConfig(),
    bool cacheNetworkImages = true,
  }) {
    return VPlatformImageBuilder(
      source: platformFile,
      fit: fit,
      errorBuilder: errorBuilder,
      loadingBuilder: loadingBuilder,
      width: width,
      height: height,
      config: config,
      cacheNetworkImages: cacheNetworkImages,
    );
  }

  @override
  State<VPlatformImageBuilder> createState() => _VPlatformImageBuilderState();
}

class _VPlatformImageBuilderState extends State<VPlatformImageBuilder> {
  FutureOr<ImageProvider<Object>>? _result;
  (Object, StackTrace)? _resolutionError;
  Object? _resolvedSource;
  Map<String, String>? _resolvedHeaders;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(VPlatformImageBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_resolvedSource != _sourceIdentity(widget.source) ||
        !identical(oldWidget.imageProvider, widget.imageProvider) ||
        oldWidget.protectedResolver != widget.protectedResolver ||
        oldWidget.resolveProtected != widget.resolveProtected ||
        oldWidget.cacheNetworkImages != widget.cacheNetworkImages ||
        oldWidget.cacheKey != widget.cacheKey ||
        oldWidget.cacheNamespace != widget.cacheNamespace ||
        oldWidget.cacheProtectedImages != widget.cacheProtectedImages ||
        oldWidget.isProtected != widget.isProtected ||
        oldWidget.config.cacheWidth != widget.config.cacheWidth ||
        oldWidget.config.cacheHeight != widget.config.cacheHeight ||
        !mapEquals(_resolvedHeaders, widget.headers)) {
      _load();
    }
  }

  static Object _sourceIdentity(VPlatformFile source) => (
    source.name,
    source.fileHash,
    source.bytes,
    source.fileLocalPath,
    source.assetsPath,
    source.fullNetworkUrl,
  );

  void _load({ImageProvider<Object>? evict}) {
    final request = widget;
    _resolvedSource = _sourceIdentity(request.source);
    _resolvedHeaders = request.headers == null
        ? null
        : Map.of(request.headers!);
    _resolutionError = null;
    _result = null;

    try {
      _result = evict == null
          ? _resolve(request, _resolvedHeaders)
          : _reload(request, _resolvedHeaders, evict);
    } catch (error, stackTrace) {
      _resolutionError = (error, stackTrace);
    }
  }

  static FutureOr<ImageProvider<Object>> _resolve(
    VPlatformImageBuilder request,
    Map<String, String>? headers,
  ) {
    return request.imageProvider ??
        const VPlatformImageProviderResolver().resolve(
          request.source,
          config: request.config,
          resolveProtected: request.resolveProtected,
          cacheNetworkImages: request.cacheNetworkImages,
          protectedResolver: request.protectedResolver,
          cacheKey: request.cacheKey,
          cacheNamespace: request.cacheNamespace,
          cacheProtectedImages: request.cacheProtectedImages,
          isProtected: request.isProtected,
          headers: headers,
        );
  }

  static Future<ImageProvider<Object>> _reload(
    VPlatformImageBuilder request,
    Map<String, String>? headers,
    ImageProvider<Object> previousProvider,
  ) async {
    await VPlatformImageCache.evict(previousProvider);
    return _resolve(request, headers);
  }

  Widget _placeholder(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: widget.placeholder?.call(context),
    );
  }

  Widget _showError(
    BuildContext context,
    Object error,
    StackTrace? stackTrace, [
    ImageProvider<Object>? provider,
  ]) {
    final retryBuilder = widget.retryBuilder;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: retryBuilder != null
          ? retryBuilder(context, () {
              if (mounted) setState(() => _load(evict: provider));
            })
          : widget.errorBuilder?.call(context, error, stackTrace) ??
                Center(
                  child: Text(
                    'Image unavailable',
                    textAlign: TextAlign.center,
                    textDirection:
                        Directionality.maybeOf(context) ?? TextDirection.ltr,
                  ),
                ),
    );
  }

  Widget _showImage(ImageProvider<Object> provider) {
    var baseProvider = provider;
    while (baseProvider is ResizeImage) {
      baseProvider = baseProvider.imageProvider;
    }
    final isolatePresentation =
        baseProvider is VScopedNetworkImageProvider ||
        widget.isProtected ||
        widget.cacheProtectedImages ||
        widget.protectedResolver != null ||
        (widget.headers?.isNotEmpty ?? false);

    return Image(
      key: ValueKey((widget.cacheNamespace, isolatePresentation)),
      image: provider,
      fit: widget.fit,
      alignment: widget.alignment,
      width: widget.width,
      height: widget.height,
      semanticLabel: widget.semanticLabel,
      excludeFromSemantics: widget.excludeFromSemantics,
      filterQuality: widget.config.filterQuality,
      gaplessPlayback: widget.config.gaplessPlayback && !isolatePresentation,
      loadingBuilder: widget.loadingBuilder,
      errorBuilder: (context, error, stack) =>
          _showError(context, error, stack, provider),
      frameBuilder: (context, child, frame, synchronouslyLoaded) {
        final imageBuilder = widget.imageBuilder;
        final hasPlaceholder = frame == null && widget.placeholder != null;
        final Widget frameChild;
        if (hasPlaceholder) {
          frameChild = _placeholder(context);
        } else if (frame != null && imageBuilder != null) {
          final customImage = imageBuilder(context, provider);
          frameChild = widget.excludeFromSemantics
              ? ExcludeSemantics(child: customImage)
              : Semantics(
                  image: true,
                  label: widget.semanticLabel,
                  child: customImage,
                );
        } else {
          frameChild = child;
        }
        final frameBuilder = widget.frameBuilder;
        if (frameBuilder != null) {
          return frameBuilder(context, frameChild, frame, synchronouslyLoaded);
        }
        if (synchronouslyLoaded ||
            hasPlaceholder ||
            widget.config.fadeInDuration == Duration.zero) {
          return frameChild;
        }
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: widget.config.fadeInDuration,
          curve: widget.config.fadeInCurve,
          child: frameChild,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolutionError = _resolutionError;
    if (resolutionError != null) {
      return _showError(context, resolutionError.$1, resolutionError.$2);
    }
    final result = _result;
    if (result is ImageProvider<Object>) return _showImage(result);
    return FutureBuilder<ImageProvider<Object>>(
      future: result,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _placeholder(context);
        }
        final error = snapshot.error;
        if (error != null) {
          return _showError(context, error, snapshot.stackTrace);
        }
        return _showImage(snapshot.requireData);
      },
    );
  }
}
