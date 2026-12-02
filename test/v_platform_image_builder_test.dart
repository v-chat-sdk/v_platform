import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_platform/v_platform.dart';

final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGOQT/r/HwAEpA'
  'KAQuPrPQAAAABJRU5ErkJggg==',
);

Widget _host(Widget child) =>
    Directionality(textDirection: TextDirection.ltr, child: child);

void main() {
  testWidgets('renders bytes with Flutter layout and semantics options', (
    tester,
  ) async {
    final source = VPlatformFile.fromBytes(name: 'pixel.png', bytes: _pixel);
    var receivedFrame = false;
    await tester.pumpWidget(
      _host(
        VPlatformImageBuilder(
          source: source,
          semanticLabel: 'Blue pixel',
          fit: BoxFit.contain,
          width: 24,
          height: 32,
          frameBuilder: (context, child, frame, synchronouslyLoaded) {
            receivedFrame = true;
            return child;
          },
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<MemoryImage>());
    expect(image.semanticLabel, 'Blue pixel');
    expect(image.fit, BoxFit.contain);
    expect(image.width, 24);
    expect(image.height, 32);
    expect(receivedFrame, isTrue);
  });

  testWidgets('a supplied provider bypasses signed URL resolution', (
    tester,
  ) async {
    final source = VPlatformFile.fromUrl(networkUrl: 'https://example.com/a');
    final provider = MemoryImage(_pixel);
    var resolverCalled = false;
    await tester.pumpWidget(
      _host(
        VPlatformImageBuilder(
          source: source,
          imageProvider: provider,
          excludeFromSemantics: true,
          protectedResolver: (file) {
            resolverCalled = true;
            throw StateError('The override should be used');
          },
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, same(provider));
    expect(image.excludeFromSemantics, isTrue);
    expect(resolverCalled, isFalse);
  });

  testWidgets('a private image clears its frame when the next image loads', (
    tester,
  ) async {
    final source = VPlatformFile.fromBytes(name: 'pixel.png', bytes: _pixel);
    final provider = MemoryImage(_pixel);

    Future<Image> show({required bool isProtected}) async {
      await tester.pumpWidget(
        _host(
          VPlatformImageBuilder(
            source: source,
            imageProvider: provider,
            isProtected: isProtected,
          ),
        ),
      );
      return tester.widget<Image>(find.byType(Image));
    }

    final privateImage = await show(isProtected: true);
    final publicImage = await show(isProtected: false);
    expect(privateImage.gaplessPlayback, isFalse);
    expect(publicImage.gaplessPlayback, isTrue);
    expect(publicImage.key, isNot(privateImage.key));
  });

  testWidgets('retry requests a new URL and ignores a replaced source', (
    tester,
  ) async {
    final firstRequest = Completer<VResolvedImageUrl>();
    final secondRequest = Completer<VResolvedImageUrl>();
    var resolverCalls = 0;
    final network = VPlatformFile.fromUrl(
      networkUrl: 'https://example.com/old.png',
    );
    final local = VPlatformFile.fromBytes(name: 'pixel.png', bytes: _pixel);

    Future<VResolvedImageUrl> resolve(VPlatformFile source) {
      resolverCalls++;
      return resolverCalls == 1 ? firstRequest.future : secondRequest.future;
    }

    Widget show(VPlatformFile source) => _host(
      VPlatformImageBuilder(
        source: source,
        protectedResolver: resolve,
        placeholder: (context) => const Text('Resolving'),
        retryBuilder: (context, retry) =>
            GestureDetector(onTap: retry, child: const Text('Try again')),
      ),
    );

    await tester.pumpWidget(show(network));
    expect(find.text('Resolving'), findsOneWidget);
    firstRequest.completeError(StateError('Expired'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(resolverCalls, 2);
    expect(find.text('Resolving'), findsOneWidget);

    await tester.pumpWidget(show(local));
    secondRequest.completeError(StateError('Previous image failed'));
    await tester.pump();
    expect(find.text('Try again'), findsNothing);
    expect(tester.widget<Image>(find.byType(Image)).image, isA<MemoryImage>());
    expect(resolverCalls, 2);
  });

  testWidgets('source resolution failures use the caller error builder', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        VPlatformImageBuilder(
          source: VPlatformFile.fromUrl(networkUrl: 'file:///tmp/image.png'),
          width: 60,
          height: 24,
          errorBuilder: (context, error, stackTrace) {
            expect(error, isA<ArgumentError>());
            return const Text('Preview failed');
          },
        ),
      ),
    );
    expect(find.text('Preview failed'), findsOneWidget);
  });

  testWidgets('custom presentation receives the decoded provider', (
    tester,
  ) async {
    final provider = MemoryImage(_pixel);
    await tester.pumpWidget(_host(const SizedBox()));
    await tester.runAsync(() async {
      await VPlatformImageCache.precache(
        tester.element(find.byType(SizedBox)),
        provider,
      );
    });
    await tester.pumpWidget(
      _host(
        VPlatformImageBuilder(
          source: VPlatformFile.fromBytes(name: 'pixel.png', bytes: _pixel),
          imageProvider: provider,
          semanticLabel: 'Custom preview',
          imageBuilder: (context, decodedProvider) {
            expect(decodedProvider, same(provider));
            return const Text('Decoded');
          },
        ),
      ),
    );
    expect(find.text('Decoded'), findsOneWidget);
  });
}
