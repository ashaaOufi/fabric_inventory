import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sync_tables.dart';

part 'devices_dao.g.dart';

@DriftAccessor(tables: [Devices])
class DevicesDao extends DatabaseAccessor<AppDatabase>
    with _$DevicesDaoMixin {
  DevicesDao(super.db);

  // جلب جميع الأجهزة المرتبطة
  Future<List<Device>> getAll() {
    return (select(db.devices)
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.pairedAt),
          ]))
        .get();
  }

  // البحث عن جهاز بواسطة المعرّف
  Future<Device?> getById(String id) {
    return (select(db.devices)
          ..where((tbl) => tbl.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
  }

  // إضافة جهاز جديد
  Future<int> insertDevice(DevicesCompanion device) {
    return into(db.devices).insert(device);
  }

  Future<bool> updateDevice(DevicesCompanion device) async {
  final updatedRows = await (update(db.devices)
        ..where((tbl) => tbl.id.equals(device.id.value)))
      .write(device);

  return updatedRows > 0;
}
  // حذف جهاز مرتبط
  Future<int> deleteDevice(String id) {
    return (delete(db.devices)
          ..where((tbl) => tbl.id.equals(id)))
        .go();
  }
}