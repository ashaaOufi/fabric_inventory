
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/colors_dao.dart';

void main() {
  late AppDatabase db;
  late ColorsDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = ColorsDao(db);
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
  }

  test('إضافة لون جديد', () async {
    await insertBaseData();

    await dao.insertColor(
      ColorsCompanion.insert(
        id: 'color-1',
        patternId: 'pattern-1',
        name: 'أبيض',
      ),
    );

    final result = await dao.getById('color-1');

    expect(result, isNotNull);
    expect(result!.name, 'أبيض');
    expect(result.patternId, 'pattern-1');
    expect(result.version, 1);
  });

  test('جلب جميع الألوان غير المحذوفة', () async {
    await insertBaseData();

    await dao.insertColor(
      ColorsCompanion.insert(
        id: 'color-1',
        patternId: 'pattern-1',
        name: 'أبيض',
      ),
    );

    await dao.insertColor(
      ColorsCompanion.insert(
        id: 'color-2',
        patternId: 'pattern-1',
        name: 'أسود',
      ),
    );

    final result = await dao.getAll();

    expect(result.length, 2);
    expect(
      result.map((e) => e.id).toSet(),
      {'color-1', 'color-2'},
    );
  });

  test('جلب الألوان التابعة لنقشة معينة', () async {
    await insertBaseData();

    await db.into(db.patterns).insert(
      PatternsCompanion.insert(
        id: 'pattern-2',
        typeId: 'fabric-1',
        name: 'مخطط',
      ),
    );

    await dao.insertColor(
      ColorsCompanion.insert(
        id: 'color-1',
        patternId: 'pattern-1',
        name: 'أبيض',
      ),
    );

    await dao.insertColor(
      ColorsCompanion.insert(
        id: 'color-2',
        patternId: 'pattern-2',
        name: 'أحمر',
      ),
    );

    final result = await dao.getByPatternId('pattern-1');

    expect(result.length, 1);
    expect(result.first.id, 'color-1');
  });

  test('جلب لون بواسطة المعرّف', () async {
    await insertBaseData();

    await dao.insertColor(
      ColorsCompanion.insert(
        id: 'color-1',
        patternId: 'pattern-1',
        name: 'أبيض',
      ),
    );

    final result = await dao.getById('color-1');

    expect(result, isNotNull);
    expect(result!.id, 'color-1');
  });

  test('إرجاع null عند البحث عن لون غير موجود', () async {
    final result = await dao.getById('not-found');

    expect(result, isNull);
  });

  test('تحديث بيانات اللون', () async {
    await insertBaseData();

    await dao.insertColor(
      ColorsCompanion.insert(
        id: 'color-1',
        patternId: 'pattern-1',
        name: 'أبيض',
      ),
    );

    final updated = await dao.updateColor(
      ColorsCompanion(
        id: const Value('color-1'),
        name: const Value('أحمر'),
        version: const Value(2),
      ),
    );

    expect(updated, isTrue);

    final result = await dao.getById('color-1');

    expect(result!.name, 'أحمر');
    expect(result.version, 2);
  });

  test('الحذف المنطقي واستبعاد اللون من القوائم', () async {
    await insertBaseData();

    await dao.insertColor(
      ColorsCompanion.insert(
        id: 'color-1',
        patternId: 'pattern-1',
        name: 'أبيض',
      ),
    );

    final deleted = await dao.softDelete(
      'color-1',
      DateTime(2026, 12, 25),
    );

    expect(deleted, 1);
    expect(await dao.getAll(), isEmpty);
    expect(await dao.getByPatternId('pattern-1'), isEmpty);

    final result = await dao.getById('color-1');

    expect(result, isNotNull);
    expect(result!.deletedAt, isNotNull);
  });
}
