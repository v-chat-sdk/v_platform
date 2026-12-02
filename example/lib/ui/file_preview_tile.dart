import 'package:material_ui/material_ui.dart';
import 'package:v_platform/v_platform.dart';

class FilePreviewTile extends StatelessWidget {
  const FilePreviewTile({
    super.key,
    required this.file,
    this.title,
    this.videoPoster,
    this.cacheNetworkImages = true,
    this.onSerialize,
  });

  final VPlatformFile file;
  final String? title;
  final VPlatformFile? videoPoster;
  final bool cacheNetworkImages;
  final VoidCallback? onSerialize;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fallbackIcon = switch (file.mediaType) {
      VSupportedFilesType.image => Icons.broken_image_outlined,
      VSupportedFilesType.video => Icons.movie_outlined,
      VSupportedFilesType.file => Icons.insert_drive_file_outlined,
    };

    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: VPlatformFilePreview(
          source: file,
          videoPoster: videoPoster,
          cacheNetworkImages: cacheNetworkImages,
          width: 48,
          height: 48,
          fallback: ColoredBox(
            color: colors.surfaceContainerHighest,
            child: Icon(fallbackIcon, color: colors.onSurfaceVariant),
          ),
        ),
      ),
      title: Text(title ?? file.name),
      subtitle: Text(
        '${file.mediaType.name} • '
        '${file.extension.isEmpty ? 'no extension' : file.extension} '
        '• ${file.readableSize}',
      ),
      trailing: onSerialize == null
          ? null
          : IconButton(
              tooltip: 'Test serialization',
              onPressed: onSerialize,
              icon: const Icon(Icons.swap_calls),
            ),
    );
  }
}
