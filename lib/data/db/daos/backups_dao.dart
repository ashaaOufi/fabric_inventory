import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sync_tables.dart';

part 'backups_dao.g.dart';

@DriftAccessor(tables: [Backups])
class BackupsDao extends DatabaseAccessor<AppDatabase>
    with _$BackupsDaoMixin {
  BackupsDao(super.db);

  // الأحدث أولاً
  Future<List<Backup>> getAll() {
    return (select(db.backups)
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]))
        .get();
  }

  Future<Backup?> getById(String id) {
    return (select(db.backups)..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<Backup?> getLatest() {
    return (select(db.backups)
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<int> insertBackup(BackupsCompanion backup) {
    return into(db.backups).insert(backup);
  }

  Future<bool> markVerified(String id, DateTime verifiedAt) async {
    final updatedRows = await (update(db.backups)
          ..where((tbl) => tbl.id.equals(id)))
        .write(BackupsCompanion(verifiedAt: Value(verifiedAt)));

    return updatedRows > 0;
  }

  // يحذف السجل فقط، أما ملف النسخة فمسؤولية الـ Repository
  Future<int> deleteBackup(String id) {
    return (delete(db.backups)..where((tbl) => tbl.id.equals(id))).go();
  }
}