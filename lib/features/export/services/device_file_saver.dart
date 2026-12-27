import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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

  static const _channel = MethodChannel('cv_thread/files');

  static bool get canOpen =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Null when the user closes the save screen without saving.
  static Future<String?> save(
      Uint8List bytes,
      String fileName,
      String mimeType,
      ) async {
    if (canOpen) {
      return _channel.invokeMethod<String>('save', {
        'bytes': bytes,
        'name': fileName,
        'mime': mimeType,
      });
    }
    final path = await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(data: bytes, fileName: fileName),
    );
    return path;
  }

  /// False when no installed app can open the file.
  static Future<bool> open(String uri, String mimeType) async =>
      canOpen &&
          await _channel.invokeMethod<bool>('open', {
            'uri': uri,
            'mime': mimeType,
          }) ==
              true;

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
