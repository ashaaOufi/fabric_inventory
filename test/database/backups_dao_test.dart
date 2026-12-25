import 'package:drift/native.dart';
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/backups_dao.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late BackupsDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = BackupsDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> add(String id, DateTime createdAt) {
    return dao.insertBackup(
      BackupsCompanion.insert(
        id: id,
        createdAt: createdAt,
        path: 'backups/$id.fabbak',
        size: 2048,
        sha256: 'sha-$id',
      ),
    );
  }

  test('إضافة نسخة غير متحقق منها', () async {
    await add('b-1', DateTime(2026, 12, 20));

    final result = await dao.getById('b-1');

    expect(result, isNotNull);
    expect(result!.path, 'backups/b-1.fabbak');
    expect(result.verifiedAt, isNull);
  });

  test('إرجاع null لنسخة غير موجودة', () async {
    expect(await dao.getById('not-found'), isNull);
  });

  test('ترتيب النسخ من الأحدث', () async {
    await add('b-1', DateTime(2026, 12, 20));
    await add('b-2', DateTime(2026, 12, 25));

    final result = await dao.getAll();

    expect(result.map((b) => b.id), ['b-2', 'b-1']);
  });

  test('جلب آخر نسخة', () async {
    expect(await dao.getLatest(), isNull);

    await add('b-1', DateTime(2026, 12, 25));
    await add('b-2', DateTime(2026, 12, 20));

    expect((await dao.getLatest())!.id, 'b-1');
  });

  test('تعليم النسخة كمتحقق منها', () async {
    await add('b-1', DateTime(2026, 12, 20));
    final time = DateTime(2026, 12, 21);

    expect(await dao.markVerified('b-1', time), isTrue);
    expect((await dao.getById('b-1'))!.verifiedAt, time);
  });

  test('فشل التحقق من نسخة غير موجودة', () async {
    final result = await dao.markVerified('not-found', DateTime(2026, 12, 21));

    expect(result, isFalse);
  });

  test('حذف سجل نسخة', () async {
    await add('b-1', DateTime(2026, 12, 20));

    expect(await dao.deleteBackup('b-1'), 1);
    expect(await dao.deleteBackup('b-1'), 0);
  });
}