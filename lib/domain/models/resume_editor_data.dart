import 'bullet.dart';
import 'entry.dart';
import 'resume.dart';
import 'section.dart';

class ResumeEditorData {
  ResumeEditorData({
    required this.resume,
    required List<ResumeEditorSection> sections,
  }) : sections = List.unmodifiable(sections);

  final Resume resume;
  final List<ResumeEditorSection> sections;

  ResumeEditorSection? sectionOf(String type) {
    for (final section in sections) {
      if (section.section.type.toLowerCase() == type.toLowerCase()) {
        return section;
      }
    }
    return null;
  }

  ResumeEditorData get forOutput {
    final visibleSections =
        sections
            .where((section) => section.section.isVisible)
            .map((section) {
              final entries = section.entries
                  .map((item) {
                    final bullets = item.bullets
                        .where((bullet) => bullet.content.trim().isNotEmpty)
                        .toList(growable: false);
                    return ResumeEditorEntry(
                      entry: item.entry,
                      bullets: bullets,
                    );
                  })
                  .where((item) => _hasContent(item.entry, item.bullets))
                  .toList(growable: false);
              return ResumeEditorSection(
                section: section.section,
                entries: entries,
              );
            })
            .toList(growable: false)
          ..sort((first, second) {
            final order = first.section.sortOrder.compareTo(
              second.section.sortOrder,
            );
            return order != 0
                ? order
                : (first.section.id ?? 0).compareTo(second.section.id ?? 0);
          });
    return ResumeEditorData(resume: resume, sections: visibleSections);
  }

  static bool _hasContent(Entry entry, List<Bullet> bullets) {
    return entry.title.trim().isNotEmpty ||
        (entry.subtitle?.trim().isNotEmpty ?? false) ||
        (entry.location?.trim().isNotEmpty ?? false) ||
        (entry.startDate?.trim().isNotEmpty ?? false) ||
        (entry.endDate?.trim().isNotEmpty ?? false) ||
        bullets.isNotEmpty ||
        (entry.includePhoto && (entry.photoPath?.trim().isNotEmpty ?? false));
  }
}

class ResumeEditorSection {
  ResumeEditorSection({
    required this.section,
    required List<ResumeEditorEntry> entries,
  }) : entries = List.unmodifiable(entries);

  final Section section;
  final List<ResumeEditorEntry> entries;
}

class ResumeEditorEntry {
  ResumeEditorEntry({required this.entry, required List<Bullet> bullets})
    : bullets = List.unmodifiable(bullets);

  final Entry entry;
  final List<Bullet> bullets;
}
