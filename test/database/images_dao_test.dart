import 'package:drift/native.dart';
import 'package:fabric_inventory/data/db/app_database.dart';
import 'package:fabric_inventory/data/db/daos/images_dao.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ImagesDao dao;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    dao = ImagesDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> add(String id, {String? sha}) {
    return dao.insertImage(
      ImagesCompanion.insert(
        id: id,
        sha256: sha ?? 'sha-$id',
        size: 1000,
        width: 1600,
        height: 1200,
      ),
    );
  }

  test('إضافة صورة بحالة pending افتراضياً', () async {
    await add('img-1');

    final result = await dao.getById('img-1');

    expect(result, isNotNull);
    expect(result!.sha256, 'sha-img-1');
    expect(result.width, 1600);
    expect(result.uploadState, 'pending');
  });

  test('البحث بواسطة البصمة', () async {
    await add('img-1');

    expect((await dao.getBySha256('sha-img-1'))!.id, 'img-1');
    expect(await dao.getBySha256('not-found'), isNull);
  });

  test('رفض تكرار البصمة', () async {
    await add('img-1', sha: 'same');

    await expectLater(add('img-2', sha: 'same'), throwsA(anything));
  });

  test('جلب الجميع بترتيب المعرّف', () async {
    await add('img-2');
    await add('img-1');

    final result = await dao.getAll();

    expect(result.map((i) => i.id), ['img-1', 'img-2']);
  });

  test('تحديث حالة الرفع والتصفية حسبها', () async {
    await add('img-1');
    await add('img-2');

    expect(await dao.updateUploadState('img-1', 'synced'), isTrue);

    final pending = await dao.getByUploadState('pending');
    final synced = await dao.getByUploadState('synced');

    expect(pending.map((i) => i.id), ['img-2']);
    expect(synced.map((i) => i.id), ['img-1']);
  });

  test('فشل تحديث صورة غير موجودة', () async {
    expect(await dao.updateUploadState('not-found', 'synced'), isFalse);
  });

  test('حذف صورة', () async {
    await add('img-1');

    expect(await dao.deleteImage('img-1'), 1);
    expect(await dao.getById('img-1'), isNull);
  });

  test('عدم حذف صورة غير موجودة', () async {
    expect(await dao.deleteImage('not-found'), 0);
  });
}