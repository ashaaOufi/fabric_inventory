import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/inventory_tables.dart';

part 'accessories_dao.g.dart';

@DriftAccessor(tables:[Accessories])
class AccessoriesDao extends DatabaseAccessor<AppDatabase>
    with _$AccessoriesDaoMixin {
  AccessoriesDao(super.db);

  // جلب جميع الإكسسوارات غير المحذوفة
  Future<List<Accessory>> getAll() {
    return (select(db.accessories)
          ..where((tbl) => tbl.deletedAt.isNull())
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.name)]))
        .get();
  }

  // البحث عن إكسسوار بواسطة المعرّف
  Future<Accessory?> getById(String id) {
    return (select(db.accessories)
          ..where((tbl) => tbl.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
  }

  // إضافة إكسسوار جديد
  Future<int> insertAccessory(
    AccessoriesCompanion accessory,
  ) {
    return into(db.accessories).insert(accessory);
  }

  // تحديث بيانات الإكسسوار
 Future<bool> updateAccessory(
  AccessoriesCompanion accessory,
) async {
  final rowsUpdated = await (update(db.accessories)
        ..where((tbl) => tbl.id.equals(accessory.id.value)))
      .write(accessory);

  return rowsUpdated > 0;
}

  // الحذف المنطقي
  Future<int> softDelete(
    String id,
    DateTime deletedAt,
  ) {
    return (update(db.accessories)
          ..where((tbl) => tbl.id.equals(id))
          ..where((tbl) => tbl.deletedAt.isNull()))
        .write(
      AccessoriesCompanion(
        deletedAt: Value(deletedAt),
        version: const Value.absent(),
      ),
    );
  }
}
