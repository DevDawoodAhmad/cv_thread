import '../../domain/models/bullet_library_item.dart';
import '../../domain/repositories/bullet_library_repository.dart';
import '../daos/bullet_library_dao.dart';

class SqliteBulletLibraryRepository implements BulletLibraryRepository {
  const SqliteBulletLibraryRepository(this._bulletLibraryDao);

  final BulletLibraryDao _bulletLibraryDao;

  @override
  Future<int> insert(BulletLibraryItem item) => _bulletLibraryDao.insert(item);

  @override
  Future<BulletLibraryItem?> getById(int id) => _bulletLibraryDao.getById(id);

  @override
  Future<List<BulletLibraryItem>> getAll() => _bulletLibraryDao.getAll();

  @override
  Future<List<BulletLibraryItem>> getByRoleCategory(String roleCategory) =>
      _bulletLibraryDao.getByRoleCategory(roleCategory);

  @override
  Future<List<BulletLibraryItem>> getBySkillTag(String skillTag) =>
      _bulletLibraryDao.getBySkillTag(skillTag);

  @override
  Future<List<BulletLibraryItem>> search({
    String? roleCategory,
    String? query,
  }) => _bulletLibraryDao.search(roleCategory: roleCategory, query: query);

  @override
  Future<int> update(BulletLibraryItem item) => _bulletLibraryDao.update(item);

  @override
  Future<int> delete(int id) => _bulletLibraryDao.delete(id);
}
