import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/inventory_tables.dart';

part 'stock_items_dao.g.dart';

@DriftAccessor(tables: [StockItems])
class StockItemsDao extends DatabaseAccessor<AppDatabase>
    with _$StockItemsDaoMixin {
  StockItemsDao(super.db);

  // جلب جميع سجلات المخزون
  Future<List<StockItem>> getAll() {
    return select(db.stockItems).get();
  }

  // جلب سجل بواسطة المعرّف
  Future<StockItem?> getById(String id) {
    return (select(db.stockItems)
          ..where((tbl) => tbl.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
  }

  // جلب المخزون حسب النوع
  Future<List<StockItem>> getByKind(String kind) {
    return (select(db.stockItems)
          ..where((tbl) => tbl.kind.equals(kind))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
        .get();
  }

  // جلب المخزون حسب اللون
  Future<List<StockItem>> getByColorId(String colorId) {
    return (select(db.stockItems)
          ..where((tbl) => tbl.colorId.equals(colorId)))
        .get();
  }

  // جلب المخزون حسب الإكسسوار
  Future<StockItem?> getByAccessoryId(String accessoryId) {
    return (select(db.stockItems)
          ..where((tbl) => tbl.accessoryId.equals(accessoryId))
          ..limit(1))
        .getSingleOrNull();
  }

  // قراءة الكمية الحالية
  Future<int?> getQuantity(String id) async {
    final item = await getById(id);
    return item?.quantity;
  }

  // إضافة سجل مخزون
  Future<int> insertStockItem(StockItemsCompanion item) {
    return into(db.stockItems).insert(item);
  }

  // تحديث بيانات سجل المخزون
  // لا نسمح بتعديل الرصيد أو lastSeq من هذه الدالة.
  Future<bool> updateStockItem(
    StockItemsCompanion item,
  ) async {
    if (item.quantity.present || item.lastSeq.present) {
      throw ArgumentError(
        'quantity and lastSeq cannot be changed through updateStockItem.',
      );
    }

    final id = item.id.value;

    if (!item.id.present) {
      throw ArgumentError('Stock item ID is required.');
    }

    return await (update(db.stockItems)
          ..where((tbl) => tbl.id.equals(id)))
        .write(item) >
        0;
  }

  // تغيير الرصيد مخصص لـ InventoryRepository فقط، ومع تسجيل حركة
  Future<int> setBalance(String id, int quantity, {int? lastSeq}) {
    return (update(db.stockItems)..where((tbl) => tbl.id.equals(id))).write(
      StockItemsCompanion(
        quantity: Value(quantity),
        lastSeq: Value.absentIfNull(lastSeq),
      ),
    );
  }
}