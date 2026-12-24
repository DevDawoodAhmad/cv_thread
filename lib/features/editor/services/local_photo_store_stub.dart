import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

Future<String> save(XFile photo) {
  throw UnsupportedError('Local profile photos are not available here.');
}

Future<String> saveBytes(List<int> bytes, String extension) {
  throw UnsupportedError('Local profile photos are not available here.');
}

Future<Uint8List?> read(String path) async => null;
