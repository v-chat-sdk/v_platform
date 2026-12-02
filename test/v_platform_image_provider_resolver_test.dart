import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_platform/src/images/v_image_render_config.dart';
import 'package:v_platform/src/images/v_platform_image_provider_resolver.dart';
import 'package:v_platform/src/images/v_resolved_image_url.dart';
import 'package:v_platform/src/images/v_scoped_network_image_provider.dart';
import 'package:v_platform/src/v_platform_file.dart';

void main() {
  const resolver = VPlatformImageProviderResolver();

  test('selects assets and bytes synchronously before other sources', () {
    final source = VPlatformFile.fromMap({
      'name': 'photo.png',
      'assetsPath': 'assets/photo.png',
      'bytes': [0, 12, 255],
      'filePath': '/local/photo.png',
      'url': 'https://example.test/photo.png',
    });
    VResolvedImageUrl noNetwork(VPlatformFile file) =>
        throw StateError('A local source must not invoke the resolver');

    final asset = resolver.resolve(source, protectedResolver: noNetwork);
    expect(
      asset,
      isA<AssetImage>().having((p) => p.assetName, 'path', 'assets/photo.png'),
    );
    source.assetsPath = null;
    final resized = resolver.resolve(
      source,
      config: const VImageRenderConfig(cacheWidth: 120, cacheHeight: 80),
      protectedResolver: noNetwork,
    ) as ResizeImage;
    expect(resized.width, 120);
    expect(resized.height, 80);
    expect((resized.imageProvider as MemoryImage).bytes, [0, 12, 255]);
  });

  test('selects native file paths and falls back to URL on web', () {
    final source = VPlatformFile.fromMap({
      'name': 'photo.png',
      'filePath': '/local/photo.png',
      'url': 'https://example.test/photo.png',
    });
    final provider = resolver.resolve(source, cacheNetworkImages: false);
    if (kIsWeb) {
      expect(
        provider,
        isA<NetworkImage>().having((p) => p.url, 'url', source.networkUrl),
      );
      source.networkUrl = null;
      expect(() => resolver.resolve(source), throwsUnsupportedError);
    } else {
      expect(
        provider,
        isA<FileImage>().having(
          (p) => p.file.path,
          'path',
          source.fileLocalPath,
        ),
      );
    }
  });

  test('rejects missing image data and unsupported URL schemes', () {
    final source = VPlatformFile.fromUrl(
      networkUrl: 'https://example.test/photo.png',
    );
    source.networkUrl = 'file:///secret.png';
    expect(() => resolver.resolve(source), throwsArgumentError);
    source.networkUrl = 'https://example.test/photo%xx.png';
    expect(() => resolver.resolve(source), throwsArgumentError);
    source.networkUrl = null;
    expect(() => resolver.resolve(source), throwsArgumentError);
  });

  test('public cache keys honor URL resolution, override and namespace', () {
    final previousBase = VPlatformFileUtils.baseMediaUrl;
    addTearDown(() => VPlatformFileUtils.baseMediaUrl = previousBase);
    VPlatformFileUtils.baseMediaUrl = 'https://example.test/media';
    final source = VPlatformFile.fromUrl(networkUrl: 'photo.png?revision=2');
    final public = resolver.resolve(source) as CachedNetworkImageProvider;
    expect(public.url, 'https://example.test/media/photo.png?revision=2');
    expect(public.cacheKey, source.getCachedUrlKey);

    final overridden = resolver.resolve(
      source,
      cacheKey: 'override',
    ) as CachedNetworkImageProvider;
    expect(overridden.cacheKey, 'override');
    final firstScope = resolver.resolve(
      source,
      cacheKey: 'override',
      cacheNamespace: 'first',
    );
    final secondScope = resolver.resolve(
      source,
      cacheKey: 'override',
      cacheNamespace: 'second',
    );
    final differentKey = resolver.resolve(
      source,
      cacheKey: 'other',
      cacheNamespace: 'first',
    );
    expect(firstScope, isNot(secondScope));
    expect(firstScope, isNot(differentKey));
  });

  test(
    'preserves the signed wire URL and isolates unscoped memory keys',
    () async {
      const url = 'https://example.test/photo.png?X-Amz-Signature=a%2fb&v=%FF';
      final source = VPlatformFile.fromUrl(networkUrl: url);
      final first = resolver.resolve(source) as VScopedNetworkImageProvider;
      final second = resolver.resolve(source) as VScopedNetworkImageProvider;
      expect(first.networkImage.url, url);
      expect(
        await first.obtainKey(ImageConfiguration.empty),
        isNot(await second.obtainKey(ImageConfiguration.empty)),
      );
      expect(
        resolver.resolve(
          source,
          cacheProtectedImages: true,
          cacheNamespace: '  ',
        ),
        isA<VScopedNetworkImageProvider>(),
      );
    },
  );

  test(
    'awaits the resolver and merges headers without changing wire URL',
    () async {
      final source = VPlatformFile.fromUrl(
        networkUrl: 'https://example.test/photo.png',
      );
      final result = Completer<VResolvedImageUrl>();
      final callerHeaders = {'authorization': 'caller', 'x-other': 'original'};
      final provider = resolver.resolve(
        source,
        headers: callerHeaders,
        protectedResolver: (supplied) {
          expect(supplied, same(source));
          return result.future;
        },
      );
      expect(provider, isA<Future<ImageProvider<Object>>>());
      callerHeaders['x-other'] = 'mutated';
      final resolvedUrl = Uri.parse(
        'https://resolved.test/photo.png?token=kept',
      );
      result.complete(
        VResolvedImageUrl(
          url: resolvedUrl,
          headers: {'Authorization': 'resolved'},
        ),
      );
      final network =
          (await provider as VScopedNetworkImageProvider).networkImage;
      expect(network.url, resolvedUrl.toString());
      expect(network.headers, {
        'Authorization': 'resolved',
        'x-other': 'original',
      });
    },
  );

  test('disabling resolution does not call the protected resolver', () {
    final source = VPlatformFile.fromUrl(
      networkUrl: 'https://example.test/photo.png',
    );
    final provider = resolver.resolve(
      source,
      resolveProtected: false,
      protectedResolver: (_) => throw StateError('Unexpected resolution'),
    ) as VScopedNetworkImageProvider;
    expect(provider.networkImage.url, source.networkUrl);
  });

  test(
    'scoped protected identity distinguishes scopes and effective headers',
    () {
      final source = VPlatformFile.fromUrl(
        networkUrl: 'https://example.test/photo.png',
      );
      ImageProvider<Object> request(
        String scope,
        Map<String, String> headers,
      ) =>
          resolver.resolve(source, cacheNamespace: scope, headers: headers)
              as ImageProvider<Object>;
      final session = request('account-a', {
        'Authorization': 'one',
        'accept': 'same',
      });
      expect(
        session,
        request('account-a', {'accept': 'same', 'authorization': 'one'}),
      );
      expect(
        session,
        isNot(request('account-b', {'Authorization': 'one', 'accept': 'same'})),
      );
      expect(
        session,
        isNot(request('account-a', {'Authorization': 'two', 'accept': 'same'})),
      );
    },
  );

  test('explicit private persistence uses a native scoped key only', () {
    final source = VPlatformFile.fromUrl(
      networkUrl: 'https://example.test/photo.png',
    );
    ImageProvider<Object> request(String scope, String authorization) =>
        resolver.resolve(
          source,
          cacheKey: 'override',
          cacheNamespace: scope,
          cacheProtectedImages: true,
          headers: {'Authorization': authorization},
        ) as ImageProvider<Object>;
    final first = request('account-a', 'one');
    expect(
      first,
      kIsWeb
          ? isA<VScopedNetworkImageProvider>()
          : isA<CachedNetworkImageProvider>(),
    );
    expect(first, request('account-a', 'one'));
    expect(first, isNot(request('account-a', 'two')));
    expect(first, isNot(request('account-b', 'one')));
    expect(
      first,
      isNot(
        resolver.resolve(
          source,
          cacheKey: 'override',
          cacheNamespace: 'account-a',
        ),
      ),
    );
  });
}
