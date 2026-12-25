// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backups_dao.dart';

// ignore_for_file: type=lint
mixin _$BackupsDaoMixin on DatabaseAccessor<AppDatabase> {
  $BackupsTable get backups => attachedDatabase.backups;
  BackupsDaoManager get managers => BackupsDaoManager(this);
}

class BackupsDaoManager {
  final _$BackupsDaoMixin _db;
  BackupsDaoManager(this._db);
  $$BackupsTableTableManager get backups =>
      $$BackupsTableTableManager(_db.attachedDatabase, _db.backups);
}
