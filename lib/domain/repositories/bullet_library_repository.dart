import '../models/bullet_library_item.dart';

abstract interface class BulletLibraryRepository {
  Future<int> insert(BulletLibraryItem item);

  Future<BulletLibraryItem?> getById(int id);

  Future<List<BulletLibraryItem>> getAll();

  Future<List<BulletLibraryItem>> getByRoleCategory(String roleCategory);

  Future<List<BulletLibraryItem>> getBySkillTag(String skillTag);

  Future<List<BulletLibraryItem>> search({String? roleCategory, String? query});

  Future<int> update(BulletLibraryItem item);

  Future<int> delete(int id);
}
