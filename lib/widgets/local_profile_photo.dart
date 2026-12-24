import 'package:flutter/material.dart';

import '../features/editor/services/local_photo_store.dart';

class LocalProfilePhoto extends StatelessWidget {
  const LocalProfilePhoto({required this.path, this.size = 56, super.key});

  final String path;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: FutureBuilder(
          future: LocalPhotoStore.read(path),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Tooltip(
                message: 'Saved profile photo could not be read.',
                child: ColoredBox(
                  color: Color(0xFFE7ECEB),
                  child: Icon(Icons.broken_image_outlined),
                ),
              );
            }
            final bytes = snapshot.data;
            if (bytes == null || bytes.isEmpty) {
              return const ColoredBox(
                color: Color(0xFFE7ECEB),
                child: Icon(Icons.person_outline, color: Color(0xFF66706E)),
              );
            }
            return Image.memory(bytes, fit: BoxFit.cover);
          },
        ),
      ),
    );
  }
}
