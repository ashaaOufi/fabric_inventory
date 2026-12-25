import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';

enum DeviceRole { server, client }

class StockItemNotFoundException implements Exception {
  StockItemNotFoundException(this.stockItemId);
  final String stockItemId;
}

class InsufficientStockException implements Exception {
  InsufficientStockException(this.available, this.requested);
  final int available;
  final int requested;
}

class InventoryRepository {
  InventoryRepository(
    this.db, {
    required this.role,
    required this.deviceId,
    String Function()? newId,
    DateTime Function()? now,
  })  : _newId = newId ?? (() => const Uuid().v7()),
        _now = now ?? DateTime.now;

  final AppDatabase db;
  final DeviceRole role;
  final String deviceId;
  final String Function() _newId;
  final DateTime Function() _now;

  // delta موجب للزيادة وسالب للإنقاص. كل الخطوات تنجح معاً أو تُلغى معاً
  Future<Movement> changeQuantity({
    required String stockItemId,
    required int delta,
    String? note,
  }) async {
    if (delta == 0) {
      throw ArgumentError.value(delta, 'delta', 'must not be zero');
    }

    return db.transaction(() async {
      final item = await db.stockItemsDao.getById(stockItemId);
      if (item == null) {
        throw StockItemNotFoundException(stockItemId);
      }

      final before = item.quantity;
      final after = before + delta;
      if (after < 0) {
        throw InsufficientStockException(before, -delta);
      }

      final isServer = role == DeviceRole.server;
      final seq =
          isServer ? await db.movementsDao.getMaxServerSeq() + 1 : null;
      final movementId = _newId();
      final type = _movementType(item.kind, delta);
      final occurredAt = _now();

      await db.movementsDao.insertMovement(
        MovementsCompanion.insert(
          id: movementId,
          stockItemId: stockItemId,
          type: type,
          qtyDelta: delta,
          observedBefore: before,
          observedAfter: after,
          occurredAt: occurredAt,
          status: Value(isServer ? 'accepted' : 'pending'),
          ledgerBefore: Value(isServer ? before : null),
          ledgerAfter: Value(isServer ? after : null),
          serverSeq: Value(seq),
          receivedAt: Value(isServer ? occurredAt : null),
          note: Value(note),
          deviceId: Value(deviceId),
        ),
      );

      await db.stockItemsDao.setBalance(stockItemId, after, lastSeq: seq);

      if (!isServer) {
        await db.outboxDao.insertOperation(
          OutboxCompanion.insert(
            opId: _newId(),
            payload: jsonEncode({
              'kind': 'movement',
              'id': movementId,
              'stockItemId': stockItemId,
              'type': type,
              'qtyDelta': delta,
              'observedBefore': before,
              'observedAfter': after,
              'note': note,
              'deviceId': deviceId,
              'occurredAt': occurredAt.toUtc().toIso8601String(),
            }),
          ),
        );
      }

      return (await db.movementsDao.getById(movementId))!;
    });
  }

  String _movementType(String kind, int delta) {
    final isAdd = delta > 0;
    return switch (kind) {
      'new' => isAdd ? 'add_new' : 'remove_new',
      'used' => isAdd ? 'used_add' : 'used_remove',
      'accessory' => isAdd ? 'acc_add' : 'acc_remove',
      _ => throw StateError('Unknown stock kind: $kind'),
    };
  }
}