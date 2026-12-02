import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_platform/v_platform.dart';

void main() {
  testWidgets('renders the file itself when it is an image', (tester) async {
    final image = VPlatformFile.fromBytes(name: 'photo.png', bytes: [0]);
    final poster = VPlatformFile.fromBytes(name: 'poster.png', bytes: [1]);
    const config = VImageRenderConfig();

    await tester.pumpWidget(
      _surface(
        VPlatformFilePreview(
          source: image,
          videoPoster: poster,
          cacheNetworkImages: false,
          fit: BoxFit.contain,
          width: 50,
          height: 40,
          config: config,
        ),
      ),
    );

    final builder = tester.widget<VPlatformImageBuilder>(
      find.byType(VPlatformImageBuilder),
    );
    expect(builder.source, same(image));
    expect(builder.fit, BoxFit.contain);
    expect(builder.width, 50);
    expect(builder.height, 40);
    expect(builder.config, same(config));
    expect(builder.cacheNetworkImages, isFalse);
  });

  testWidgets('renders the caller-supplied poster for a video', (tester) async {
    final video = VPlatformFile.fromBytes(name: 'video.mp4', bytes: []);
    final poster = VPlatformFile.fromBytes(name: 'poster.png', bytes: [1]);
    await tester.pumpWidget(
      _surface(VPlatformFilePreview(source: video, videoPoster: poster)),
    );

    final preview = tester.widget<VPlatformImageBuilder>(
      find.byType(VPlatformImageBuilder),
    );
    expect(preview.source, same(poster));
  });

  testWidgets('uses the fallback when an image has no usable source', (
    tester,
  ) async {
    final image = VPlatformFile.fromBytes(name: 'empty.png', bytes: []);
    await tester.pumpWidget(
      _surface(
        VPlatformFilePreview(
          source: image,
          width: 50,
          height: 40,
          fallback: const Text('Preview unavailable'),
        ),
      ),
    );

    expect(find.byType(Image), findsNothing);
    expect(
      tester.getSize(find.text('Preview unavailable')),
      const Size(50, 40),
    );
  });

  testWidgets(
    'sizes the fallback for other files and videos without a poster',
    (tester) async {
      final files = [
        VPlatformFile.fromBytes(name: 'document.txt', bytes: [10]),
        VPlatformFile.fromBytes(name: 'video.mp4', bytes: []),
      ];
      for (final file in files) {
        await tester.pumpWidget(
          _surface(
            VPlatformFilePreview(
              source: file,
              width: 50,
              height: 40,
              fallback: const Text('Preview unavailable'),
            ),
          ),
        );

        expect(find.byType(VPlatformImageBuilder), findsNothing);
        expect(
          tester.getSize(find.text('Preview unavailable')),
          const Size(50, 40),
        );
      }
    },
  );
}

Widget _surface(Widget child) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: child),
  );
}
