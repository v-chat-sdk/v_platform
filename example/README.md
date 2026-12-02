# v_platform example

This example shows how to turn picked files into `VPlatformFile` objects and
inspect their source, size, and MIME type. It uses standalone `material_ui`.

## Run on the web

Use Flutter 3.50 or newer with Dart 3.14 through 3.x. From this directory, run
the development server and open the URL it prints.

```sh
flutter pub get
flutter run -d web-server --web-port 7357
```

Choose **Pick files** and select a small image or text file. Use **Test
serialization** on the selected file to try a map round trip. Choose a file on
the web to exercise the in-memory bytes path.

Use **Show preview samples** to compare asset and byte rendering, a video
poster, a generic-file fallback, and image and initials avatars. The web
example also loads its own same-origin image with caching enabled and
disabled. On native platforms, select a local image to try the file-path
renderer.

## Verify

```sh
flutter analyze
flutter test
```

The example tests cover picking, previews, error handling, and the empty state.
