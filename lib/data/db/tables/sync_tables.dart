import 'package:drift/drift.dart';

// 7. الصور
class Images extends Table {
  TextColumn get id => text()();

  TextColumn get sha256 => text().unique()();

  IntColumn get size => integer()();

  IntColumn get width => integer()();

  IntColumn get height => integer()();

  TextColumn get uploadState =>
      text().withDefault(const Constant('pending'))();

  @override
  Set<Column> get primaryKey => {id};
}

// 8. الأجهزة المرتبطة
class Devices extends Table {
  TextColumn get id => text()();

  TextColumn get name => text()();

  TextColumn get platform => text()();

  TextColumn get tokenHash => text()();

  DateTimeColumn get pairedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// 9. تعارضات المزامنة
class Conflicts extends Table {
  TextColumn get id => text()();

  TextColumn get entityId => text()();

  TextColumn get kind => text()();

  // القيمتان تحفظان بصيغة JSON
  TextColumn get localValue => text()();

  TextColumn get serverValue => text()();

  DateTimeColumn get resolvedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// 10. قائمة العمليات المنتظرة للمزامنة
class Outbox extends Table {
  TextColumn get opId => text()();

  // محتوى العملية بصيغة JSON
  TextColumn get payload => text()();

  TextColumn get state =>
      text().withDefault(const Constant('pending'))();

  IntColumn get attempts =>
      integer().withDefault(const Constant(0))();

  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {opId};
}

// 11. النسخ الاحتياطية
class Backups extends Table {
  TextColumn get id => text()();

  DateTimeColumn get createdAt => dateTime()();

  TextColumn get path => text()();

  IntColumn get size => integer()();

  TextColumn get sha256 => text()();

  DateTimeColumn get verifiedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
// 12. حالة المزامنة
class SyncState extends Table {
  IntColumn get id => integer()();

  IntColumn get cursor =>
      integer().withDefault(const Constant(0))();

  TextColumn get dataEpoch => text().nullable()();

  DateTimeColumn get lastSuccessAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        'CHECK (id = 1)',
      ];
}