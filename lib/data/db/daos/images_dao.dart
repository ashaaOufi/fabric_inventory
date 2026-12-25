import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sync_tables.dart';

part 'images_dao.g.dart';

@DriftAccessor(tables: [Images])
class ImagesDao extends DatabaseAccessor<AppDatabase> with _$ImagesDaoMixin {
  ImagesDao(super.db);

  Future<List<Image>> getAll() {
    return (select(db.images)..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
        .get();
  }

  Future<Image?> getById(String id) {
    return (select(db.images)..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  // لمنع تخزين الصورة نفسها مرتين
  Future<Image?> getBySha256(String sha256) {
    return (select(db.images)..where((tbl) => tbl.sha256.equals(sha256)))
        .getSingleOrNull();
  }

  Future<List<Image>> getByUploadState(String uploadState) {
    return (select(db.images)
          ..where((tbl) => tbl.uploadState.equals(uploadState))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
        .get();
  }

  Future<int> insertImage(ImagesCompanion image) {
    return into(db.images).insert(image);
  }

  // حالة الرفع وحدها قابلة للتغيير، أما محتوى الصورة فثابت
  Future<bool> updateUploadState(String id, String uploadState) async {
    final updatedRows = await (update(db.images)
          ..where((tbl) => tbl.id.equals(id)))
        .write(ImagesCompanion(uploadState: Value(uploadState)));

    return updatedRows > 0;
  }

  // التأكد من عدم استخدام الصورة في أي عنصر مسؤولية الـ Repository
  Future<int> deleteImage(String id) {
    return (delete(db.images)..where((tbl) => tbl.id.equals(id))).go();
  }
}