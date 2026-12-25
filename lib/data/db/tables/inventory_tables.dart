
import 'package:drift/drift.dart';

// 1. أنواع الأقمشة
class FabricTypes extends Table {
  TextColumn get id => text()();

  TextColumn get name => text().withLength(min: 1, max: 150)();

  TextColumn get notes => text().nullable()();

  TextColumn get imageId => text().nullable()();

  IntColumn get version => integer().withDefault(const Constant(1))();

  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// 2. النقشات
class Patterns extends Table {
  TextColumn get id => text()();

  TextColumn get typeId =>
      text().references(FabricTypes, #id)();

  TextColumn get name => text().withLength(min: 1, max: 150)();

  TextColumn get notes => text().nullable()();

  TextColumn get imageId => text().nullable()();

  IntColumn get version => integer().withDefault(const Constant(1))();

  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// 3. الألوان
class Colors extends Table {
  TextColumn get id => text()();

  TextColumn get patternId =>
      text().references(Patterns, #id)();

  TextColumn get name => text().withLength(min: 1, max: 150)();

  TextColumn get notes => text().nullable()();

  TextColumn get imageId => text().nullable()();

  IntColumn get version => integer().withDefault(const Constant(1))();

  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// 4. الإكسسوارات
class Accessories extends Table {
  TextColumn get id => text()();

  TextColumn get name => text().withLength(min: 1, max: 150)();

  TextColumn get notes => text().nullable()();

  TextColumn get imageId => text().nullable()();

  IntColumn get version => integer().withDefault(const Constant(1))();

  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
// 5. عناصر المخزون
class StockItems extends Table {
  TextColumn get id => text()();

  // new, used, accessory
  TextColumn get kind => text()();

  TextColumn get colorId =>
      text().nullable().references(Colors, #id)();

  TextColumn get accessoryId =>
      text().nullable().references(Accessories, #id)();

  IntColumn get quantity =>
      integer().withDefault(const Constant(0))();

  IntColumn get lastSeq =>
      integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        '''
        CHECK (
          quantity >= 0
          AND last_seq >= 0
          AND (
            (kind = 'new' AND color_id IS NOT NULL AND accessory_id IS NULL)
            OR
            (kind = 'used' AND color_id IS NOT NULL AND accessory_id IS NULL)
            OR
            (kind = 'accessory' AND color_id IS NULL AND accessory_id IS NOT NULL)
          )
        )
        ''',
      ];
}

// 6. سجل حركات المخزون
class Movements extends Table {
  TextColumn get id => text()();

  TextColumn get stockItemId =>
      text().references(StockItems, #id)();

  // add_new, remove_new, used_add, used_remove,
  // acc_add, acc_remove, stocktake, correction
  TextColumn get type => text()();

  // موجب للزيادة وسالب للنقصان
 IntColumn get qtyDelta =>
    integer().customConstraint(
      'NOT NULL CHECK (qty_delta != 0)',
    )();


  // الرصيد الذي شاهده المستخدم وقت تنفيذ العملية
  IntColumn get observedBefore => integer()();

  IntColumn get observedAfter => integer()();

  // الرصيد المعتمد من الكمبيوتر بعد قبول الحركة
  IntColumn get ledgerBefore => integer().nullable()();

  IntColumn get ledgerAfter => integer().nullable()();

  // pending, accepted, review, rejected
  TextColumn get status =>
      text().withDefault(const Constant('pending'))();

  TextColumn get note => text().nullable()();

  TextColumn get deviceId => text().nullable()();

  DateTimeColumn get occurredAt => dateTime()();

  DateTimeColumn get receivedAt => dateTime().nullable()();

  IntColumn get serverSeq => integer().nullable()();

  // الحركة التي نريد تصحيحها
  TextColumn get reversesId =>
      text().nullable().references(Movements, #id).unique()();

  // ربط الحركات التي تنفذ كعملية واحدة، مثل فتح توب
  TextColumn get groupId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
