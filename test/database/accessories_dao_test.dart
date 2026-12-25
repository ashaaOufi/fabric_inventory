import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;

import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/accessories_dao.dart';

void main() {
  late AppDatabase db;
  late AccessoriesDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = AccessoriesDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('إضافة إكسسوار جديد', () async {
    await dao.insertAccessory(
      AccessoriesCompanion.insert(
        id: 'accessory-1',
        name: 'سحاب',
      ),
    );

    final result = await dao.getById('accessory-1');

    expect(result, isNotNull);
    expect(result!.name, 'سحاب');
    expect(result.version, 1);
  });

  test('جلب جميع الإكسسوارات غير المحذوفة', () async {
    await dao.insertAccessory(
      AccessoriesCompanion.insert(
        id: 'accessory-1',
        name: 'سحاب',
      ),
    );

    await dao.insertAccessory(
      AccessoriesCompanion.insert(
        id: 'accessory-2',
        name: 'زر',
      ),
    );

    final result = await dao.getAll();

    expect(result.length, 2);
    expect(
      result.map((e) => e.id).toSet(),
      {'accessory-1', 'accessory-2'},
    );
  });

  test('ترتيب الإكسسوارات حسب الاسم', () async {
    await dao.insertAccessory(
      AccessoriesCompanion.insert(
        id: 'accessory-1',
        name: 'سحاب',
      ),
    );

    await dao.insertAccessory(
      AccessoriesCompanion.insert(
        id: 'accessory-2',
        name: 'زر',
      ),
    );

    final result = await dao.getAll();

    expect(
      result.map((e) => e.name).toList(),
      ['زر', 'سحاب'],
    );
  });

  test('جلب إكسسوار بواسطة المعرّف', () async {
    await dao.insertAccessory(
      AccessoriesCompanion.insert(
        id: 'accessory-1',
        name: 'سحاب',
      ),
    );

    final result = await dao.getById('accessory-1');

    expect(result, isNotNull);
    expect(result!.id, 'accessory-1');
  });

  test('إرجاع null عند البحث عن إكسسوار غير موجود', () async {
    final result = await dao.getById('not-found');

    expect(result, isNull);
  });

  test('تحديث بيانات الإكسسوار', () async {
    await dao.insertAccessory(
      AccessoriesCompanion.insert(
        id: 'accessory-1',
        name: 'سحاب',
      ),
    );

    final updated = await dao.updateAccessory(
      AccessoriesCompanion(
        id: const Value('accessory-1'),
        name: const Value('سحاب معدني'),
        version: const Value(2),
      ),
    );

    expect(updated, isTrue);

    final result = await dao.getById('accessory-1');

    expect(result!.name, 'سحاب معدني');
    expect(result.version, 2);
  });

  test('إرجاع false عند تحديث إكسسوار غير موجود', () async {
    final updated = await dao.updateAccessory(
      AccessoriesCompanion(
        id: const Value('not-found'),
        name: const Value('إكسسوار'),
      ),
    );

    expect(updated, isFalse);
  });

  test('الحذف المنطقي واستبعاد الإكسسوار من القوائم', () async {
    await dao.insertAccessory(
      AccessoriesCompanion.insert(
        id: 'accessory-1',
        name: 'سحاب',
      ),
    );

    final deleted = await dao.softDelete(
      'accessory-1',
      DateTime(2026, 12, 25),
    );

    expect(deleted, 1);
    expect(await dao.getAll(), isEmpty);

    final result = await dao.getById('accessory-1');

    expect(result, isNotNull);
    expect(result!.deletedAt, isNotNull);
  });

  test('عدم حذف الإكسسوار المحذوف مسبقاً مرة أخرى', () async {
    await dao.insertAccessory(
      AccessoriesCompanion.insert(
        id: 'accessory-1',
        name: 'سحاب',
      ),
    );

    final firstDelete = await dao.softDelete(
      'accessory-1',
      DateTime(2026, 12, 25),
    );

    final secondDelete = await dao.softDelete(
      'accessory-1',
      DateTime(2026, 12, 26),
    );

    expect(firstDelete, 1);
    expect(secondDelete, 0);
  });
}
