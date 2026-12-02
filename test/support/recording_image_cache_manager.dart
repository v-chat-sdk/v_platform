import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class RecordingImageCacheManager implements ImageCacheManager {
  final removedKeys = <String>[];

  @override
  Future<void> removeFile(String key) async => removedKeys.add(key);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
