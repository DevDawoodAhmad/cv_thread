import 'package:cv_thread/features/editor/data/rewrite_presets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('concise preset removes filler without inventing results', () {
    expect(
      rewriteBullet(
        'Responsible for successfully preparing reports in order to inform teams.',
        BulletRewritePreset.concise,
      ),
      'Prepared reports to inform teams.',
    );
    expect(
      rewriteBullet('Worked on weekly reporting.', BulletRewritePreset.concise),
      'Contributed to weekly reporting.',
    );
  });

  test('impact-focused preset swaps weak opening verbs deterministically', () {
    expect(
      rewriteBullet(
        'developed reusable service workflows.',
        BulletRewritePreset.impactFocused,
      ),
      'Engineered reusable service workflows.',
    );
    expect(
      rewriteBullet(
        'Used SQL to validate data.',
        BulletRewritePreset.impactFocused,
      ),
      'Applied SQL to validate data.',
    );
  });
}
