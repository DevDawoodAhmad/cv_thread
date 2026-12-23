import '../../domain/models/resume.dart';
import '../../domain/repositories/resume_repository.dart';
import '../daos/resume_dao.dart';

class SqliteResumeRepository implements ResumeRepository {
  const SqliteResumeRepository(this._resumeDao);

  final ResumeDao _resumeDao;

  @override
  Future<int> insert(Resume resume) => _resumeDao.insert(resume);

  @override
  Future<Resume?> getById(int id) => _resumeDao.getById(id);

  @override
  Future<List<Resume>> getAll() => _resumeDao.getAll();

  @override
  Future<int> update(Resume resume) => _resumeDao.update(resume);

  @override
  Future<int> delete(int id) => _resumeDao.delete(id);
}
