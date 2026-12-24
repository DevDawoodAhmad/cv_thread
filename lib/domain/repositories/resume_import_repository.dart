import '../models/resume.dart';
import '../models/resume_editor_data.dart';

abstract interface class ResumeImportRepository {
  Future<Resume> createFromImport(ResumeEditorData data);
}
