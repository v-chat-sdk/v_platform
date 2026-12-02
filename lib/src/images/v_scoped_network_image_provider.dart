import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Uses a separate Flutter memory-cache identity for a protected URL.
class VScopedNetworkImageProvider
    extends ImageProvider<VScopedNetworkImageProvider> {
  const VScopedNetworkImageProvider(this.networkImage, this._identity);

  final NetworkImage networkImage;
  final Object _identity;

  @override
  Future<VScopedNetworkImageProvider> obtainKey(
    ImageConfiguration configuration,
  ) => SynchronousFuture<VScopedNetworkImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    VScopedNetworkImageProvider key,
    ImageDecoderCallback decode,
  ) {
    final completer = key.networkImage.loadImage(key.networkImage, decode);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (image, _) {
        image.dispose();
        completer.removeListener(listener);
      },
      onError: (error, stack) {
        // NetworkImage evicts its own key on failure. This provider has a
        // different cache key, which also needs eviction so users can retry.
        scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
        completer.removeListener(listener);
      },
    );
    completer.addListener(listener);
    return completer;
  }

  @override
  bool operator ==(Object other) =>
      other is VScopedNetworkImageProvider && other._identity == _identity;

  @override
  int get hashCode => _identity.hashCode;
}
