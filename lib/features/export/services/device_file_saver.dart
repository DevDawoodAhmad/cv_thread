import 'package:flutter/foundation.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:share_plus/share_plus.dart';

/// Saves an exported file where the user chooses on Android and iOS. Other
/// platforms have no such dialog here, so they get the share or download flow.
class DeviceFileSaver {
  const DeviceFileSaver._();

  static bool get canSave =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);

  /// False when the user closes the save screen without saving.
  static Future<bool> save(Uint8List bytes, String fileName) async {
    final path = await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(data: bytes, fileName: fileName),
    );
    return path != null;
  }

  static Future<void> share(
      Uint8List bytes,
      String fileName,
      String mimeType,
      ) async {
    await SharePlus.instance.share(
      ShareParams(
        title: fileName,
        files: [XFile.fromData(bytes, mimeType: mimeType, name: fileName)],
        fileNameOverrides: [fileName],
        downloadFallbackEnabled: true,
      ),
    );
  }
}
