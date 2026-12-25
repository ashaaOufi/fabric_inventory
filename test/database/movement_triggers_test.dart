import 'dart:io';

import 'package:drift/drift.dart' show InsertMode, Value;
import 'package:drift/native.dart';
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/movements_dao.dart';
import 'package:flutter_test/flutter_test.dart';

MovementsCompanion movement({int qty = 1}) {
  return MovementsCompanion.insert(
    id: 'm-1',
    stockItemId: 's-1',
    type: 'acc_add',
    qtyDelta: qty,
    observedBefore: 0,
    observedAfter: qty,
    occurredAt: DateTime(2026, 12, 25),
  );
}

Future<void> seed(AppDatabase db) async {
  await db.into(db.accessories).insert(
        AccessoriesCompanion.insert(id: 'a-1', name: 'سحاب'),
      );
  await db.into(db.stockItems).insert(
        StockItemsCompanion.insert(
          id: 's-1',
          kind: 'accessory',
          accessoryId: const Value('a-1'),
        ),
      );
  await db.into(db.movements).insert(movement());
}

void main() {
  late AppDatabase db;
  late MovementsDao dao;

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = MovementsDao(db);
    await seed(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<bool> decide(String status) {
    return dao.applyServerDecision(id: 'm-1', status: status);
  }

  test('قبول حركة معلقة وكتابة رد الكمبيوتر', () async {
    final updated = await dao.applyServerDecision(
      id: 'm-1',
      status: 'accepted',
      ledgerBefore: 0,
      ledgerAfter: 1,
      serverSeq: 7,
      receivedAt: DateTime(2026, 12, 26),
    );

    expect(updated, isTrue);

    final result = await dao.getById('m-1');
    expect(result!.status, 'accepted');
    expect(result.ledgerAfter, 1);
    expect(result.serverSeq, 7);
    expect(result.receivedAt, DateTime(2026, 12, 26));
  });

  test('من المراجعة إلى القبول', () async {
    expect(await decide('review'), isTrue);
    expect(await decide('accepted'), isTrue);
  });

  test('الحركة المقبولة نهائية', () async {
    await decide('accepted');

    await expectLater(decide('rejected'), throwsA(anything));
  });

  test('الحركة المرفوضة نهائية', () async {
    await decide('rejected');

    await expectLater(decide('accepted'), throwsA(anything));
  });

  test('لا رجوع من المراجعة إلى الانتظار', () async {
    await decide('review');

    await expectLater(decide('pending'), throwsA(anything));
  });

  test('لا تُكتب حقول الكمبيوتر دون تغيير الحالة', () async {
    await expectLater(
      db.customStatement("UPDATE movements SET server_seq = 1"),
      throwsA(anything),
    );
  });

  test('لا يتغير المقدار مع القبول', () async {
    await expectLater(
      db.customStatement(
        "UPDATE movements SET status = 'accepted', qty_delta = 5",
      ),
      throwsA(anything),
    );
  });

  test('لا تتغير الحقول الفارغة الثابتة مع القبول', () async {
    await expectLater(
      db.customStatement(
        "UPDATE movements SET status = 'accepted', group_id = 'g-1'",
      ),
      throwsA(anything),
    );
  });

  test('منع استبدال حركة عبر REPLACE', () async {
    await expectLater(
      db.into(db.movements).insert(
            movement(qty: 9),
            mode: InsertMode.insertOrReplace,
          ),
      throwsA(anything),
    );

    expect((await dao.getById('m-1'))!.qtyDelta, 1);
  });

  test('قرار لحركة غير موجودة', () async {
    final updated = await dao.applyServerDecision(
      id: 'not-found',
      status: 'accepted',
    );

    expect(updated, isFalse);
  });

  test('الترقية من 7 إلى 8 تستبدل الـ Trigger وتحفظ الحركة', () async {
    final directory = await Directory.systemTemp.createTemp('fabric_v8_');
    final file = File('${directory.path}/db.sqlite');

    final oldDb = AppDatabase(executor: NativeDatabase(file));
    await seed(oldDb);
    await oldDb.customStatement('DROP TRIGGER prevent_movements_update');
    await oldDb.customStatement(
      'CREATE TRIGGER prevent_movements_update BEFORE UPDATE ON movements '
      "BEGIN SELECT RAISE(ABORT, 'old'); END",
    );
    await oldDb.customStatement('PRAGMA user_version = 7');
    await oldDb.close();

    final newDb = AppDatabase(executor: NativeDatabase(file));
    addTearDown(() async {
      await newDb.close();
      await directory.delete(recursive: true);
    });

    final updated = await MovementsDao(newDb)
        .applyServerDecision(id: 'm-1', status: 'accepted');

    expect(updated, isTrue);
    final version =
        await newDb.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 8);
  });
}