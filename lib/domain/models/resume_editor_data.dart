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
