
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/fabric_types_dao.dart';
import 'daos/patterns_dao.dart';
import 'daos/colors_dao.dart';
import 'daos/accessories_dao.dart';
import 'daos/stock_items_dao.dart';
import 'daos/movements_dao.dart';
import 'daos/devices_dao.dart';
import 'daos/outbox_dao.dart';
import 'daos/conflicts_dao.dart';
import 'daos/images_dao.dart';
import 'daos/backups_dao.dart';
import 'daos/sync_state_dao.dart';

import 'tables/inventory_tables.dart';
import 'tables/sync_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    FabricTypes,
    Patterns,
    Colors,
    Accessories,
    StockItems,
    Movements,
    Images,
    Devices,
    Conflicts,
    Outbox,
    Backups,
    SyncState,
  ],
   daos: [
    FabricTypesDao,
    PatternsDao,
    ColorsDao,
    AccessoriesDao,
    StockItemsDao,
    MovementsDao,
    DevicesDao,
    OutboxDao,
    ConflictsDao,
    ImagesDao,
    SyncStateDao,
    BackupsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({QueryExecutor? executor})
      : super(executor ?? driftDatabase(name: 'fabric_inventory'));

   @override
  int get schemaVersion => 8;

   // حماية سجل الحركات: المحتوى ثابت، ورد الكمبيوتر يُكتب وفق انتقالات محددة
  Future<void> _createMovementProtectionTriggers() async {
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS prevent_movements_update
      BEFORE UPDATE ON movements
      WHEN NEW.id IS NOT OLD.id
        OR NEW.stock_item_id IS NOT OLD.stock_item_id
        OR NEW.type IS NOT OLD.type
        OR NEW.qty_delta IS NOT OLD.qty_delta
        OR NEW.observed_before IS NOT OLD.observed_before
        OR NEW.observed_after IS NOT OLD.observed_after
        OR NEW.note IS NOT OLD.note
        OR NEW.device_id IS NOT OLD.device_id
        OR NEW.occurred_at IS NOT OLD.occurred_at
        OR NEW.reverses_id IS NOT OLD.reverses_id
        OR NEW.group_id IS NOT OLD.group_id
        OR NOT (
          (OLD.status = 'pending'
            AND NEW.status IN ('accepted', 'review', 'rejected'))
          OR
          (OLD.status = 'review'
            AND NEW.status IN ('accepted', 'rejected'))
        )
      BEGIN
        SELECT RAISE(ABORT, 'Movements cannot be updated');
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS prevent_movements_delete
      BEFORE DELETE ON movements
      BEGIN
        SELECT RAISE(ABORT, 'Movements cannot be deleted');
      END;
    ''');
  }

 
  // منع تكرار سجلات المخزون حسب النوع واللون
  Future<void> _createStockItemIndexes() async {
    // فحص تكرار المخزون الجديد
    final duplicateNew = await customSelect('''
      SELECT color_id, COUNT(*) AS total
      FROM stock_items
      WHERE kind = 'new'
        AND color_id IS NOT NULL
      GROUP BY color_id
      HAVING COUNT(*) > 1
    ''').get();

    if (duplicateNew.isNotEmpty) {
      throw StateError(
        'Cannot create unique index: duplicate new stock records exist.',
      );
    }

    // فحص تكرار المخزون المستعمل
    final duplicateUsed = await customSelect('''
      SELECT color_id, COUNT(*) AS total
      FROM stock_items
      WHERE kind = 'used'
        AND color_id IS NOT NULL
      GROUP BY color_id
      HAVING COUNT(*) > 1
    ''').get();

    if (duplicateUsed.isNotEmpty) {
      throw StateError(
        'Cannot create unique index: duplicate used stock records exist.',
      );
    }

        // فحص تكرار سجلات الإكسسوارات
    final duplicateAccessories = await customSelect('''
      SELECT accessory_id, COUNT(*) AS total
      FROM stock_items
      WHERE kind = 'accessory'
        AND accessory_id IS NOT NULL
      GROUP BY accessory_id
      HAVING COUNT(*) > 1
    ''').get();

    if (duplicateAccessories.isNotEmpty) {
      throw StateError(
        'Cannot create unique index: duplicate accessory stock records exist.',
      );
    }

    // فهرس المخزون الخاص بالإكسسوارات
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS
      idx_stock_items_accessory_unique
      ON stock_items (accessory_id)
      WHERE kind = 'accessory' AND accessory_id IS NOT NULL
    ''');

    // فهرس المخزون الجديد
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS
      idx_stock_items_new_color_unique
      ON stock_items (color_id)
      WHERE kind = 'new' AND color_id IS NOT NULL
    ''');

    // فهرس المخزون المستعمل
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS
      idx_stock_items_used_color_unique
      ON stock_items (color_id)
      WHERE kind = 'used' AND color_id IS NOT NULL
    ''');
  }


  // ترحيل SyncState من البنية القديمة إلى Singleton
  Future<void> _migrateSyncState() async {
    final oldRows = await customSelect('''
      SELECT cursor, data_epoch, last_success_at
      FROM sync_state
      LIMIT 2
    ''').get();

    if (oldRows.length > 1) {
      throw StateError(
        'Cannot migrate SyncState: more than one old record exists.',
      );
    }

    await customStatement(
      'ALTER TABLE sync_state RENAME TO sync_state_old',
    );

    await customStatement(
      'CREATE TABLE sync_state ('
      'id INTEGER NOT NULL CHECK (id = 1), '
      'cursor INTEGER NOT NULL DEFAULT 0, '
      'data_epoch TEXT NULL, '
      'last_success_at INTEGER NULL, '
      'PRIMARY KEY (id)'
      ')',
    );

    await customStatement('''
      INSERT INTO sync_state (
        id,
        cursor,
        data_epoch,
        last_success_at
      )
      SELECT
        1,
        cursor,
        data_epoch,
        last_success_at
      FROM sync_state_old
      LIMIT 1
    ''');

    await customStatement('DROP TABLE sync_state_old');
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createMovementProtectionTriggers();
          await _createStockItemIndexes();
        },

        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(movements);
          }

          if (from < 3) {
            await m.createTable(images);
            await m.createTable(devices);
            await m.createTable(conflicts);
            await m.createTable(outbox);
            await m.createTable(backups);
            await m.createTable(syncState);
          }

          if (from < 4) {
            await _createMovementProtectionTriggers();
          }

          if (from >= 3 && from < 5) {
            await _migrateSyncState();
          }

          if (from < 7) {
          await _createStockItemIndexes();
        }

          if (from < 8) {
          await customStatement(
            'DROP TRIGGER IF EXISTS prevent_movements_update',
          );
          await _createMovementProtectionTriggers();
        }
        },

        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement('PRAGMA recursive_triggers = ON');
          await customStatement('''
            INSERT OR IGNORE INTO sync_state (id, cursor)
            VALUES (1, 0)
          ''');
        },
      );
}
