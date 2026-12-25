
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/fabric_types_dao.dart';
import 'package:drift/drift.dart' show Value;
void main() {
  late AppDatabase db;
  late FabricTypesDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = FabricTypesDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('إضافة نوع قماش جديد', () async {
    await dao.insertType(
      FabricTypesCompanion.insert(
        id: 'fabric-1',
        name: 'قطن',
      ),
    );

    final result = await dao.getById('fabric-1');

    expect(result, isNotNull);
    expect(result!.name, 'قطن');
    expect(result.version, 1);
    expect(result.deletedAt, isNull);
  });

  test('جلب جميع أنواع الأقمشة غير المحذوفة', () async {
    await dao.insertType(
      FabricTypesCompanion.insert(
        id: 'fabric-1',
        name: 'قطن',
      ),
    );

    await dao.insertType(
      FabricTypesCompanion.insert(
        id: 'fabric-2',
        name: 'كتان',
      ),
    );

    final result = await dao.getAll();

    expect(result.length, 2);
    expect(result.map((e) => e.name), ['قطن', 'كتان']);
  });

  test('جلب نوع قماش بواسطة المعرّف', () async {
    await dao.insertType(
      FabricTypesCompanion.insert(
        id: 'fabric-1',
        name: 'قطن',
      ),
    );

    final result = await dao.getById('fabric-1');

    expect(result, isNotNull);
    expect(result!.id, 'fabric-1');
  });

  test('إرجاع null عند البحث عن معرّف غير موجود', () async {
    final result = await dao.getById('not-found');

    expect(result, isNull);
  });

  test('تحديث بيانات نوع القماش', () async {
    await dao.insertType(
      FabricTypesCompanion.insert(
        id: 'fabric-1',
        name: 'قطن',
      ),
    );

    final updated = await dao.updateType(
      FabricTypesCompanion(
        id: const Value('fabric-1'),
        name: const Value('قطن مصري'),
        version: const Value(2),
      ),
    );

    expect(updated, isTrue);

    final result = await dao.getById('fabric-1');

    expect(result!.name, 'قطن مصري');
    expect(result.version, 2);
  });

  test('الحذف المنطقي واستبعاد النوع من القائمة', () async {
    await dao.insertType(
      FabricTypesCompanion.insert(
        id: 'fabric-1',
        name: 'قطن',
      ),
    );

    final deleted = await dao.softDelete(
      'fabric-1',
      DateTime(2026, 12, 25),
    );

    expect(deleted, 1);

    final all = await dao.getAll();

    expect(all, isEmpty);

    // السجل لا يزال موجوداً في قاعدة البيانات.
    final result = await dao.getById('fabric-1');

    expect(result, isNotNull);
    expect(result!.deletedAt, isNotNull);
  });
}
