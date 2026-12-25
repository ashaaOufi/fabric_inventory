
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;

import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/stock_items_dao.dart';

void main() {
  late AppDatabase db;
  late StockItemsDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = StockItemsDao(db);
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

    await db.into(db.accessories).insert(
      AccessoriesCompanion.insert(
        id: 'accessory-1',
        name: 'سحاب',
      ),
    );
  }

  test('إضافة سجل مخزون جديد', () async {
    await insertBaseData();

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-1',
        kind: 'new',
        colorId: const Value('color-1'),
        quantity: const Value(10),
      ),
    );

    final result = await dao.getById('stock-1');

    expect(result, isNotNull);
    expect(result!.kind, 'new');
    expect(result.quantity, 10);
    expect(result.lastSeq, 0);
  });

  test('جلب جميع سجلات المخزون', () async {
    await insertBaseData();

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-1',
        kind: 'new',
        colorId: const Value('color-1'),
      ),
    );

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-2',
        kind: 'accessory',
        accessoryId: const Value('accessory-1'),
      ),
    );

    final result = await dao.getAll();

    expect(result.length, 2);
    expect(
      result.map((e) => e.id).toSet(),
      {'stock-1', 'stock-2'},
    );
  });

  test('البحث عن سجل مخزون بواسطة المعرّف', () async {
    await insertBaseData();

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-1',
        kind: 'new',
        colorId: const Value('color-1'),
      ),
    );

    final result = await dao.getById('stock-1');

    expect(result, isNotNull);
    expect(result!.id, 'stock-1');
  });

  test('إرجاع null عند البحث عن سجل غير موجود', () async {
    final result = await dao.getById('not-found');

    expect(result, isNull);
  });

  test('جلب سجلات المخزون حسب النوع', () async {
    await insertBaseData();

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-new',
        kind: 'new',
        colorId: const Value('color-1'),
      ),
    );

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-accessory',
        kind: 'accessory',
        accessoryId: const Value('accessory-1'),
      ),
    );

    final result = await dao.getByKind('new');

    expect(result.length, 1);
    expect(result.first.id, 'stock-new');
  });

  test('جلب المخزون حسب اللون', () async {
    await insertBaseData();

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-new',
        kind: 'new',
        colorId: const Value('color-1'),
      ),
    );

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-used',
        kind: 'used',
        colorId: const Value('color-1'),
      ),
    );

    final result = await dao.getByColorId('color-1');

    expect(result.length, 2);
    expect(
      result.map((e) => e.id).toSet(),
      {'stock-new', 'stock-used'},
    );
  });

  test('جلب سجل المخزون حسب الإكسسوار', () async {
    await insertBaseData();

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-accessory',
        kind: 'accessory',
        accessoryId: const Value('accessory-1'),
      ),
    );

    final result = await dao.getByAccessoryId('accessory-1');

    expect(result, isNotNull);
    expect(result!.id, 'stock-accessory');
  });

  test('إرجاع null عند عدم وجود سجل للإكسسوار', () async {
    final result = await dao.getByAccessoryId('not-found');

    expect(result, isNull);
  });

  test('قراءة الكمية الحالية', () async {
    await insertBaseData();

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-1',
        kind: 'new',
        colorId: const Value('color-1'),
        quantity: const Value(25),
      ),
    );

    final quantity = await dao.getQuantity('stock-1');

    expect(quantity, 25);
  });

  test('إرجاع null عند قراءة كمية سجل غير موجود', () async {
    final quantity = await dao.getQuantity('not-found');

    expect(quantity, isNull);
  });

  test('تحديث بيانات سجل المخزون دون تغيير الرصيد', () async {
    await insertBaseData();

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-1',
        kind: 'new',
        colorId: const Value('color-1'),
        quantity: const Value(10),
      ),
    );

    final updated = await dao.updateStockItem(
      StockItemsCompanion(
        id: const Value('stock-1'),
        kind: const Value('new'),
      ),
    );

    expect(updated, isTrue);

    final result = await dao.getById('stock-1');

    expect(result!.quantity, 10);
  });

  test('رفض تعديل الكمية من خلال updateStockItem', () async {
    await insertBaseData();

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-1',
        kind: 'new',
        colorId: const Value('color-1'),
      ),
    );

    await expectLater(
      dao.updateStockItem(
        StockItemsCompanion(
          id: const Value('stock-1'),
          quantity: const Value(50),
        ),
      ),
      throwsArgumentError,
    );

    final result = await dao.getById('stock-1');

    expect(result!.quantity, 0);
  });

  test('رفض تعديل lastSeq من خلال updateStockItem', () async {
    await insertBaseData();

    await dao.insertStockItem(
      StockItemsCompanion.insert(
        id: 'stock-1',
        kind: 'new',
        colorId: const Value('color-1'),
      ),
    );

    await expectLater(
      dao.updateStockItem(
        StockItemsCompanion(
          id: const Value('stock-1'),
          lastSeq: const Value(10),
        ),
      ),
      throwsArgumentError,
    );

    final result = await dao.getById('stock-1');

    expect(result!.lastSeq, 0);
  });
}
