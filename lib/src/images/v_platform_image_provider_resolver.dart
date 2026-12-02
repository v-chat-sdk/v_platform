import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/painting.dart';

import '../v_platform_file.dart';
import 'v_image_render_config.dart';
import 'v_native_image_provider_stub.dart'
    if (dart.library.io) 'v_native_image_provider_io.dart';
import 'v_resolved_image_url.dart';
import 'v_scoped_network_image_provider.dart';

/// Selects an image provider for a [VPlatformFile] without loading its image.
class VPlatformImageProviderResolver {
  /// Creates a stateless image provider resolver.
  const VPlatformImageProviderResolver();

  /// Resolves assets, bytes, native paths, and finally network URLs.
  ///
  /// A browser falls back to the network URL when a native path is unavailable.
  /// [protectedResolver] runs only for a network source and only when
  /// [resolveProtected] is enabled.
  ///
  /// The native persistent cache uses [cacheKey] or the source's cache key.
  /// Protected requests only use it when both [cacheProtectedImages] and a
  /// nonempty [cacheNamespace] are supplied. Give each authorization scope its
  /// own namespace. A protected network request without a namespace receives a
  /// unique Flutter memory-cache identity.
  FutureOr<ImageProvider<Object>> resolve(
    VPlatformFile source, {
    VImageRenderConfig config = const VImageRenderConfig(),
    bool resolveProtected = true,
    bool cacheNetworkImages = true,
    VProtectedImageResolver? protectedResolver,
    String? cacheKey,
    String? cacheNamespace,
    bool cacheProtectedImages = false,
    bool isProtected = false,
    Map<String, String>? headers,
  }) {
    ImageProvider<Object> resize(ImageProvider<Object> provider) =>
        ResizeImage.resizeIfNeeded(
          config.cacheWidth,
          config.cacheHeight,
          provider,
        );

    final assetPath = source.assetsPath;
    if (assetPath != null && assetPath.trim().isNotEmpty) {
      return resize(AssetImage(assetPath));
    }
    final bytes = source.bytes;
    if (bytes != null && bytes.isNotEmpty) {
      return resize(MemoryImage(Uint8List.fromList(bytes)));
    }
    final localPath = source.fileLocalPath;
    final hasLocalPath = localPath != null && localPath.trim().isNotEmpty;
    if (hasLocalPath) {
      final fileImage = nativeImageProvider(localPath);
      if (fileImage != null) return resize(fileImage);
    }
    final originalUrl = source.fullNetworkUrl;
    if (originalUrl == null || originalUrl.trim().isEmpty) {
      if (hasLocalPath) {
        throw UnsupportedError(
          'Local image paths are unavailable on this platform.',
        );
      }
      throw ArgumentError(
        'The image source does not contain usable image data.',
      );
    }

    final scope = cacheNamespace?.trim();
    final namespace = scope == null || scope.isEmpty ? null : scope;
    final suppliedHeaders = _mergeHeaders(headers, null);
    final baseCacheKey = cacheKey ?? source.getCachedUrlKey;
    ImageProvider<Object> resolveNetwork(VResolvedImageUrl? resolved) {
      final url = resolved?.url.toString() ?? originalUrl;
      final uri = _validateNetworkUrl(url);
      final networkHeaders = _mergeHeaders(suppliedHeaders, resolved?.headers);
      final isPrivate =
          isProtected ||
          protectedResolver != null ||
          networkHeaders != null ||
          _isSignedAwsUrl(uri) ||
          _isSignedAwsUrl(Uri.tryParse(originalUrl));
      final identityHeaders = _headerIdentity(networkHeaders);
      final usePersistentProvider =
          cacheNetworkImages &&
          (!isPrivate ||
              (!kIsWeb && cacheProtectedImages && namespace != null));
      if (usePersistentProvider) {
        final effectiveCacheKey = switch ((isPrivate, namespace)) {
          (true, final String scope) =>
            'private:${_digest([scope, baseCacheKey, identityHeaders])}',
          (false, final String scope) =>
            'public:${_digest([scope, baseCacheKey])}',
          _ => baseCacheKey,
        };
        return resize(
          CachedNetworkImageProvider(
            url,
            cacheKey: effectiveCacheKey,
            headers: networkHeaders,
          ),
        );
      }

      final network = NetworkImage(url, headers: networkHeaders);
      if (!isPrivate && namespace == null) return resize(network);
      final identity = namespace == null
          ? Object()
          : _digest([isPrivate, namespace, baseCacheKey, url, identityHeaders]);
      return resize(VScopedNetworkImageProvider(network, identity));
    }

    if (resolveProtected && protectedResolver != null) {
      final result = protectedResolver(source);
      if (result is Future<VResolvedImageUrl>) {
        return result.then(resolveNetwork);
      }
      return resolveNetwork(result);
    }
    return resolveNetwork(null);
  }
}

Uri _validateNetworkUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      RegExp(r'\s|%(?![0-9a-fA-F]{2})').hasMatch(url)) {
    throw ArgumentError('An image URL must be an absolute HTTP or HTTPS URL.');
  }
  return uri;
}

bool _isSignedAwsUrl(Uri? uri) {
  if (uri == null || !uri.hasQuery) return false;
  final keys = <String>{};
  for (final parameter in uri.query.split('&')) {
    final rawKey = parameter.split('=').first;
    try {
      keys.add(Uri.decodeQueryComponent(rawKey).toLowerCase());
    } on FormatException {
      // A malformed parameter name is not an AWS signing field.
      continue;
    }
  }
  return keys.contains('x-amz-signature') ||
      keys.contains('x-amz-credential') ||
      keys.contains('x-amz-security-token') ||
      keys.contains('awsaccesskeyid') ||
      (keys.contains('key-pair-id') && keys.contains('signature'));
}

Map<String, String>? _mergeHeaders(
  Map<String, String>? caller,
  Map<String, String>? resolved,
) {
  final byName = <String, MapEntry<String, String>>{
    for (final entry in [...?caller?.entries, ...?resolved?.entries])
      entry.key.toLowerCase(): entry,
  };
  if (byName.isEmpty) return null;
  return Map<String, String>.unmodifiable(Map.fromEntries(byName.values));
}

Map<String, String> _headerIdentity(Map<String, String>? headers) =>
    SplayTreeMap<String, String>.of({
      for (final entry
          in headers?.entries ?? const <MapEntry<String, String>>[])
        entry.key.toLowerCase(): entry.value,
    });

String _digest(List<Object?> fields) =>
    sha256.convert(utf8.encode(jsonEncode(fields))).toString();
