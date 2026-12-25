// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'movements_dao.dart';

// ignore_for_file: type=lint
mixin _$MovementsDaoMixin on DatabaseAccessor<AppDatabase> {
  $FabricTypesTable get fabricTypes => attachedDatabase.fabricTypes;
  $PatternsTable get patterns => attachedDatabase.patterns;
  $ColorsTable get colors => attachedDatabase.colors;
  $AccessoriesTable get accessories => attachedDatabase.accessories;
  $StockItemsTable get stockItems => attachedDatabase.stockItems;
  $MovementsTable get movements => attachedDatabase.movements;
  MovementsDaoManager get managers => MovementsDaoManager(this);
}

class MovementsDaoManager {
  final _$MovementsDaoMixin _db;
  MovementsDaoManager(this._db);
  $$FabricTypesTableTableManager get fabricTypes =>
      $$FabricTypesTableTableManager(_db.attachedDatabase, _db.fabricTypes);
  $$PatternsTableTableManager get patterns =>
      $$PatternsTableTableManager(_db.attachedDatabase, _db.patterns);
  $$ColorsTableTableManager get colors =>
      $$ColorsTableTableManager(_db.attachedDatabase, _db.colors);
  $$AccessoriesTableTableManager get accessories =>
      $$AccessoriesTableTableManager(_db.attachedDatabase, _db.accessories);
  $$StockItemsTableTableManager get stockItems =>
      $$StockItemsTableTableManager(_db.attachedDatabase, _db.stockItems);
  $$MovementsTableTableManager get movements =>
      $$MovementsTableTableManager(_db.attachedDatabase, _db.movements);
}
