
import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/inventory_tables.dart';

part 'movements_dao.g.dart';

@DriftAccessor(tables: [Movements])
class MovementsDao extends DatabaseAccessor<AppDatabase>
    with _$MovementsDaoMixin {
  MovementsDao(super.db);

  // جلب جميع الحركات، الأحدث أولاً
  Future<List<Movement>> getAll() {
    return (select(db.movements)
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.occurredAt),
          ]))
        .get();
  }

  // البحث عن حركة بواسطة المعرّف
  Future<Movement?> getById(String id) {
    return (select(db.movements)
          ..where((tbl) => tbl.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
  }

  // جلب حركات عنصر مخزون معين
  Future<List<Movement>> getByStockItemId(String stockItemId) {
    return (select(db.movements)
          ..where((tbl) => tbl.stockItemId.equals(stockItemId))
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.occurredAt),
          ]))
        .get();
  }

  // جلب الحركات حسب الحالة
  Future<List<Movement>> getByStatus(String status) {
    return (select(db.movements)
          ..where((tbl) => tbl.status.equals(status))
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.occurredAt),
          ]))
        .get();
  }

  // جلب الحركات حسب نوع الحركة
  Future<List<Movement>> getByType(String type) {
    return (select(db.movements)
          ..where((tbl) => tbl.type.equals(type))
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.occurredAt),
          ]))
        .get();
  }

  // جلب الحركات التابعة لجهاز معين
  Future<List<Movement>> getByDeviceId(String deviceId) {
    return (select(db.movements)
          ..where((tbl) => tbl.deviceId.equals(deviceId))
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.occurredAt),
          ]))
        .get();
  }

  // إضافة حركة جديدة فقط
  Future<int> insertMovement(MovementsCompanion movement) {
    return into(db.movements).insert(movement);
  }

    // تسجيل رد الكمبيوتر، والـ Trigger يرفض أي انتقال غير مسموح
  Future<bool> applyServerDecision({
    required String id,
    required String status,
    int? ledgerBefore,
    int? ledgerAfter,
    int? serverSeq,
    DateTime? receivedAt,
  }) async {
    final updatedRows = await (update(db.movements)
          ..where((tbl) => tbl.id.equals(id)))
        .write(
      MovementsCompanion(
        status: Value(status),
        ledgerBefore: Value.absentIfNull(ledgerBefore),
        ledgerAfter: Value.absentIfNull(ledgerAfter),
        serverSeq: Value.absentIfNull(serverSeq),
        receivedAt: Value.absentIfNull(receivedAt),
      ),
    );

    return updatedRows > 0;
  }

    Future<int> getMaxServerSeq() async {
    final maxSeq = db.movements.serverSeq.max();
    final row = await (selectOnly(db.movements)..addColumns([maxSeq]))
        .getSingle();

    return row.read(maxSeq) ?? 0;
  }
  
}
