import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/inventory_tables.dart';

part 'colors_dao.g.dart';

@DriftAccessor(tables: [Colors])
class ColorsDao extends DatabaseAccessor<AppDatabase>
    with _$ColorsDaoMixin {
  ColorsDao(super.db);

  Future<List<Color>> getAll() {
    return (select(db.colors)
          ..where((tbl) => tbl.deletedAt.isNull())
          ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.name),
          ]))
        .get();
  }

  Future<List<Color>> getByPatternId(String patternId) {
    return (select(db.colors)
          ..where((tbl) =>
              tbl.patternId.equals(patternId) &
              tbl.deletedAt.isNull())
          ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.name),
          ]))
        .get();
  }

  Future<Color?> getById(String id) {
    return (select(db.colors)
          ..where((tbl) => tbl.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<int> insertColor(ColorsCompanion entry) {
    return into(db.colors).insert(entry);
  }

  Future<bool> updateColor(ColorsCompanion entry) async {
    final rows = await (update(db.colors)
          ..where((tbl) => tbl.id.equals(entry.id.value)))
        .write(entry);

    return rows > 0;
  }

  Future<int> softDelete(String id, DateTime deletedAt) {
    return (update(db.colors)
          ..where((tbl) => tbl.id.equals(id)))
        .write(
      ColorsCompanion(
        deletedAt: Value(deletedAt),
      ),
    );
  }
}