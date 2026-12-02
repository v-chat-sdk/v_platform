import 'dart:async';

import '../v_platform_file.dart';

/// Resolves the URL and request headers for a protected network image.
typedef VProtectedImageResolver = FutureOr<VResolvedImageUrl> Function(
  VPlatformFile source,
);

/// The request information returned by a protected image resolver.
class VResolvedImageUrl {
  /// Creates a resolved URL with optional request headers.
  const VResolvedImageUrl({required this.url, this.headers});

  /// The absolute HTTP or HTTPS URL used to request the image.
  final Uri url;

  /// Request headers that override caller headers with the same name.
  final Map<String, String>? headers;
}
