// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'accessories_dao.dart';

// ignore_for_file: type=lint
mixin _$AccessoriesDaoMixin on DatabaseAccessor<AppDatabase> {
  $AccessoriesTable get accessories => attachedDatabase.accessories;
  AccessoriesDaoManager get managers => AccessoriesDaoManager(this);
}

class AccessoriesDaoManager {
  final _$AccessoriesDaoMixin _db;
  AccessoriesDaoManager(this._db);
  $$AccessoriesTableTableManager get accessories =>
      $$AccessoriesTableTableManager(_db.attachedDatabase, _db.accessories);
}
