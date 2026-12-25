// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'patterns_dao.dart';

// ignore_for_file: type=lint
mixin _$PatternsDaoMixin on DatabaseAccessor<AppDatabase> {
  $FabricTypesTable get fabricTypes => attachedDatabase.fabricTypes;
  $PatternsTable get patterns => attachedDatabase.patterns;
  PatternsDaoManager get managers => PatternsDaoManager(this);
}

class PatternsDaoManager {
  final _$PatternsDaoMixin _db;
  PatternsDaoManager(this._db);
  $$FabricTypesTableTableManager get fabricTypes =>
      $$FabricTypesTableTableManager(_db.attachedDatabase, _db.fabricTypes);
  $$PatternsTableTableManager get patterns =>
      $$PatternsTableTableManager(_db.attachedDatabase, _db.patterns);
}
