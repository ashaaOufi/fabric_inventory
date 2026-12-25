
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/movements_dao.dart';

void main() {
  late AppDatabase db;
  late MovementsDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = MovementsDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> insertBaseData() async {
    await db.into(db.fabricTypes).insert(
      FabricTypesCompanion.insert(
        id: 'fabric-1',
        name: 'قطن',
      ),
    );

    await db.into(db.patterns).insert(
      PatternsCompanion.insert(
        id: 'pattern-1',
        typeId: 'fabric-1',
        name: 'سادة',
      ),
    );

    await db.into(db.colors).insert(
      ColorsCompanion.insert(
        id: 'color-1',
        patternId: 'pattern-1',
        name: 'أبيض',
      ),
    );

    await db.into(db.stockItems).insert(
      StockItemsCompanion.insert(
        id: 'stock-1',
        kind: 'new',
        colorId: const Value('color-1'),
      ),
    );

    await db.into(db.stockItems).insert(
      StockItemsCompanion.insert(
        id: 'stock-2',
        kind: 'used',
        colorId: const Value('color-1'),
      ),
    );
  }

  Future<void> insertMovement({
    required String id,
    String stockItemId = 'stock-1',
    String type = 'add_new',
    int qtyDelta = 5,
    String status = 'pending',
    String? deviceId,
    DateTime? occurredAt,
  }) async {
    await dao.insertMovement(
      MovementsCompanion.insert(
        id: id,
        stockItemId: stockItemId,
        type: type,
        qtyDelta: qtyDelta,
        observedBefore: 0,
        observedAfter: qtyDelta,
        status: Value(status),
        deviceId: Value(deviceId),
        occurredAt: occurredAt ?? DateTime(2026, 12, 25),
      ),
    );
  }

  test('إضافة حركة جديدة', () async {
    await insertBaseData();

    await insertMovement(id: 'movement-1');

    final result = await dao.getById('movement-1');

    expect(result, isNotNull);
    expect(result!.stockItemId, 'stock-1');
    expect(result.type, 'add_new');
    expect(result.qtyDelta, 5);
    expect(result.status, 'pending');
  });

  test('جلب جميع الحركات', () async {
    await insertBaseData();

    await insertMovement(
      id: 'movement-1',
      occurredAt: DateTime(2026, 12, 20),
    );

    await insertMovement(
      id: 'movement-2',
      occurredAt: DateTime(2026, 12, 25),
    );

    final result = await dao.getAll();

    expect(result.length, 2);
    expect(result.first.id, 'movement-2');
    expect(result.last.id, 'movement-1');
  });

  test('البحث عن حركة بواسطة المعرّف', () async {
    await insertBaseData();
    await insertMovement(id: 'movement-1');

    final result = await dao.getById('movement-1');

    expect(result, isNotNull);
    expect(result!.id, 'movement-1');
  });

  test('إرجاع null عند البحث عن حركة غير موجودة', () async {
    final result = await dao.getById('not-found');

    expect(result, isNull);
  });

  test('جلب الحركات التابعة لعنصر مخزون معين', () async {
    await insertBaseData();

    await insertMovement(id: 'movement-1');

    await insertMovement(
      id: 'movement-2',
      stockItemId: 'stock-2',
    );

    final result = await dao.getByStockItemId('stock-1');

    expect(result.length, 1);
    expect(result.first.id, 'movement-1');
  });

  test('ترتيب حركات عنصر المخزون من الأحدث إلى الأقدم', () async {
    await insertBaseData();

    await insertMovement(
      id: 'movement-old',
      occurredAt: DateTime(2026, 12, 20),
    );

    await insertMovement(
      id: 'movement-new',
      occurredAt: DateTime(2026, 12, 25),
    );

    final result = await dao.getByStockItemId('stock-1');

    expect(result.length, 2);
    expect(result.first.id, 'movement-new');
    expect(result.last.id, 'movement-old');
  });

  test('جلب الحركات حسب الحالة', () async {
    await insertBaseData();

    await insertMovement(
      id: 'movement-pending',
      status: 'pending',
    );

    await insertMovement(
      id: 'movement-accepted',
      status: 'accepted',
    );

    final result = await dao.getByStatus('accepted');

    expect(result.length, 1);
    expect(result.first.id, 'movement-accepted');
  });

  test('جلب الحركات حسب النوع', () async {
    await insertBaseData();

    await insertMovement(
      id: 'movement-add',
      type: 'add_new',
    );

    await insertMovement(
      id: 'movement-remove',
      type: 'remove_new',
      qtyDelta: -2,
    );

    final result = await dao.getByType('remove_new');

    expect(result.length, 1);
    expect(result.first.id, 'movement-remove');
  });

  test('جلب الحركات حسب الجهاز', () async {
    await insertBaseData();

    await insertMovement(
      id: 'movement-device-1',
      deviceId: 'device-1',
    );

    await insertMovement(
      id: 'movement-device-2',
      deviceId: 'device-2',
    );

    final result = await dao.getByDeviceId('device-1');

    expect(result.length, 1);
    expect(result.first.id, 'movement-device-1');
  });

  test('رفض إضافة حركة مرتبطة بمخزون غير موجود', () async {
    await expectLater(
      dao.insertMovement(
        MovementsCompanion.insert(
          id: 'movement-invalid',
          stockItemId: 'missing-stock',
          type: 'add_new',
          qtyDelta: 1,
          observedBefore: 0,
          observedAfter: 1,
          occurredAt: DateTime.now(),
        ),
      ),
      throwsA(anything),
    );
  });

  test('رفض إضافة حركة بقيمة تغير صفرية', () async {
    await insertBaseData();

    await expectLater(
      insertMovement(
        id: 'movement-zero',
        qtyDelta: 0,
      ),
      throwsA(anything),
    );
  });

  test('رفض تعديل الحركة بعد إضافتها', () async {
    await insertBaseData();
    await insertMovement(id: 'movement-immutable');

    await expectLater(
      db.customStatement(
        "UPDATE movements SET note = 'تعديل' "
        "WHERE id = 'movement-immutable'",
      ),
      throwsA(anything),
    );

    final result = await dao.getById('movement-immutable');

    expect(result, isNotNull);
    expect(result!.note, isNull);
  });

  test('رفض حذف الحركة بعد إضافتها', () async {
    await insertBaseData();
    await insertMovement(id: 'movement-immutable');

    await expectLater(
      db.customStatement(
        "DELETE FROM movements "
        "WHERE id = 'movement-immutable'",
      ),
      throwsA(anything),
    );

    final result = await dao.getById('movement-immutable');

    expect(result, isNotNull);
  });
}
