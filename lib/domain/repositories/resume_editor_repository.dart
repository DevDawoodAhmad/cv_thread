import '../models/bullet.dart';
import '../models/entry.dart';
import '../models/personal_details.dart';
import '../models/resume.dart';
import '../models/resume_editor_data.dart';

abstract interface class ResumeEditorRepository {
  Future<ResumeEditorData> load(int resumeId);

  Future<Resume> updateResume(Resume resume);

  Future<Entry> addEntry(Entry entry);

  Future<Entry> updateEntry(Entry entry);

  Future<void> deleteEntry(int entryId);

  Future<Bullet> addBullet(Bullet bullet);

  Future<Bullet> updateBullet(Bullet bullet);

  Future<void> deleteBullet(int bulletId);

  Future<void> savePersonalDetails(int resumeId, PersonalDetails details);

  Future<void> reorderSections(int resumeId, List<int> sectionIds);
}
