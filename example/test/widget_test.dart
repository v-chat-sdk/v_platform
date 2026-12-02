import 'package:example/main.dart';
import 'package:example/ui/home_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_platform/v_platform.dart';

void main() {
  testWidgets('shows selected file metadata', (tester) async {
    final file = VPlatformFile.fromBytes(
      name: 'avatar.png',
      bytes: <int>[1, 2, 3],
    );

    await tester.pumpWidget(
      MediaPickerApp(
        home: HomeScreen(pickFiles: () async => <VPlatformFile>[file]),
      ),
    );

    expect(find.text('No files selected.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Pick files'));
    await tester.pumpAndSettle();

    expect(find.text('No files selected.'), findsNothing);
    expect(find.text('avatar.png'), findsOneWidget);
    expect(find.textContaining('image • .png'), findsOneWidget);
    expect(
      tester
          .widget<VPlatformFilePreview>(find.byType(VPlatformFilePreview))
          .source,
      same(file),
    );
  });

  testWidgets('preview samples are opt-in and use an asset poster', (
    tester,
  ) async {
    await tester.pumpWidget(const MediaPickerApp());
    expect(find.text('Asset image'), findsNothing);

    await tester.tap(
      find.widgetWithText(OutlinedButton, 'Show preview samples'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Asset image'), findsOneWidget);
    expect(find.text('Bytes image'), findsOneWidget);
    final poster = tester.widget<VPlatformFilePreview>(
      find.byWidgetPredicate(
        (widget) =>
            widget is VPlatformFilePreview && widget.source.isContentVideo,
      ),
    );
    expect(poster.videoPoster?.isFromAssets, isTrue);
    expect(find.text('File fallback'), findsOneWidget);

    await tester.tap(
      find.widgetWithText(OutlinedButton, 'Hide preview samples'),
    );
    await tester.pumpAndSettle();
    expect(find.text('No files selected.'), findsOneWidget);
  });

  testWidgets('preview samples show an asset avatar and initials', (
    tester,
  ) async {
    await tester.pumpWidget(const MediaPickerApp());
    expect(find.byType(VPlatformAvatarImage), findsNothing);

    await tester.tap(
      find.widgetWithText(OutlinedButton, 'Show preview samples'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Asset avatar'), findsOneWidget);
    expect(find.text('Initials fallback'), findsOneWidget);
    expect(find.text('AM'), findsOneWidget);
    final avatars = tester.widgetList<VPlatformAvatarImage>(
      find.byType(VPlatformAvatarImage),
    );
    expect(avatars, hasLength(2));
    expect(avatars.first.source?.assetsPath, 'web/icons/Icon-192.png');
    expect(avatars.last.source, isNull);
  });

  testWidgets('surfaces picker errors and stays usable', (tester) async {
    await tester.pumpWidget(
      MediaPickerApp(
        home: HomeScreen(
          pickFiles: () async => throw StateError('picker unavailable'),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Pick files'));
    await tester.pumpAndSettle();

    expect(find.textContaining('picker unavailable'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Pick files'), findsOneWidget);
  });
}
