import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Lets the user move and zoom a photo inside the circle used on the CV.
/// Pops with the cropped square as PNG bytes, or null when cancelled.
class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({required this.bytes, super.key});

  final Uint8List bytes;

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  static const _outputPixels = 600.0;

  final _boundaryKey = GlobalKey();
  final _transform = TransformationController();
  Size? _imageSize;
  double? _side;
  Object? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _readSize();
  }

  Future<void> _readSize() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.bytes);
      final frame = await codec.getNextFrame();
      final size = Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );
      frame.image.dispose();
      codec.dispose();
      if (mounted) {
        setState(() => _imageSize = size);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error);
      }
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final boundary =
      _boundaryKey.currentContext!.findRenderObject()!
      as RenderRepaintBoundary;
      final image = await boundary.toImage(
        pixelRatio: _outputPixels / _side!,
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (mounted) {
        Navigator.of(context).pop(data!.buffer.asUint8List());
      }
    } catch (error) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not crop photo: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageSize = _imageSize;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crop photo'),
        actions: [
          TextButton(
            onPressed: imageSize == null || _isSaving ? null : _save,
            child: const Text('Done'),
          ),
        ],
      ),
      body: _error != null
          ? Center(child: Text('Could not open this photo: $_error'))
          : imageSize == null
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
        builder: (context, constraints) {
          final side =
              math.min(constraints.maxWidth, constraints.maxHeight) - 48;
          // Size at which the photo just covers the square.
          final cover = math.max(
            side / imageSize.width,
            side / imageSize.height,
          );
          final width = imageSize.width * cover;
          final height = imageSize.height * cover;
          if (_side != side) {
            _side = side;
            // Centred after this frame: changing the controller during
            // layout is not allowed once the viewer is listening.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _transform.value = Matrix4.identity()
                  ..setTranslationRaw(
                    (side - width) / 2,
                    (side - height) / 2,
                    0,
                  );
              }
            });
          }
          // Center keeps the crop box in the middle of the screen.
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox.square(
                  dimension: side,
                  child: Stack(
                    children: [
                      RepaintBoundary(
                        key: _boundaryKey,
                        child: ClipRect(
                          child: SizedBox.square(
                            dimension: side,
                            child: InteractiveViewer(
                              transformationController: _transform,
                              constrained: false,
                              minScale: 1,
                              maxScale: 6,
                              child: Image.memory(
                                widget.bytes,
                                width: width,
                                height: height,
                                fit: BoxFit.fill,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(painter: _CircleGuide()),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Drag to move. Pinch to zoom.'),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CircleGuide extends CustomPainter {
  const _CircleGuide();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(bounds)
        ..addOval(bounds),
      Paint()..color = const Color(0x99000000),
    );
    canvas.drawOval(
      bounds,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF2DD4BF),
    );
  }

  @override
  bool shouldRepaint(_CircleGuide oldDelegate) => false;
}