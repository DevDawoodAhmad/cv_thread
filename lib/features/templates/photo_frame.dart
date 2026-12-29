import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../editor/services/local_photo_store.dart';
import 'studio_styles.dart';

/// Photo width and height on the page, in PDF points.
class PhotoSize {
  const PhotoSize([this.width = 90, this.height = 100]);
  final double width, height;

  static const min = 60.0, max = 140.0;

  static Future<File> _file(Object? resumeId) async => File(
      '${(await getApplicationDocumentsDirectory()).path}/photo_size_$resumeId.json');

  static Future<PhotoSize> load(Object? resumeId) async {
    try {
      final map = jsonDecode(await (await _file(resumeId)).readAsString());
      return PhotoSize((map['w'] as num).toDouble().clamp(min, max),
          (map['h'] as num).toDouble().clamp(min, max));
    } catch (_) {
      return const PhotoSize(); // Nothing saved yet.
    }
  }

  Future<void> save(Object? resumeId) async => (await _file(resumeId))
      .writeAsString(jsonEncode({'w': width, 'h': height}));
}

/// Sliders with a live view of the photo in the template's own shape.
class PhotoSizeControl extends StatefulWidget {
  const PhotoSizeControl({
    required this.resumeId,
    required this.templateId,
    required this.photoPath,
    super.key,
  });

  final Object? resumeId;
  final String templateId, photoPath;

  @override
  State<PhotoSizeControl> createState() => _PhotoSizeControlState();
}

class _PhotoSizeControlState extends State<PhotoSizeControl> {
  var _size = const PhotoSize();
  late final _bytes = LocalPhotoStore.read(widget.photoPath);

  @override
  void initState() {
    super.initState();
    PhotoSize.load(widget.resumeId).then((size) {
      if (mounted) setState(() => _size = size);
    });
  }

  Future<void> _save() async {
    try {
      await _size.save(widget.resumeId);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo size could not be saved.')));
    }
  }

  Widget _slider(String label, double value, PhotoSize Function(double) next) =>
      Row(children: [
        SizedBox(width: 56, child: Text(label)),
        Expanded(
          child: Slider(
            value: value,
            min: PhotoSize.min,
            max: PhotoSize.max,
            divisions: 16,
            label: '${value.round()}',
            onChanged: (v) => setState(() => _size = next(v)),
            onChangeEnd: (_) => _save(),
          ),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final shape = studioStyles[widget.templateId]?.photoShape ?? 'square';
    final w = _size.width, h = _size.height;
    Widget image = FutureBuilder(
      future: _bytes,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) return const ColoredBox(color: Color(0x22000000));
        return Image.memory(data,
            width: w, height: h, fit: BoxFit.cover);
      },
    );
    image = SizedBox(width: w, height: h, child: image);
    return Column(children: [
      const SizedBox(height: 12),
      SizedBox(
        height: PhotoSize.max,
        child: Center(
          child: shape == 'circle'
              ? ClipOval(child: image)
              : ClipRRect(
            borderRadius: shape == 'arch'
                ? BorderRadius.vertical(
                top: Radius.circular(w / 2),
                bottom: const Radius.circular(6))
                : BorderRadius.circular(8),
            child: image,
          ),
        ),
      ),
      _slider('Width', w, (v) => PhotoSize(v, h)),
      _slider('Height', h, (v) => PhotoSize(w, v)),
    ]);
  }
}