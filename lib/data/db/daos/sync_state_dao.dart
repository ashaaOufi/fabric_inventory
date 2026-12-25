import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sync_tables.dart';

part 'sync_state_dao.g.dart';

@DriftAccessor(tables: [SyncState])
class SyncStateDao extends DatabaseAccessor<AppDatabase>
    with _$SyncStateDaoMixin {
  SyncStateDao(super.db);

  // السجل الوحيد، ويُنشأ تلقائياً عند فتح القاعدة
  Future<SyncStateData> getState() {
    return (select(db.syncState)..where((tbl) => tbl.id.equals(1)))
        .getSingle();
  }

  // المؤشر لا يرجع إلى الخلف
  Future<bool> advanceCursor(int cursor) async {
    final updatedRows = await (update(db.syncState)
          ..where((tbl) =>
              tbl.id.equals(1) & tbl.cursor.isSmallerOrEqualValue(cursor)))
        .write(SyncStateCompanion(cursor: Value(cursor)));

    return updatedRows > 0;
  }

  Future<bool> markSuccess(DateTime time) async {
    final updatedRows = await (update(db.syncState)
          ..where((tbl) => tbl.id.equals(1)))
        .write(SyncStateCompanion(lastSuccessAt: Value(time)));

    return updatedRows > 0;
  }

  // جيل بيانات جديد (بعد استعادة نسخة) يبدأ المزامنة من الصفر
  Future<bool> startNewEpoch(String dataEpoch) async {
    final updatedRows = await (update(db.syncState)
          ..where((tbl) => tbl.id.equals(1)))
        .write(
      SyncStateCompanion(
        cursor: const Value(0),
        dataEpoch: Value(dataEpoch),
        lastSuccessAt: const Value(null),
      ),
    );

    return updatedRows > 0;
  }
}