import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_platform/src/images/v_platform_image_cache.dart';

import 'support/recording_image_cache_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'evicts only the exact in-memory resize and removes the persistent key',
    () async {
      final manager = RecordingImageCacheManager();
      final network = CachedNetworkImageProvider(
        'https://example.test/photo.png?token=kept',
        cacheKey: 'scoped-photo',
        cacheManager: manager,
        maxWidth: 150,
        maxHeight: 100,
      );
      final selected = ResizeImage(network, width: 120);
      final other = ResizeImage(network, width: 200);
      final selectedKey = await selected.obtainKey(ImageConfiguration.empty);
      final otherKey = await other.obtainKey(ImageConfiguration.empty);
      final cache = PaintingBinding.instance.imageCache;
      addTearDown(cache.clear);
      final noFrame = Completer<ImageInfo>().future;
      cache.putIfAbsent(
        selectedKey,
        () => OneFrameImageStreamCompleter(noFrame),
      );
      cache.putIfAbsent(otherKey, () => OneFrameImageStreamCompleter(noFrame));

      expect(await VPlatformImageCache.evict(selected), isTrue);
      expect(cache.containsKey(selectedKey), isFalse);
      expect(cache.containsKey(otherKey), isTrue);
      expect(
        manager.removedKeys,
        kIsWeb ? [] : ['resized_w150_h100_scoped-photo', 'scoped-photo'],
      );
    },
  );

  test('purges a cached file even without a matching Flutter entry', () async {
    final manager = RecordingImageCacheManager();
    const url = 'https://example.test/uncached.png?v=1';
    expect(
      await VPlatformImageCache.evict(
        CachedNetworkImageProvider(url, cacheManager: manager),
      ),
      isFalse,
    );
    expect(manager.removedKeys, kIsWeb ? [] : [url]);
  });

  testWidgets('precache warms the original provider and forwards errors', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    final provider = ResizeImage(
      MemoryImage(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==',
        ),
      ),
      width: 1,
    );
    await tester.runAsync(
      () => VPlatformImageCache.precache(context, provider),
    );
    await tester.pump();
    final status = await provider.obtainCacheStatus(
      configuration: ImageConfiguration.empty,
    );
    expect(status?.keepAlive, isTrue);
    await VPlatformImageCache.evict(provider);

    Object? preloadError;
    await tester.runAsync(
      () => VPlatformImageCache.precache(
        context,
        MemoryImage(Uint8List(0)),
        onError: (error, _) => preloadError = error,
      ),
    );
    expect(preloadError, isNotNull);
  });
}
