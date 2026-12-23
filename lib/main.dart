import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: CvThreadApp()));
}

class CvThreadApp extends StatelessWidget {
  const CvThreadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CV Thread',
      theme: AppTheme.dark,
      home: const SizedBox.shrink(),
    );
  }
}
