import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import 'local_photo_store_stub.dart'
    if (dart.library.io) 'local_photo_store_io.dart'
    as implementation;

class LocalPhotoStore {
  const LocalPhotoStore._();

  static Future<String> save(XFile photo) => implementation.save(photo);

  static Future<String> saveBytes(List<int> bytes, String extension) =>
      implementation.saveBytes(bytes, extension);

  static Future<Uint8List?> read(String path) => implementation.read(path);
}
