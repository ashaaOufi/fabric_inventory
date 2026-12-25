import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/repositories/inventory_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  InventoryRepository repo(DeviceRole role, {String Function()? newId}) {
    return InventoryRepository(
      db,
      role: role,
      deviceId: 'device-1',
      newId: newId,
    );
  }

  Future<int> quantity(String id) async {
    return (await db.stockItemsDao.getQuantity(id))!;
  }

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());

    await db.into(db.fabricTypes).insert(
          FabricTypesCompanion.insert(id: 't-1', name: 'قطن'),
        );
    await db.into(db.patterns).insert(
          PatternsCompanion.insert(id: 'p-1', typeId: 't-1', name: 'سادة'),
        );
    await db.into(db.colors).insert(
          ColorsCompanion.insert(id: 'c-1', patternId: 'p-1', name: 'أبيض'),
        );
    await db.into(db.accessories).insert(
          AccessoriesCompanion.insert(id: 'a-1', name: 'سحاب'),
        );

    for (final kind in ['new', 'used']) {
      await db.into(db.stockItems).insert(
            StockItemsCompanion.insert(
              id: 's-$kind',
              kind: kind,
              colorId: const Value('c-1'),
            ),
          );
    }
    await db.into(db.stockItems).insert(
          StockItemsCompanion.insert(
            id: 's-accessory',
            kind: 'accessory',
            accessoryId: const Value('a-1'),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  test('حركة الكمبيوتر تُقبل فوراً دون Outbox', () async {
    final result = await repo(DeviceRole.server)
        .changeQuantity(stockItemId: 's-new', delta: 5);

    expect(result.status, 'accepted');
    expect(result.ledgerBefore, 0);
    expect(result.ledgerAfter, 5);
    expect(result.serverSeq, 1);
    expect(await quantity('s-new'), 5);
    expect((await db.stockItemsDao.getById('s-new'))!.lastSeq, 1);
    expect(await db.outboxDao.getAll(), isEmpty);
  });

  test('الرقم التسلسلي يتزايد عبر العناصر', () async {
    final server = repo(DeviceRole.server);

    await server.changeQuantity(stockItemId: 's-new', delta: 1);
    final second =
        await server.changeQuantity(stockItemId: 's-used', delta: 1);

    expect(second.serverSeq, 2);
  });

  test('حركة الموبايل معلقة وتدخل Outbox', () async {
    final result = await repo(DeviceRole.client)
        .changeQuantity(stockItemId: 's-new', delta: 3);

    expect(result.status, 'pending');
    expect(result.ledgerAfter, isNull);
    expect(result.serverSeq, isNull);
    expect(await quantity('s-new'), 3);

    final operations = await db.outboxDao.getPending();
    expect(operations.length, 1);

    final payload = jsonDecode(operations.single.payload) as Map;
    expect(payload['id'], result.id);
    expect(payload['qtyDelta'], 3);
  });

  test('منع الرصيد السالب دون أي أثر', () async {
    final client = repo(DeviceRole.client);

    await expectLater(
      client.changeQuantity(stockItemId: 's-new', delta: -1),
      throwsA(isA<InsufficientStockException>()),
    );

    expect(await quantity('s-new'), 0);
    expect(await db.movementsDao.getAll(), isEmpty);
    expect(await db.outboxDao.getAll(), isEmpty);
  });

  test('رفض المقدار صفر', () async {
    await expectLater(
      repo(DeviceRole.server).changeQuantity(stockItemId: 's-new', delta: 0),
      throwsArgumentError,
    );
  });

  test('رفض عنصر غير موجود', () async {
    await expectLater(
      repo(DeviceRole.server).changeQuantity(stockItemId: 'x', delta: 1),
      throwsA(isA<StockItemNotFoundException>()),
    );
  });

  test('نوع الحركة يتبع نوع المخزون', () async {
    final server = repo(DeviceRole.server);
    final types = <String>[];

    for (final id in ['s-new', 's-used', 's-accessory']) {
      for (final delta in [2, -1]) {
        final result =
            await server.changeQuantity(stockItemId: id, delta: delta);
        types.add(result.type);
      }
    }

    expect(types, [
      'add_new',
      'remove_new',
      'used_add',
      'used_remove',
      'acc_add',
      'acc_remove',
    ]);
  });

  test('فشل Outbox يلغي الحركة والرصيد', () async {
    await db.outboxDao.insertOperation(
      OutboxCompanion.insert(opId: 'op-1', payload: '{}'),
    );
    final ids = ['m-1', 'op-1'].iterator;
    final client = repo(
      DeviceRole.client,
      newId: () => (ids..moveNext()).current,
    );

    await expectLater(
      client.changeQuantity(stockItemId: 's-new', delta: 1),
      throwsA(anything),
    );

    expect(await quantity('s-new'), 0);
    expect(await db.movementsDao.getAll(), isEmpty);
  });

  test('إخراجان متزامنان لآخر توب: ينجح واحد فقط', () async {
    final server = repo(DeviceRole.server);
    await server.changeQuantity(stockItemId: 's-new', delta: 1);

    Future<bool> takeOne() async {
      try {
        await server.changeQuantity(stockItemId: 's-new', delta: -1);
        return true;
      } on InsufficientStockException {
        return false;
      }
    }

    final results = await Future.wait([takeOne(), takeOne()]);

    expect(results.where((ok) => ok).length, 1);
    expect(await quantity('s-new'), 0);
  });
}