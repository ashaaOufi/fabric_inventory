import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/outbox_dao.dart';

void main() {
  late AppDatabase db;
  late OutboxDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = OutboxDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('إضافة عملية جديدة', () async {
    await dao.insertOperation(
      OutboxCompanion.insert(
        opId: 'op-1',
        payload: '{"type":"add_new","quantity":5}',
      ),
    );

    final result = await dao.getById('op-1');

    expect(result, isNotNull);
    expect(result!.opId, 'op-1');
    expect(result.payload, '{"type":"add_new","quantity":5}');
    expect(result.state, 'pending');
    expect(result.attempts, 0);
    expect(result.lastError, isNull);
  });

  test('جلب العمليات المعلّقة فقط', () async {
    await dao.insertOperation(
      OutboxCompanion.insert(
        opId: 'op-1',
        payload: '{"type":"add_new"}',
      ),
    );

    await dao.insertOperation(
      OutboxCompanion.insert(
        opId: 'op-2',
        payload: '{"type":"remove_new"}',
        state: const Value('completed'),
      ),
    );

    final result = await dao.getPending();

    expect(result.length, 1);
    expect(result.first.opId, 'op-1');
  });

  test('ترتيب العمليات المعلّقة حسب المعرّف', () async {
    await dao.insertOperation(
      OutboxCompanion.insert(
        opId: 'op-3',
        payload: '{}',
      ),
    );

    await dao.insertOperation(
      OutboxCompanion.insert(
        opId: 'op-1',
        payload: '{}',
      ),
    );

    await dao.insertOperation(
      OutboxCompanion.insert(
        opId: 'op-2',
        payload: '{}',
      ),
    );

    final result = await dao.getPending();

    expect(
      result.map((item) => item.opId).toList(),
      ['op-1', 'op-2', 'op-3'],
    );
  });

  test('جلب جميع العمليات', () async {
    await dao.insertOperation(
      OutboxCompanion.insert(
        opId: 'op-1',
        payload: '{}',
      ),
    );

    await dao.insertOperation(
      OutboxCompanion.insert(
        opId: 'op-2',
        payload: '{}',
        state: const Value('completed'),
      ),
    );

    final result = await dao.getAll();

    expect(result.length, 2);
  });

  test('البحث عن عملية بواسطة المعرّف', () async {
    await dao.insertOperation(
      OutboxCompanion.insert(
        opId: 'op-1',
        payload: '{"quantity":10}',
      ),
    );

    final result = await dao.getById('op-1');

    expect(result, isNotNull);
    expect(result!.payload, '{"quantity":10}');
  });

  test('إرجاع null عند البحث عن عملية غير موجودة', () async {
    final result = await dao.getById('not-found');

    expect(result, isNull);
  });

  test('تحديث حالة العملية وعدد المحاولات والخطأ', () async {
    await dao.insertOperation(
      OutboxCompanion.insert(
        opId: 'op-1',
        payload: '{}',
      ),
    );

    final updated = await dao.updateOperation(
      OutboxCompanion(
        opId: const Value('op-1'),
        state: const Value('failed'),
        attempts: const Value(2),
        lastError: const Value('Connection failed'),
      ),
    );

    expect(updated, isTrue);

    final result = await dao.getById('op-1');

    expect(result!.state, 'failed');
    expect(result.attempts, 2);
    expect(result.lastError, 'Connection failed');
  });

  test('عدم نجاح التحديث لعملية غير موجودة', () async {
    final updated = await dao.updateOperation(
      OutboxCompanion(
        opId: const Value('not-found'),
        state: const Value('failed'),
      ),
    );

    expect(updated, isFalse);
  });

  test('حذف عملية بواسطة المعرّف', () async {
    await dao.insertOperation(
      OutboxCompanion.insert(
        opId: 'op-1',
        payload: '{}',
      ),
    );

    final deleted = await dao.deleteOperation('op-1');

    expect(deleted, 1);
    expect(await dao.getById('op-1'), isNull);
  });

  test('عدم حذف عملية غير موجودة', () async {
    final deleted = await dao.deleteOperation('not-found');

    expect(deleted, 0);
  });
}