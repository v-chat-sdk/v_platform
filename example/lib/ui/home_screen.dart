import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:v_platform/v_platform.dart';

import '../utils/file_picker_helper.dart';
import 'file_preview_tile.dart';
import 'preview_samples.dart';

typedef PickFiles = Future<List<VPlatformFile>> Function();

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.pickFiles = FilePickerHelper.pickFiles});

  final PickFiles pickFiles;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<VPlatformFile> _pickedFiles = <VPlatformFile>[];
  bool _isPicking = false;
  bool _showSamples = false;
  String? _errorMessage;

  Future<void> _pickFiles() async {
    setState(() {
      _isPicking = true;
      _errorMessage = null;
    });

    try {
      final files = await widget.pickFiles();
      if (!mounted) return;
      setState(() {
        _pickedFiles.addAll(files);
        _isPicking = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not pick files: $error';
        _isPicking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sampleOffset = _showSamples ? 1 : 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Media Picker')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _isPicking ? null : _pickFiles,
                  icon: _isPicking
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.attach_file),
                  label: Text(_isPicking ? 'Picking…' : 'Pick files'),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _showSamples = !_showSamples),
                  icon: const Icon(Icons.image_outlined),
                  label: Text(
                    _showSamples
                        ? 'Hide preview samples'
                        : 'Show preview samples',
                  ),
                ),
              ],
            ),
          ),
          if (_errorMessage case final error?)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Expanded(
            child: _pickedFiles.isEmpty && !_showSamples
                ? const Center(child: Text('No files selected.'))
                : ListView.builder(
                    itemCount: _pickedFiles.length + sampleOffset,
                    itemBuilder: (context, index) {
                      if (index < sampleOffset) return const PreviewSamples();
                      final fileIndex = index - sampleOffset;
                      final current = _pickedFiles[fileIndex];
                      return FilePreviewTile(
                        file: current,
                        onSerialize: kIsWeb
                            ? () => setState(() {
                                _pickedFiles[fileIndex] = VPlatformFile.fromMap(
                                  current.toMap(),
                                );
                              })
                            : null,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
