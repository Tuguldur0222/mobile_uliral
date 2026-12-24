import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/account.dart';
import '../models/cargo.dart';

class LocalDatabase {
  late final Future<Database> _database = _open();

  Future<Database> _open() async {
    return openDatabase(
      path.join(await getDatabasesPath(), 'minii_cargo.db'),
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE accounts (
            id TEXT PRIMARY KEY NOT NULL,
            name TEXT NOT NULL,
            phone TEXT NOT NULL UNIQUE,
            role TEXT NOT NULL CHECK (role IN ('user', 'admin'))
          )
        ''');
        await db.execute('''
          CREATE TABLE cargos (
            id TEXT PRIMARY KEY NOT NULL,
            owner_id TEXT NOT NULL REFERENCES accounts(id),
            track_code TEXT NOT NULL UNIQUE,
            description TEXT NOT NULL,
            weight_kg REAL,
            price INTEGER,
            status TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE status_history (
            cargo_id TEXT NOT NULL REFERENCES cargos(id) ON DELETE CASCADE,
            status TEXT NOT NULL,
            changed_at INTEGER NOT NULL,
            PRIMARY KEY (cargo_id, status)
          )
        ''');
      },
    );
  }

  Future<void> saveAccount(Account account) async {
    final db = await _database;
    final values = {
      'id': account.id,
      'name': account.name,
      'phone': account.phone,
      'role': account.role.name,
    };

    await db.transaction((transaction) async {
      final updated = await transaction.update(
        'accounts',
        values,
        where: 'id = ?',
        whereArgs: [account.id],
      );
      if (updated == 0) await transaction.insert('accounts', values);
    });
  }

  Future<void> replaceCargoSnapshot(List<Cargo> cargos) async {
    final db = await _database;
    await db.transaction((transaction) async {
      final batch = transaction.batch();
      batch.delete('cargos');
      for (final cargo in cargos) {
        batch.insert('cargos', {
          'id': cargo.id,
          'owner_id': cargo.ownerId,
          'track_code': cargo.trackCode,
          'description': cargo.description,
          'weight_kg': cargo.weightKg,
          'price': cargo.price,
          'status': cargo.status.name,
          'created_at': cargo.createdAt.millisecondsSinceEpoch,
        });
        for (final entry in cargo.history.entries) {
          batch.insert('status_history', {
            'cargo_id': cargo.id,
            'status': entry.key.name,
            'changed_at': entry.value.millisecondsSinceEpoch,
          });
        }
      }
      await batch.commit(noResult: true);
    });
  }
}
