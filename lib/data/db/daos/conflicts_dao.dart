import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sync_tables.dart';

part 'conflicts_dao.g.dart';

@DriftAccessor(tables: [Conflicts])
class ConflictsDao extends DatabaseAccessor<AppDatabase>
    with _$ConflictsDaoMixin {
  ConflictsDao(super.db);

  Future<List<Conflict>> getAll() {
    return (select(db.conflicts)
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
        .get();
  }

  // التعارضات التي تنتظر قرار المستخدم
  Future<List<Conflict>> getUnresolved() {
    return (select(db.conflicts)
          ..where((tbl) => tbl.resolvedAt.isNull())
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
        .get();
  }

  Future<Conflict?> getById(String id) {
    return (select(db.conflicts)..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<Conflict>> getByEntityId(String entityId) {
    return (select(db.conflicts)
          ..where((tbl) => tbl.entityId.equals(entityId))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
        .get();
  }

  Future<int> insertConflict(ConflictsCompanion conflict) {
    return into(db.conflicts).insert(conflict);
  }

  // يُغلق التعارض مرة واحدة فقط، ولا يغيّر وقت حل سابق
  Future<bool> markResolved(String id, DateTime resolvedAt) async {
    final updatedRows = await (update(db.conflicts)
          ..where((tbl) => tbl.id.equals(id) & tbl.resolvedAt.isNull()))
        .write(ConflictsCompanion(resolvedAt: Value(resolvedAt)));

    return updatedRows > 0;
  }
}