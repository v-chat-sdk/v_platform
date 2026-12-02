# v_platform

`v_platform` provides one serializable model for files that come from local
paths, browser bytes, Flutter assets, or network URLs. It also includes MIME
classification, stable cache identifiers, platform detection, and multipart
upload helpers.

## Requirements

- Flutter 3.50 or newer with Dart 3.14 through 3.x.
- Android, iOS, Linux, macOS, web/WASM, and Windows.

The file, upload, and image APIs use Flutter core types. The image helpers
use [`cached_network_image`](https://pub.dev/packages/cached_network_image)
for persistent network caching on native platforms.

## Installation

```yaml
dependencies:
  v_platform: ^4.0.0
```

```dart
import 'package:v_platform/v_platform.dart';
```

## Create files

Use the constructor that matches the source available on the current platform:

```dart
final local = VPlatformFile.fromPath(
  fileLocalPath: '/tmp/avatar.png',
);

final browserFile = VPlatformFile.fromBytes(
  name: 'avatar.png',
  bytes: uploadedBytes,
);

final asset = VPlatformFile.fromAssets(
  assetsPath: 'assets/avatar.png',
  fileSize: 2048,
);

final remote = VPlatformFile.fromUrl(
  networkUrl: '/media/avatar.png?token=temporary',
);
```

Local paths are available only on platforms with `dart:io`. For web and WASM,
pass the bytes returned by the browser or file-picker API.

Every instance exposes `name`, `fileSize`, `readableSize`, `mimeType`,
`extension`, `fileHash`, and source flags such as `isFromBytes`. MIME-derived
flags include `isContentImage`, `isContentVideo`, and `isContentFile`.

## Resolve relative media URLs

Configure a base once, then read `fullNetworkUrl`:

```dart
VPlatformFileUtils.baseMediaUrl = 'https://cdn.example.com/media';

final file = VPlatformFile.fromUrl(networkUrl: 'images/photo.jpg');
print(file.fullNetworkUrl);
// https://cdn.example.com/media/images/photo.jpg
```

Absolute URLs remain unchanged. `getCachedUrlKey` is a deterministic SHA-256
identifier that omits query strings and fragments, so temporary access tokens
do not create duplicate cache entries.

## Serialize and upload

`toMap()` preserves all supported sources. `fromMap()` prefers `preSignedUrl`
over `networkUrl`, accepts the legacy `url` key, and accepts byte lists in
addition to Base64 strings.

```dart
final stored = file.toMap();
final restored = VPlatformFile.fromMap(stored);

final multipart = await VPlatforms.getMultipartFile(
  source: browserFile,
  fieldName: 'attachment',
);
```

Multipart conversion requires in-memory bytes or a local path. Resolve network
and asset sources to bytes before uploading them.

## Platform helpers

`VPlatforms.currentOs` distinguishes native targets, web, and WASM.
`VPlatforms.osInWeb` reports the browser host platform, while
`VPlatforms.isWebRunOnMobile` identifies Android and iOS browsers.

## Render and cache images

`VPlatformImageBuilder` accepts bytes, a native file path, a Flutter asset, or
a URL. It uses the same Flutter layout, semantics, loading, and error callbacks
for each source. Pick local files as bytes on the web.

```dart
final photo = VPlatformFile.fromUrl(
  networkUrl: 'https://cdn.example.com/photos/p160.jpg',
);

VPlatformImageBuilder(
  source: photo,
  width: 160,
  height: 120,
  fit: BoxFit.cover,
  semanticLabel: 'Profile photo',
  config: VImageRenderConfig.thumbnail,
  retryBuilder: (context, retry) => GestureDetector(
    onTap: retry,
    child: const Text('Retry photo'),
  ),
);
```

- A URL request uses the full URL, including its query. The default cache
  key comes from `getCachedUrlKey`, which ignores query strings and fragments.
  Supply `cacheKey` when an object version or image rendition has its own
  identity. `cacheNetworkImages: false` bypasses the package's disk cache.
- For protected images, pass a `protectedResolver` that returns a
  `VResolvedImageUrl` with a download URI and optional headers. Retrying calls
  the resolver again. URLs with a supplied resolver, request headers,
  recognized AWS signatures, or `isProtected: true` default to memory-only
  loading. Opt in to native persistent caching with
  `cacheProtectedImages: true` and a non-secret account or session
  `cacheNamespace`.
- Web network requests use browser caching behavior. Host images on the same
  origin or configure the server to allow the required cross-origin requests.

Resolve a provider directly for avatars and decorations. Use the same
provider for rendering, preloading, and eviction.

```dart
final provider = await const VPlatformImageProviderResolver().resolve(photo);
if (context.mounted) {
  await VPlatformImageCache.precache(context, provider);
}
// Pass provider to Image or DecorationImage, or later evict that resource.
await VPlatformImageCache.evict(provider);
```

`VPlatformFilePreview` uses the image renderer for image files. Supply a
`videoPoster` for a video or a `fallback` widget for other files.

### Profile avatars

`VPlatformAvatarImage` uses the same renderer and cache options. It shows
name initials or a custom fallback while the image loads, if it fails, or
when the profile has no image. The shape defaults to a circle. Set
`borderRadius` for a rounded square.

```dart
VPlatformAvatarImage(
  source: photo,
  name: 'Hatem Ragap',
  size: 48,
);
```

## Run the example

From this checkout, run the example on the web.

```bash
cd example
flutter pub get
flutter run -d web-server --web-port 7357
```

Choose **Pick files** to see each file's size and MIME type. Choose **Test
serialization** to pass a selected file through its map representation and
back into a `VPlatformFile`. The web example uses bytes for local selections.

See the [example README](example/README.md) for verification commands.
