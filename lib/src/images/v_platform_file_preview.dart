import 'package:flutter/widgets.dart';

import '../enums.dart';
import '../v_platform_file.dart';
import 'v_image_render_config.dart';
import 'v_platform_image_builder.dart';

/// Displays an image, a caller-supplied video poster, or a file fallback.
///
/// This widget does not play video or create thumbnails. Pass an existing
/// image source as [videoPoster] to give a video a preview.
class VPlatformFilePreview extends StatelessWidget {
  const VPlatformFilePreview({
    super.key,
    required this.source,
    this.videoPoster,
    this.fallback = const SizedBox.shrink(),
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.config = const VImageRenderConfig(),
    this.cacheNetworkImages = true,
    this.loadingBuilder,
    this.placeholder,
  });

  /// The original file whose media type determines the preview.
  final VPlatformFile source;

  /// An image to display when [source] is a video.
  final VPlatformFile? videoPoster;

  /// The content for other files, videos without a poster, or image errors.
  final Widget fallback;

  /// How an image fits the preview bounds.
  final BoxFit? fit;

  /// The width of the image or fallback.
  final double? width;

  /// The height of the image or fallback.
  final double? height;

  /// Rendering and decoding options for the preview image.
  final VImageRenderConfig config;

  /// Whether to use persistent caching when available for network images.
  final bool cacheNetworkImages;

  /// An optional builder for image loading progress.
  final ImageLoadingBuilder? loadingBuilder;

  /// Content to show while the preview image or poster is loading.
  final WidgetBuilder? placeholder;

  @override
  Widget build(BuildContext context) {
    final image = switch (source.mediaType) {
      VSupportedFilesType.image => source,
      VSupportedFilesType.video => videoPoster,
      VSupportedFilesType.file => null,
    };
    if (image == null) {
      return SizedBox(width: width, height: height, child: fallback);
    }

    return VPlatformImageBuilder(
      source: image,
      fit: fit,
      width: width,
      height: height,
      config: config,
      cacheNetworkImages: cacheNetworkImages,
      loadingBuilder: loadingBuilder,
      placeholder: placeholder,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
