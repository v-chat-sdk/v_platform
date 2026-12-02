import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Operations for the same image providers used when rendering an image.
class VPlatformImageCache {
  VPlatformImageCache._();

  /// Warms Flutter's image cache using the supplied widget [context].
  static Future<void> precache(
    BuildContext context,
    ImageProvider<Object> provider, {
    ImageErrorListener? onError,
  }) => precacheImage(provider, context, onError: onError);

  /// Removes the provider's Flutter memory entry and its native cached file.
  ///
  /// The result indicates whether Flutter had a matching memory entry. Cached
  /// files are removed even if no corresponding memory entry exists.
  static Future<bool> evict(ImageProvider<Object> provider) async {
    final evicted = await provider.evict();
    if (kIsWeb) return evicted;
    ImageProvider<Object> inner = provider;
    while (inner is ResizeImage) {
      inner = inner.imageProvider;
    }
    if (inner is CachedNetworkImageProvider) {
      final manager =
          inner.cacheManager ?? CachedNetworkImageProvider.defaultCacheManager;
      final key = inner.cacheKey ?? inner.url;
      if (manager is ImageCacheManager &&
          (inner.maxWidth != null || inner.maxHeight != null)) {
        final width = inner.maxWidth == null ? '' : '_w${inner.maxWidth}';
        final height = inner.maxHeight == null ? '' : '_h${inner.maxHeight}';
        await manager.removeFile('resized$width${height}_$key');
      }
      await manager.removeFile(key);
    }
    return evicted;
  }
}
