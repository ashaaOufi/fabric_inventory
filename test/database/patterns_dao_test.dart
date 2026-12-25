
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/patterns_dao.dart';

void main() {
  late AppDatabase db;
  late PatternsDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = PatternsDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> insertFabricType() async {
    await db.into(db.fabricTypes).insert(
      FabricTypesCompanion.insert(
        id: 'fabric-1',
        name: 'قطن',
      ),
    );
  }

  test('إضافة نقشة جديدة', () async {
    await insertFabricType();

    await dao.insertPattern(
      PatternsCompanion.insert(
        id: 'pattern-1',
        typeId: 'fabric-1',
        name: 'سادة',
      ),
    );

    final result = await dao.getById('pattern-1');

    expect(result, isNotNull);
    expect(result!.name, 'سادة');
    expect(result.typeId, 'fabric-1');
    expect(result.version, 1);
  });

  test('جلب جميع النقشات غير المحذوفة', () async {
    await insertFabricType();

    await dao.insertPattern(
      PatternsCompanion.insert(
        id: 'pattern-1',
        typeId: 'fabric-1',
        name: 'سادة',
      ),
    );

    await dao.insertPattern(
      PatternsCompanion.insert(
        id: 'pattern-2',
        typeId: 'fabric-1',
        name: 'مخطط',
      ),
    );

    final result = await dao.getAll();

    expect(result.length, 2);
    expect(
      result.map((e) => e.id).toSet(),
      {'pattern-1', 'pattern-2'},
    );
  });

  test('جلب النقشات التابعة لنوع قماش معين فقط', () async {
    await insertFabricType();

    await db.into(db.fabricTypes).insert(
      FabricTypesCompanion.insert(
        id: 'fabric-2',
        name: 'كتان',
      ),
    );

    await dao.insertPattern(
      PatternsCompanion.insert(
        id: 'pattern-1',
        typeId: 'fabric-1',
        name: 'سادة',
      ),
    );

    await dao.insertPattern(
      PatternsCompanion.insert(
        id: 'pattern-2',
        typeId: 'fabric-2',
        name: 'مخطط',
      ),
    );

    final result = await dao.getByTypeId('fabric-1');

    expect(result.length, 1);
    expect(result.first.id, 'pattern-1');
  });

  test('جلب نقشة بواسطة المعرّف', () async {
    await insertFabricType();

    await dao.insertPattern(
      PatternsCompanion.insert(
        id: 'pattern-1',
        typeId: 'fabric-1',
        name: 'سادة',
      ),
    );

    final result = await dao.getById('pattern-1');

    expect(result, isNotNull);
    expect(result!.id, 'pattern-1');
  });

  test('إرجاع null عند البحث عن نقشة غير موجودة', () async {
    final result = await dao.getById('not-found');

    expect(result, isNull);
  });

  test('تحديث بيانات النقشة', () async {
    await insertFabricType();

    await dao.insertPattern(
      PatternsCompanion.insert(
        id: 'pattern-1',
        typeId: 'fabric-1',
        name: 'سادة',
      ),
    );

    final updated = await dao.updatePattern(
      PatternsCompanion(
        id: const Value('pattern-1'),
        name: const Value('مخطط'),
        version: const Value(2),
      ),
    );

    expect(updated, isTrue);

    final result = await dao.getById('pattern-1');

    expect(result!.name, 'مخطط');
    expect(result.version, 2);
  });

  test('الحذف المنطقي واستبعاد النقشة من القوائم', () async {
    await insertFabricType();

    await dao.insertPattern(
      PatternsCompanion.insert(
        id: 'pattern-1',
        typeId: 'fabric-1',
        name: 'سادة',
      ),
    );

    final deleted = await dao.softDelete(
      'pattern-1',
      DateTime(2026, 12, 25),
    );

    expect(deleted, 1);
    expect(await dao.getAll(), isEmpty);
    expect(await dao.getByTypeId('fabric-1'), isEmpty);

    final result = await dao.getById('pattern-1');

    expect(result, isNotNull);
    expect(result!.deletedAt, isNotNull);
  });
}
