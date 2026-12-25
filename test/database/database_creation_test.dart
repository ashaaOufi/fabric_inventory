import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:drift/drift.dart';
void main() {
  test('يجب إنشاء جداول قاعدة البيانات الاثني عشر', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());

    addTearDown(() async {
      await db.close();
    });

    final rows = await db.customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    ).get();

    final tableNames = rows
        .map((row) => row.read<String>('name'))
        .toSet();

    expect(
      tableNames,
      containsAll({
        'fabric_types',
        'patterns',
        'colors',
        'accessories',
        'stock_items',
        'movements',
        'images',
        'devices',
        'conflicts',
        'outbox',
        'backups',
        'sync_state',
      }),
    );
  });

  test('يجب تفعيل فحص المفاتيح الأجنبية في SQLite', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());

    addTearDown(() async {
      await db.close();
    });

    final result = await db.customSelect(
      'PRAGMA foreign_keys',
    ).getSingle();

    final enabled = result.read<int>('foreign_keys');

    expect(enabled, 1);
  });

  test('يجب رفض حركة مرتبطة بعنصر مخزون غير موجود', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());

    addTearDown(() async {
      await db.close();
    });

    await expectLater(
      db.into(db.movements).insert(
        MovementsCompanion.insert(
          id: 'movement-test',
          stockItemId: 'missing-stock-item',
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


  test('يجب منع إدخال عنصر مخزون برصيد سالب', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());

    addTearDown(() async {
      await db.close();
    });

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

    await expectLater(
    db.into(db.stockItems).insert(
      StockItemsCompanion.insert(
        id: 'stock-negative',
        kind: 'new',
        colorId: const Value('color-1'),
        quantity: const Value(-1),
      ),
    ),
    throwsA(anything),
    );
  });

  test('يجب رفض تركيبات عناصر المخزون غير الصحيحة', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());

    addTearDown(() async {
      await db.close();
    });

    await expectLater(
      db.into(db.stockItems).insert(
        StockItemsCompanion.insert(
          id: 'invalid-new',
          kind: 'new',
        ),
      ),
      throwsA(anything),
    );

    await db.into(db.accessories).insert(
      AccessoriesCompanion.insert(
        id: 'accessory-1',
        name: 'سحاب',
      ),
    );

    await expectLater(
      db.into(db.stockItems).insert(
        StockItemsCompanion.insert(
          id: 'invalid-accessory',
          kind: 'accessory',
        ),
      ),
      throwsA(anything),
    );
  });

  test('يجب منع تعديل وحذف سجل الحركات', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());

    addTearDown(() async {
      await db.close();
    });

    await db.into(db.fabricTypes).insert(
      FabricTypesCompanion.insert(
        id: 'fabric-trigger',
        name: 'قطن',
      ),
    );

    await db.into(db.patterns).insert(
      PatternsCompanion.insert(
        id: 'pattern-trigger',
        typeId: 'fabric-trigger',
        name: 'سادة',
      ),
    );

    await db.into(db.colors).insert(
      ColorsCompanion.insert(
        id: 'color-trigger',
        patternId: 'pattern-trigger',
        name: 'أبيض',
      ),
    );

    await db.into(db.stockItems).insert(
      StockItemsCompanion.insert(
        id: 'stock-trigger',
        kind: 'new',
        colorId: const Value('color-trigger'),
      ),
    );

    await db.into(db.movements).insert(
      MovementsCompanion.insert(
        id: 'movement-trigger',
        stockItemId: 'stock-trigger',
        type: 'add_new',
        qtyDelta: 1,
        observedBefore: 0,
        observedAfter: 1,
        occurredAt: DateTime.now(),
      ),
    );

    // محاولة تعديل الحركة
    await expectLater(
      db.customStatement(
        "UPDATE movements SET note = 'تعديل تجريبي' "
        "WHERE id = 'movement-trigger'",
      ),
      throwsA(anything),
    );

    // محاولة حذف الحركة
    await expectLater(
      db.customStatement(
        "DELETE FROM movements WHERE id = 'movement-trigger'",
      ),
      throwsA(anything),
    );

    // التأكد من أن الحركة الأصلية ما زالت موجودة
    final movement = await db.select(db.movements).get();

    expect(movement.length, 1);
    expect(movement.first.id, 'movement-trigger');
  });

  test('يجب إنشاء سجل مزامنة افتراضي واحد فقط', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());

    addTearDown(() async {
      await db.close();
    });

    final states = await db.select(db.syncState).get();

    expect(states.length, 1);
    expect(states.first.id, 1);
    expect(states.first.cursor, 0);
   expect(states.first.dataEpoch, null);
