import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sync_tables.dart';

part 'outbox_dao.g.dart';

@DriftAccessor(tables: [Outbox])
class OutboxDao extends DatabaseAccessor<AppDatabase>
    with _$OutboxDaoMixin {
  OutboxDao(super.db);

  // جلب جميع العمليات المعلّقة بترتيب ثابت.
  Future<List<OutboxData>> getPending() {
    return (select(db.outbox)
          ..where((tbl) => tbl.state.equals('pending'))
          ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.opId),
          ]))
        .get();
  }

  // جلب جميع العمليات.
  Future<List<OutboxData>> getAll() {
    return (select(db.outbox)
          ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.opId),
          ]))
        .get();
  }

  // البحث عن عملية بواسطة المعرّف.
  Future<OutboxData?> getById(String opId) {
    return (select(db.outbox)
          ..where((tbl) => tbl.opId.equals(opId))
          ..limit(1))
        .getSingleOrNull();
  }

  // إضافة عملية جديدة إلى قائمة الانتظار.
  Future<int> insertOperation(OutboxCompanion operation) {
    return into(db.outbox).insert(operation);
  }

  // تحديث بيانات عملية موجودة.
  Future<bool> updateOperation(OutboxCompanion operation) async {
    final updatedRows = await (update(db.outbox)
          ..where((tbl) => tbl.opId.equals(operation.opId.value)))
        .write(operation);

    return updatedRows > 0;
  }

  // حذف عملية بواسطة المعرّف.
  Future<int> deleteOperation(String opId) {
    return (delete(db.outbox)
          ..where((tbl) => tbl.opId.equals(opId)))
        .go();
  }
}