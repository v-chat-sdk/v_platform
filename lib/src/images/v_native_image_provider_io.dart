import 'dart:io';

import 'package:flutter/painting.dart';

ImageProvider<Object>? nativeImageProvider(String path) =>
    FileImage(File(path));