expect(states.first.lastSuccessAt, null);
  });
  test('يجب منع تكرار سجل المخزون الجديد للون نفسه', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());

    addTearDown(() async {
      await db.close();
    });

    await db.into(db.fabricTypes).insert(
      FabricTypesCompanion.insert(
        id: 'fabric-duplicate',
        name: 'قطن',
      ),
    );

    await db.into(db.patterns).insert(
      PatternsCompanion.insert(
        id: 'pattern-duplicate',
        typeId: 'fabric-duplicate',
        name: 'سادة',
      ),
    );

    await db.into(db.colors).insert(
      ColorsCompanion.insert(
        id: 'color-duplicate',
        patternId: 'pattern-duplicate',
        name: 'أبيض',
      ),
    );

    // إدخال سجل المخزون الأول: يجب أن ينجح.
    await db.into(db.stockItems).insert(
      StockItemsCompanion.insert(
        id: 'stock-new-1',
        kind: 'new',
        colorId: const Value('color-duplicate'),
      ),
    );

    // إدخال سجل ثانٍ للون نفسه والنوع نفسه: يجب أن يُرفض.
    await expectLater(
      db.into(db.stockItems).insert(
        StockItemsCompanion.insert(
          id: 'stock-new-2',
          kind: 'new',
          colorId: const Value('color-duplicate'),
        ),
      ),
      throwsA(anything),
    );
  });

  test('يجب منع تكرار سجل المخزون المستعمل للون نفسه', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());

    addTearDown(() async {
      await db.close();
    });

    await db.into(db.fabricTypes).insert(
      FabricTypesCompanion.insert(
        id: 'fabric-used-duplicate',
        name: 'قطن',
      ),
    );

    await db.into(db.patterns).insert(
      PatternsCompanion.insert(
        id: 'pattern-used-duplicate',
        typeId: 'fabric-used-duplicate',
        name: 'سادة',
      ),
    );

    await db.into(db.colors).insert(
      ColorsCompanion.insert(
        id: 'color-used-duplicate',
        patternId: 'pattern-used-duplicate',
        name: 'أبيض',
      ),
    );

    // إدخال سجل المخزون المستعمل الأول: يجب أن ينجح.
    await db.into(db.stockItems).insert(
      StockItemsCompanion.insert(
        id: 'stock-used-1',
        kind: 'used',
        colorId: const Value('color-used-duplicate'),
      ),
    );

    // إدخال سجل ثانٍ للون نفسه والنوع نفسه: يجب أن يُرفض.
    await expectLater(
      db.into(db.stockItems).insert(
        StockItemsCompanion.insert(
          id: 'stock-used-2',
          kind: 'used',
          colorId: const Value('color-used-duplicate'),
        ),
      ),
      throwsA(anything),
    );
  });

test('يجب إنشاء فهرس التفرد لسجلات المخزون الجديد', () async {
  final db = AppDatabase(executor: NativeDatabase.memory());

  addTearDown(() async {
    await db.close();
  });

  final indexes = await db.customSelect('''
    SELECT name
    FROM sqlite_master
    WHERE type = 'index'
      AND name = 'idx_stock_items_new_color_unique'
  ''').get();

  expect(indexes.length, 1);
});
  test('يجب منع تكرار سجل المخزون للإكسسوار نفسه', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());

    addTearDown(() async {
      await db.close();
    });

    await db.into(db.accessories).insert(
      AccessoriesCompanion.insert(
        id: 'accessory-duplicate',
        name: 'سحاب',
      ),
    );

    // إدخال سجل الإكسسوار الأول: يجب أن ينجح.
    await db.into(db.stockItems).insert(
      StockItemsCompanion.insert(
        id: 'stock-accessory-1',
        kind: 'accessory',
        accessoryId: const Value('accessory-duplicate'),
      ),
    );

    // إدخال سجل ثانٍ للإكسسوار نفسه: يجب أن يُرفض.
    await expectLater(
      db.into(db.stockItems).insert(
        StockItemsCompanion.insert(
          id: 'stock-accessory-2',
          kind: 'accessory',
          accessoryId: const Value('accessory-duplicate'),
        ),
      ),
      throwsA(anything),
    );
  });

