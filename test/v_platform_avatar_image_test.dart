import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_platform/v_platform.dart';

Widget _host(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(child: child),
);

void main() {
  testWidgets('derives initials and announces the name once', (tester) async {
    await tester.pumpWidget(
      _host(const VPlatformAvatarImage(name: '  Alex   Morgan  ', size: 48)),
    );

    expect(find.text('AM'), findsOneWidget);
    expect(find.bySemanticsLabel('Alex Morgan'), findsOneWidget);
    expect(find.bySemanticsLabel('AM'), findsNothing);
    expect(find.byType(VPlatformImageBuilder), findsNothing);
    expect(tester.getSize(find.byType(ClipOval)), const Size.square(48));
  });

  testWidgets('preserves a full grapheme and accepts an initials override', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const VPlatformAvatarImage(name: '🧑🏽‍💻 علي')),
    );
    expect(find.text('🧑🏽‍💻ع'), findsOneWidget);

    const radius = BorderRadius.all(Radius.circular(8));
    await tester.pumpWidget(
      _host(
        const VPlatformAvatarImage(
          name: 'Alex Morgan',
          initials: 'LM',
          borderRadius: radius,
        ),
      ),
    );
    expect(find.text('LM'), findsOneWidget);
    expect(find.text('AM'), findsNothing);
    expect(
      tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
      radius,
    );
  });

  testWidgets('uses the shared image builder and forwards its cache options', (
    tester,
  ) async {
    final source = VPlatformFile.fromBytes(
      name: 'profile.png',
      bytes: base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGOQT/r/HwAEpAKAQuPrPQAAAABJRU5ErkJggg==',
      ),
    );

    await tester.pumpWidget(
      _host(
        VPlatformAvatarImage(
          source: source,
          size: 56,
          fit: BoxFit.contain,
          cacheNetworkImages: false,
          cacheKey: 'profile-revision',
          cacheNamespace: 'account',
          cacheProtectedImages: true,
          isProtected: true,
        ),
      ),
    );

    final builder = tester.widget<VPlatformImageBuilder>(
      find.byType(VPlatformImageBuilder),
    );
    expect(builder.source, same(source));
    expect(builder.width, 56);
    expect(builder.height, 56);
    expect(builder.fit, BoxFit.contain);
    expect(builder.config, VImageRenderConfig.thumbnail);
    expect(builder.cacheNetworkImages, isFalse);
    expect(builder.cacheKey, 'profile-revision');
    expect(builder.cacheNamespace, 'account');
    expect(builder.cacheProtectedImages, isTrue);
    expect(builder.isProtected, isTrue);
    expect(builder.excludeFromSemantics, isTrue);
  });

  testWidgets('keeps the initials while loading and after a failed request', (
    tester,
  ) async {
    final request = Completer<VResolvedImageUrl>();
    final source = VPlatformFile.fromUrl(
      networkUrl: 'https://example.test/avatar.png',
    );

    await tester.pumpWidget(
      _host(
        VPlatformAvatarImage(
          source: source,
          name: 'Alex Morgan',
          protectedResolver: (source) => request.future,
        ),
      ),
    );
    expect(find.text('AM'), findsOneWidget);

    request.completeError(StateError('Avatar unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('AM'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a custom fallback and can be decorative', (tester) async {
    await tester.pumpWidget(
      _host(
        const VPlatformAvatarImage(
          name: 'Alex Morgan',
          semanticLabel: 'Profile picture',
          excludeFromSemantics: true,
          fallback: Text('Custom'),
        ),
      ),
    );
    expect(find.text('Custom'), findsOneWidget);
    expect(find.text('AM'), findsNothing);
    expect(find.bySemanticsLabel('Profile picture'), findsNothing);
    expect(find.bySemanticsLabel('Custom'), findsNothing);
  });
}
