import 'package:drift/native.dart';
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/sync_state_dao.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late SyncStateDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = SyncStateDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('وجود السجل الافتراضي', () async {
    final state = await dao.getState();

    expect(state.id, 1);
    expect(state.cursor, 0);
    expect(state.dataEpoch, isNull);
    expect(state.lastSuccessAt, isNull);
  });

  test('تقديم المؤشر', () async {
    expect(await dao.advanceCursor(10), isTrue);
    expect((await dao.getState()).cursor, 10);
  });

  test('رفض إرجاع المؤشر', () async {
    await dao.advanceCursor(10);

    expect(await dao.advanceCursor(5), isFalse);
    expect((await dao.getState()).cursor, 10);
  });

  test('تسجيل وقت آخر نجاح', () async {
    final time = DateTime(2026, 12, 25, 21, 30);

    expect(await dao.markSuccess(time), isTrue);
    expect((await dao.getState()).lastSuccessAt, time);
  });

  test('بدء جيل بيانات جديد يصفر المؤشر', () async {
    await dao.advanceCursor(10);
    await dao.markSuccess(DateTime(2026, 12, 25));

    expect(await dao.startNewEpoch('epoch-2'), isTrue);

    final state = await dao.getState();
    expect(state.cursor, 0);
    expect(state.dataEpoch, 'epoch-2');
    expect(state.lastSuccessAt, isNull);
  });
}