import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

Future<String> save(XFile photo) async {
  final extension = path.extension(photo.name).toLowerCase();
  if (!const ['.jpg', '.jpeg', '.png'].contains(extension)) {
    throw const FormatException('Choose a JPG or PNG photo.');
  }
  final bytes = await photo.readAsBytes();
  return saveBytes(bytes, extension);
}

Future<String> saveBytes(List<int> bytes, String extension) async {
  final normalizedExtension = extension.startsWith('.')
      ? extension.toLowerCase()
      : '.${extension.toLowerCase()}';
  if (!const ['.jpg', '.jpeg', '.png'].contains(normalizedExtension)) {
    throw const FormatException('Choose a JPG or PNG photo.');
  }
  if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
    throw const FormatException('The photo must be under 10 MB.');
  }
  final directory = await getApplicationDocumentsDirectory();
  final photoDirectory = Directory(path.join(directory.path, 'profile_photos'));
  await photoDirectory.create(recursive: true);
  final destination = File(
    path.join(
      photoDirectory.path,
      'profile_${DateTime.now().microsecondsSinceEpoch}$normalizedExtension',
    ),
  );
  await destination.writeAsBytes(bytes, flush: true);
  return destination.path;
}

Future<Uint8List?> read(String path) async {
  final file = File(path);
  if (!await file.exists()) {
    return null;
  }
  return file.readAsBytes();
}
