import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:v_platform/v_platform.dart';

import 'file_preview_tile.dart';

class PreviewSamples extends StatefulWidget {
  const PreviewSamples({super.key});

  @override
  State<PreviewSamples> createState() => _PreviewSamplesState();
}

class _PreviewSamplesState extends State<PreviewSamples> {
  static const _logoAsset = 'web/icons/Icon-192.png';

  late final Future<VPlatformFile> _logoFromBytes = rootBundle
      .load(_logoAsset)
      .then(
        (data) => VPlatformFile.fromBytes(
          name: 'sample.png',
          bytes: data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          ),
        ),
      );
  late final VPlatformFile _logo = VPlatformFile.fromAssets(
    assetsPath: _logoAsset,
  );
  late final VPlatformFile _video = VPlatformFile.fromBytes(
    name: 'preview.mp4',
    bytes: const <int>[],
  );
  late final VPlatformFile _document = VPlatformFile.fromBytes(
    name: 'sample.txt',
    bytes: utf8.encode('Sample document'),
  );
  late final VPlatformFile _networkLogo = VPlatformFile.fromUrl(
    networkUrl: Uri.base.resolve('icons/Icon-192.png').toString(),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 24,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VPlatformAvatarImage(
                    source: _logo,
                    name: 'Flutter',
                    semanticLabel: 'Flutter logo avatar',
                  ),
                  const SizedBox(width: 8),
                  const Text('Asset avatar'),
                ],
              ),
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VPlatformAvatarImage(
                    name: 'Alex Morgan',
                    semanticLabel: 'Alex Morgan avatar',
                  ),
                  SizedBox(width: 8),
                  Text('Initials fallback'),
                ],
              ),
            ],
          ),
        ),
        FilePreviewTile(file: _logo, title: 'Asset image'),
        FutureBuilder<VPlatformFile>(
          future: _logoFromBytes,
          builder: (context, snapshot) {
            if (snapshot.data case final image?) {
              return FilePreviewTile(file: image, title: 'Bytes image');
            }
            return ListTile(
              title: const Text('Bytes image'),
              subtitle: Text(
                snapshot.hasError
                    ? 'Could not read the bundled image.'
                    : 'Reading the bundled image…',
              ),
            );
          },
        ),
        if (kIsWeb) ...[
          FilePreviewTile(file: _networkLogo, title: 'Network image · cached'),
          FilePreviewTile(
            file: _networkLogo,
            title: 'Network image · uncached',
            cacheNetworkImages: false,
          ),
        ],
        FilePreviewTile(
          file: _video,
          videoPoster: _logo,
          title: 'Video poster',
        ),
        FilePreviewTile(file: _document, title: 'File fallback'),
      ],
    );
  }
}
