// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/ledger_models.dart';

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  static const int dbVersion = 2;

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final dir = await getDatabasesPath();
    final path = p.join(dir, 'pixel_ledger.db');
    _db = await openDatabase(
      path,
      version: dbVersion,
      onCreate: _onCreate,
      onUpgrade: onUpgradeSchema,
    );
    return _db!;
  }

  Future<void> initForTest(Database db) async {
    _db = db;
  }

  static Future<void> createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        subtypes_json TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS records (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        subtype TEXT NOT NULL,
        cost REAL NOT NULL,
        price REAL NOT NULL,
        occurred_at INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        is_stockpile INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_records_occurred ON records(occurred_at DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_records_cat ON records(category_id)',
    );
  }

  static Future<void> onUpgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      final cols = await db.rawQuery('PRAGMA table_info(records)');
      final hasCol = cols.any((c) => c['name'] == 'is_stockpile');
      if (!hasCol) {
        await db.execute(
          'ALTER TABLE records ADD COLUMN is_stockpile INTEGER NOT NULL DEFAULT 0',
        );
      }
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await createSchema(db);
    await _seedStarterData(db);
  }

  Future<void> _seedStarterData(Database db) async {
    final now = DateTime.now();
    DateTime ago(int days, int hour, int minute) {
      final d = now.subtract(Duration(days: days));
      return DateTime(d.year, d.month, d.day, hour, minute);
    }

    final starterCategories = [
      const LedgerCategory(
        id: 'cat_cards',
        name: '会员卡券',
        colorHex: '#3B6EF6',
        subtypes: ['月卡标准版', '日抛体验版', '独享年卡', '拼车席位'],
        sortOrder: 0,
      ),
      const LedgerCategory(
        id: 'cat_digital',
        name: '数码好物',
        colorHex: '#148A4B',
        subtypes: ['二手配件', '全新未拆', '定制外设'],
        sortOrder: 1,
      ),
      const LedgerCategory(
        id: 'cat_collect',
        name: '潮玩周边',
        colorHex: '#F27B29',
        subtypes: ['盲盒确认款', '限定手办', '徽章谷子'],
        sortOrder: 2,
      ),
    ];

    final starterRecords = [
      LedgerRecord(
        id: 'rec_init_1',
        categoryId: 'cat_cards',
        subtype: '月卡标准版',
        cost: 28,
        price: 68,
        occurredAt: ago(0, 17, 30),
      ),
      LedgerRecord(
        id: 'rec_init_stock_1',
        categoryId: 'cat_cards',
        subtype: LedgerRecord.stockpileSubtype,
        cost: 200,
        price: 0,
        occurredAt: ago(0, 15, 20),
        note: '进货 10 张月卡备货',
        isStockpile: true,
      ),
      LedgerRecord(
        id: 'rec_init_2',
        categoryId: 'cat_cards',
        subtype: '日抛体验版',
        cost: 6.5,
        price: 18,
        occurredAt: ago(0, 14, 15),
      ),
      LedgerRecord(
        id: 'rec_init_3',
        categoryId: 'cat_digital',
        subtype: '全新未拆',
        cost: 120,
        price: 189,
        occurredAt: ago(1, 20, 10),
      ),
      LedgerRecord(
        id: 'rec_init_4',
        categoryId: 'cat_collect',
        subtype: '盲盒确认款',
        cost: 59,
        price: 95,
        occurredAt: ago(2, 16, 45),
      ),
    ];

    final batch = db.batch();
    for (final c in starterCategories) {
      batch.insert('categories', c.toDb());
    }
    for (final r in starterRecords) {
      batch.insert('records', r.toDb());
    }
    await batch.commit(noResult: true);
  }

  Future<List<LedgerCategory>> loadCategories() async {
    final db = await database;
    final rows = await db.query('categories', orderBy: 'sort_order ASC');
    return rows.map(LedgerCategory.fromDb).toList();
  }

  Future<List<LedgerRecord>> loadRecords() async {
    final db = await database;
    final rows = await db.query('records', orderBy: 'occurred_at DESC');
    return rows.map(LedgerRecord.fromDb).toList();
  }

  Future<void> upsertCategory(LedgerCategory category) async {
    final db = await database;
    await db.insert(
      'categories',
      category.toDb(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCategory(String categoryId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('categories', where: 'id = ?', whereArgs: [categoryId]);
      await txn.delete(
        'records',
        where: 'category_id = ?',
        whereArgs: [categoryId],
      );
    });
  }

  Future<void> upsertRecord(LedgerRecord record) async {
    final db = await database;
    await db.insert(
      'records',
      record.toDb(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteRecords(Iterable<String> ids) async {
    final idList = ids.toList();
    if (idList.isEmpty) return;
    final db = await database;
    final placeholders = List.filled(idList.length, '?').join(',');
    await db.delete(
      'records',
      where: 'id IN ($placeholders)',
      whereArgs: idList,
    );
  }

  Future<void> restoreBackup(LedgerBackup backup) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('records');
      await txn.delete('categories');
      for (final c in backup.categories) {
        await txn.insert(
          'categories',
          c.toDb(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final r in backup.records) {
        await txn.insert(
          'records',
          r.toDb(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
