import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/devices_dao.dart';

void main() {
  late AppDatabase db;
  late DevicesDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = DevicesDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('إضافة جهاز جديد', () async {
    await dao.insertDevice(
      DevicesCompanion.insert(
        id: 'device-1',
        name: 'Windows PC',
        platform: 'windows',
        tokenHash: 'hash-1',
        pairedAt: DateTime(2026, 12, 20),
      ),
    );

    final result = await dao.getById('device-1');

    expect(result, isNotNull);
    expect(result!.name, 'Windows PC');
    expect(result.platform, 'windows');
    expect(result.tokenHash, 'hash-1');
  });

  test('جلب جميع الأجهزة مرتبة من الأحدث', () async {
    await dao.insertDevice(
      DevicesCompanion.insert(
        id: 'device-1',
        name: 'Android',
        platform: 'android',
        tokenHash: 'hash-1',
        pairedAt: DateTime(2026, 12, 20),
      ),
    );

    await dao.insertDevice(
      DevicesCompanion.insert(
        id: 'device-2',
        name: 'Windows',
        platform: 'windows',
        tokenHash: 'hash-2',
        pairedAt: DateTime(2026, 12, 25),
      ),
    );

    final result = await dao.getAll();

    expect(result.length, 2);
    expect(result.first.id, 'device-2');
  });

  test('البحث عن جهاز بواسطة المعرّف', () async {
    await dao.insertDevice(
      DevicesCompanion.insert(
        id: 'device-1',
        name: 'Android',
        platform: 'android',
        tokenHash: 'hash-1',
        pairedAt: DateTime(2026, 12, 20),
      ),
    );

    final result = await dao.getById('device-1');

    expect(result, isNotNull);
    expect(result!.id, 'device-1');
  });

  test('إرجاع null عند البحث عن جهاز غير موجود', () async {
    final result = await dao.getById('not-found');

    expect(result, isNull);
  });

  test('تحديث بيانات الجهاز', () async {
    await dao.insertDevice(
      DevicesCompanion.insert(
        id: 'device-1',
        name: 'Old Name',
        platform: 'android',
        tokenHash: 'hash-1',
        pairedAt: DateTime(2026, 12, 20),
      ),
    );

    final updated = await dao.updateDevice(
      DevicesCompanion(
        id: const Value('device-1'),
        name: const Value('New Name'),
      ),
    );

    expect(updated, isTrue);

    final result = await dao.getById('device-1');

    expect(result!.name, 'New Name');
    expect(result.platform, 'android');
  });

  test('عدم نجاح التحديث لجهاز غير موجود', () async {
    final updated = await dao.updateDevice(
      DevicesCompanion(
        id: const Value('not-found'),
        name: const Value('New Name'),
      ),
    );

    expect(updated, isFalse);
  });

  test('حذف جهاز بواسطة المعرّف', () async {
    await dao.insertDevice(
      DevicesCompanion.insert(
        id: 'device-1',
        name: 'Android',
        platform: 'android',
        tokenHash: 'hash-1',
        pairedAt: DateTime(2026, 12, 20),
      ),
    );

    final deleted = await dao.deleteDevice('device-1');

    expect(deleted, 1);
    expect(await dao.getById('device-1'), isNull);
  });

  test('عدم حذف جهاز غير موجود', () async {
    final deleted = await dao.deleteDevice('not-found');

    expect(deleted, 0);
  });
}