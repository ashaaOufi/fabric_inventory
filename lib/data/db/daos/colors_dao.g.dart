// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'colors_dao.dart';

// ignore_for_file: type=lint
mixin _$ColorsDaoMixin on DatabaseAccessor<AppDatabase> {
  $FabricTypesTable get fabricTypes => attachedDatabase.fabricTypes;
  $PatternsTable get patterns => attachedDatabase.patterns;
  $ColorsTable get colors => attachedDatabase.colors;
  ColorsDaoManager get managers => ColorsDaoManager(this);
}

class ColorsDaoManager {
  final _$ColorsDaoMixin _db;
  ColorsDaoManager(this._db);
  $$FabricTypesTableTableManager get fabricTypes =>
      $$FabricTypesTableTableManager(_db.attachedDatabase, _db.fabricTypes);
  $$PatternsTableTableManager get patterns =>
      $$PatternsTableTableManager(_db.attachedDatabase, _db.patterns);
  $$ColorsTableTableManager get colors =>
      $$ColorsTableTableManager(_db.attachedDatabase, _db.colors);
}