test('يجب ترقية قاعدة البيانات من الإصدار 6 إلى 7 مع الحفاظ على البيانات', () async {
  final directory = await Directory.systemTemp.createTemp(
    'fabric_inventory_migration_',
  );

  final dbFile = File('${directory.path}/migration_test.sqlite');

  AppDatabase? oldDb;
  AppDatabase? newDb;

  addTearDown(() async {
    await newDb?.close();
    await oldDb?.close();
    await directory.delete(recursive: true);
  });

  // إنشاء قاعدة بيانات بالإصدار الحالي.
  oldDb = AppDatabase(
    executor: NativeDatabase(dbFile),
  );

  await oldDb.customSelect('PRAGMA user_version').getSingle();

  // إدخال بيانات فعلية لاختبار الحفاظ عليها.
  await oldDb.into(oldDb.fabricTypes).insert(
    FabricTypesCompanion.insert(
      id: 'migration-fabric',
      name: 'قطن',
    ),
  );

  await oldDb.into(oldDb.patterns).insert(
    PatternsCompanion.insert(
      id: 'migration-pattern',
      typeId: 'migration-fabric',
      name: 'سادة',
    ),
  );

  await oldDb.into(oldDb.colors).insert(
    ColorsCompanion.insert(
      id: 'migration-color',
      patternId: 'migration-pattern',
      name: 'أبيض',
    ),
  );

  await oldDb.into(oldDb.stockItems).insert(
    StockItemsCompanion.insert(
      id: 'migration-stock',
      kind: 'new',
      colorId: const Value('migration-color'),
      quantity: const Value(15),
    ),
  );

  await oldDb.customStatement(
    'UPDATE sync_state SET cursor = 25 WHERE id = 1',
  );

  // محاكاة بنية الإصدار السادس.
  await oldDb.customStatement(
    'DROP INDEX IF EXISTS idx_stock_items_used_color_unique',
  );

  await oldDb.customStatement(
    'DROP INDEX IF EXISTS idx_stock_items_accessory_unique',
  );

  await oldDb.customStatement('PRAGMA user_version = 6');

  // إغلاق قاعدة البيانات القديمة.
  await oldDb.close();
  oldDb = null;

  // فتح القاعدة مجدداً لتشغيل الترقية.
  newDb = AppDatabase(
    executor: NativeDatabase(dbFile),
  );

  final versionRow = await newDb.customSelect(
    'PRAGMA user_version',
  ).getSingle();

  expect(versionRow.read<int>('user_version'), 8);
  
  final cursorRow = await newDb.customSelect(
    'SELECT cursor FROM sync_state WHERE id = 1',
  ).getSingle();

  expect(cursorRow.read<int>('cursor'), 25);

  final stockItems = await newDb.select(newDb.stockItems).get();

  expect(stockItems.length, 1);
  expect(stockItems.first.id, 'migration-stock');
  expect(stockItems.first.quantity, 15);

  final indexRows = await newDb.customSelect('''
    SELECT name
    FROM sqlite_master
    WHERE type = 'index'
  ''').get();

  final indexNames = indexRows
      .map((row) => row.read<String>('name'))
      .toSet();

  expect(
    indexNames,
    containsAll([
      'idx_stock_items_new_color_unique',
      'idx_stock_items_used_color_unique',
      'idx_stock_items_accessory_unique',
    ]),
  );
});

}
