
import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/inventory_tables.dart';

part 'fabric_types_dao.g.dart';

@DriftAccessor(tables: [FabricTypes])
class FabricTypesDao extends DatabaseAccessor<AppDatabase>
    with _$FabricTypesDaoMixin {
  FabricTypesDao(super.db);

  Future<List<FabricType>> getAll() {
    return (select(db.fabricTypes)
          ..where((tbl) => tbl.deletedAt.isNull())
          ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.name),
          ]))
        .get();
  }

  Future<FabricType?> getById(String id) {
    return (select(db.fabricTypes)
          ..where((tbl) => tbl.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<int> insertType(FabricTypesCompanion entry) {
    return into(db.fabricTypes).insert(entry);
  }

  Future<bool> updateType(FabricTypesCompanion entry) async {
    final rows = await (update(db.fabricTypes)
          ..where((tbl) => tbl.id.equals(entry.id.value)))
        .write(entry);

    return rows > 0;
  }

  Future<int> softDelete(String id, DateTime deletedAt) {
    return (update(db.fabricTypes)
          ..where((tbl) => tbl.id.equals(id)))
        .write(
      FabricTypesCompanion(
        deletedAt: Value(deletedAt),
      ),
    );
  }
}
