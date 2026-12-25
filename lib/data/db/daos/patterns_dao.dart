
import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/inventory_tables.dart';

part 'patterns_dao.g.dart';

@DriftAccessor(tables: [Patterns])
class PatternsDao extends DatabaseAccessor<AppDatabase>
    with _$PatternsDaoMixin {
  PatternsDao(super.db);

  /// جلب جميع النقشات غير المحذوفة.
  Future<List<Pattern>> getAll() {
    return (select(db.patterns)
          ..where((tbl) => tbl.deletedAt.isNull())
          ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.name),
          ]))
        .get();
  }

  /// جلب النقشات التابعة لنوع قماش معين.
  Future<List<Pattern>> getByTypeId(String typeId) {
    return (select(db.patterns)
          ..where((tbl) =>
              tbl.typeId.equals(typeId) &
              tbl.deletedAt.isNull())
          ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.name),
          ]))
        .get();
  }

  /// جلب نقشـة بواسطة المعرّف.
  Future<Pattern?> getById(String id) {
    return (select(db.patterns)
          ..where((tbl) => tbl.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
  }

  /// إضافة نقشـة جديدة.
  Future<int> insertPattern(PatternsCompanion entry) {
    return into(db.patterns).insert(entry);
  }

  /// تحديث بيانات نقشـة.
  Future<bool> updatePattern(PatternsCompanion entry) async {
    final rows = await (update(db.patterns)
          ..where((tbl) => tbl.id.equals(entry.id.value)))
        .write(entry);

    return rows > 0;
  }

  /// حذف منطقي للنقشـة.
  Future<int> softDelete(String id, DateTime deletedAt) {
    return (update(db.patterns)
          ..where((tbl) => tbl.id.equals(id)))
        .write(
      PatternsCompanion(
        deletedAt: Value(deletedAt),
      ),
    );
  }
}
