// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stock_items_dao.dart';

// ignore_for_file: type=lint
mixin _$StockItemsDaoMixin on DatabaseAccessor<AppDatabase> {
  $FabricTypesTable get fabricTypes => attachedDatabase.fabricTypes;
  $PatternsTable get patterns => attachedDatabase.patterns;
  $ColorsTable get colors => attachedDatabase.colors;
  $AccessoriesTable get accessories => attachedDatabase.accessories;
  $StockItemsTable get stockItems => attachedDatabase.stockItems;
  StockItemsDaoManager get managers => StockItemsDaoManager(this);
}

class StockItemsDaoManager {
  final _$StockItemsDaoMixin _db;
  StockItemsDaoManager(this._db);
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
}
