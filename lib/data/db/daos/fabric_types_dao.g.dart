// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fabric_types_dao.dart';

// ignore_for_file: type=lint
mixin _$FabricTypesDaoMixin on DatabaseAccessor<AppDatabase> {
  $FabricTypesTable get fabricTypes => attachedDatabase.fabricTypes;
  FabricTypesDaoManager get managers => FabricTypesDaoManager(this);
}

class FabricTypesDaoManager {
  final _$FabricTypesDaoMixin _db;
  FabricTypesDaoManager(this._db);
  $$FabricTypesTableTableManager get fabricTypes =>
      $$FabricTypesTableTableManager(_db.attachedDatabase, _db.fabricTypes);
}
