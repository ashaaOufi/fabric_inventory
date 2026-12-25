import 'package:drift/native.dart';
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/conflicts_dao.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ConflictsDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = ConflictsDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> add(String id, {String entityId = 'entity-1'}) {
    return dao.insertConflict(
      ConflictsCompanion.insert(
        id: id,
        entityId: entityId,
        kind: 'field_edit',
        localValue: '{"name":"أحمر"}',
        serverValue: '{"name":"خمري"}',
      ),
    );
  }

  test('إضافة تعارض وقراءته', () async {
    await add('c-1');

    final result = await dao.getById('c-1');

    expect(result, isNotNull);
    expect(result!.kind, 'field_edit');
    expect(result.localValue, '{"name":"أحمر"}');
    expect(result.serverValue, '{"name":"خمري"}');
    expect(result.resolvedAt, isNull);
  });

  test('إرجاع null لتعارض غير موجود', () async {
    expect(await dao.getById('not-found'), isNull);
  });

  test('جلب الجميع بترتيب المعرّف', () async {
    await add('c-2');
    await add('c-1');

    final result = await dao.getAll();

    expect(result.map((c) => c.id), ['c-1', 'c-2']);
  });

  test('جلب غير المحلولة فقط', () async {
    await add('c-1');
    await add('c-2');
    await dao.markResolved('c-1', DateTime(2026, 12, 25));

    final result = await dao.getUnresolved();

    expect(result.map((c) => c.id), ['c-2']);
  });

  test('جلب تعارضات عنصر معين', () async {
    await add('c-1');
    await add('c-2', entityId: 'entity-2');

    final result = await dao.getByEntityId('entity-2');

    expect(result.map((c) => c.id), ['c-2']);
  });

  test('لا يُعاد حل تعارض محلول', () async {
    await add('c-1');
    final first = DateTime(2026, 12, 25);

    expect(await dao.markResolved('c-1', first), isTrue);
    expect(await dao.markResolved('c-1', DateTime(2026, 12, 26)), isFalse);
    expect((await dao.getById('c-1'))!.resolvedAt, first);
  });

  test('فشل حل تعارض غير موجود', () async {
    final result = await dao.markResolved('not-found', DateTime(2026, 12, 25));

    expect(result, isFalse);
  });

  test('رفض تكرار المعرّف', () async {
    await add('c-1');

    await expectLater(add('c-1'), throwsA(anything));
  });
}