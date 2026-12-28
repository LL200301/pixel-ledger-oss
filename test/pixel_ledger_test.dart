// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_ledger/models/ledger_models.dart';
import 'package:pixel_ledger/services/database_service.dart';
import 'package:pixel_ledger/theme/pixel_theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('sale and stockpile summary, margin isolation, period filter, and CSV export', () {
    final now = DateTime(2026, 12, 16, 12, 0);
    const cat = LedgerCategory(
      id: 'c1',
      name: '会员卡券',
      colorHex: '#3B6EF6',
      subtypes: ['月卡标准版', '日抛体验版'],
      sortOrder: 0,
    );
    final sale1 = LedgerRecord(
      id: 'r1',
      categoryId: 'c1',
      subtype: '月卡标准版',
      cost: 28,
      price: 68,
      occurredAt: DateTime(2026, 12, 16, 11, 0),
    );
    final sale2 = LedgerRecord(
      id: 'r2',
      categoryId: 'c1',
      subtype: '日抛体验版',
      cost: 10,
      price: 8,
      occurredAt: DateTime(2026, 12, 1, 10, 0),
    );
    final stock = LedgerRecord(
      id: 'r3',
      categoryId: 'c1',
      subtype: LedgerRecord.stockpileSubtype,
      cost: 200,
      price: 0,
      occurredAt: DateTime(2026, 12, 16, 9, 30),
      note: '进货 10 张备货',
      isStockpile: true,
    );

    expect(sale1.profit, 40);
    expect(sale1.marginPercent, closeTo(58.82, 0.02));
    expect(sale2.profit, -2);
    expect(stock.profit, 0);
    expect(stock.marginPercent, 0);

    // Stockpile MUST NOT distort sales profit or margin!
    final summary = LedgerSummary.fromRecords([sale1, sale2, stock]);
    expect(summary.totalCost, 38);
    expect(summary.totalRevenue, 76);
    expect(summary.totalProfit, 38);
    expect(summary.marginPercent, closeTo(50.0, 0.01));
    expect(summary.saleCount, 2);
    expect(summary.totalStockpileCost, 200);
    expect(summary.stockpileCount, 1);
    expect(summary.count, 3);

    expect(
      LedgerFormatters.matchesPeriod(sale1.occurredAt, PeriodFilter.today, now: now),
      isTrue,
    );
    expect(
      LedgerFormatters.matchesPeriod(sale2.occurredAt, PeriodFilter.today, now: now),
      isFalse,
    );
    expect(
      LedgerFormatters.matchesPeriod(sale2.occurredAt, PeriodFilter.month, now: now),
      isTrue,
    );

    final csv = LedgerFormatters.buildCsv(
      records: [sale1, stock],
      categoryById: {'c1': cat},
    );
    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv.contains('"售卖"'), isTrue);
    expect(csv.contains('"囤货"'), isTrue);
    expect(csv.contains('200.00'), isTrue);
    expect(csv.contains('进货 10 张备货'), isTrue);
  });

  test('SQLite v1 -> v2 upgrade migration preserves records and supports stockpile CRUD', () async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    // Simulate legacy v1 schema without is_stockpile column
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        subtypes_json TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE records (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        subtype TEXT NOT NULL,
        cost REAL NOT NULL,
        price REAL NOT NULL,
        occurred_at INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.insert('categories', {
      'id': 'c_old',
      'name': '潮玩周边',
      'color_hex': '#F27B29',
      'subtypes_json': '["盲盒确认款"]',
      'sort_order': 0,
    });
    await db.insert('records', {
      'id': 'r_old',
      'category_id': 'c_old',
      'subtype': '盲盒确认款',
      'cost': 59.0,
      'price': 99.0,
      'occurred_at': DateTime(2026, 12, 14, 12, 0).millisecondsSinceEpoch,
      'note': 'v1旧账',
    });

    await DatabaseService.onUpgradeSchema(db, 1, 2);
    await DatabaseService.instance.initForTest(db);

    final stockRec = LedgerRecord(
      id: 'r_stock',
      categoryId: 'c_old',
      subtype: LedgerRecord.stockpileSubtype,
      cost: 300,
      price: 0,
      occurredAt: DateTime(2026, 12, 16, 10, 0),
      note: '端盒备货',
      isStockpile: true,
    );
    await DatabaseService.instance.upsertRecord(stockRec);

    final loadedRecs = await DatabaseService.instance.loadRecords();
    expect(loadedRecs.length, 2);
    expect(loadedRecs.first.isStockpile, isTrue);
    expect(loadedRecs.first.note, '端盒备货');
    expect(loadedRecs.last.isStockpile, isFalse);
    expect(loadedRecs.last.profit, 40);

    final loadedCats = await DatabaseService.instance.loadCategories();
    final backupJson = LedgerBackup(
      schemaVersion: 2,
      exportedAt: DateTime(2026, 12, 16),
      categories: loadedCats,
      records: loadedRecs,
    ).toPrettyJson();

    await DatabaseService.instance.deleteRecords(['r_old', 'r_stock']);
    expect((await DatabaseService.instance.loadRecords()).isEmpty, isTrue);

    final parsed = LedgerBackup.fromJsonString(backupJson);
    await DatabaseService.instance.restoreBackup(parsed);
    final restored = await DatabaseService.instance.loadRecords();
    expect(restored.length, 2);
    expect(restored.where((r) => r.isStockpile).length, 1);

    await db.close();
  });

  test('all 6 pixel themes resolve cleanly', () {
    expect(PixelPalette.all.length, 6);
    expect(PixelPalette.parseId('cream'), PixelThemeId.cream);
    expect(PixelPalette.parseId('midnight'), PixelThemeId.midnight);
    expect(PixelPalette.parseId('matcha'), PixelThemeId.matcha);
    expect(PixelPalette.parseId('sakura'), PixelThemeId.sakura);
    expect(PixelPalette.parseId('sunset'), PixelThemeId.sunset);
    expect(PixelPalette.parseId('ocean'), PixelThemeId.ocean);
    expect(PixelPalette.parseId('unknown'), PixelThemeId.cream);
    for (final p in PixelPalette.all) {
      expect(p.toThemeData().colorScheme.primary, p.accent);
    }
  });
}
