// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:convert';

enum PeriodFilter { today, week, month, all }

enum RecordFilter { all, salesOnly, stockpileOnly, profitOnly, lossOrEven }

enum SortField { dateDesc, profitDesc, priceDesc, costDesc }

class LedgerCategory {
  const LedgerCategory({
    required this.id,
    required this.name,
    required this.colorHex,
    required this.subtypes,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final String colorHex;
  final List<String> subtypes;
  final int sortOrder;

  LedgerCategory copyWith({
    String? name,
    String? colorHex,
    List<String>? subtypes,
    int? sortOrder,
  }) {
    return LedgerCategory(
      id: id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      subtypes: subtypes ?? this.subtypes,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toDb() => {
        'id': id,
        'name': name,
        'color_hex': colorHex,
        'subtypes_json': jsonEncode(subtypes),
        'sort_order': sortOrder,
      };

  factory LedgerCategory.fromDb(Map<String, Object?> row) {
    final raw = row['subtypes_json'] as String? ?? '[]';
    final decoded = (jsonDecode(raw) as List<dynamic>)
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return LedgerCategory(
      id: row['id'] as String,
      name: row['name'] as String,
      colorHex: row['color_hex'] as String? ?? '#3B6EF6',
      subtypes: decoded,
      sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'colorHex': colorHex,
        'subtypes': subtypes,
        'sortOrder': sortOrder,
      };

  factory LedgerCategory.fromJson(Map<String, dynamic> map) {
    return LedgerCategory(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      colorHex: (map['colorHex'] ?? '#3B6EF6').toString(),
      subtypes: ((map['subtypes'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

class LedgerRecord {
  const LedgerRecord({
    required this.id,
    required this.categoryId,
    required this.subtype,
    required this.cost,
    required this.price,
    required this.occurredAt,
    this.note = '',
    this.isStockpile = false,
  });

  static const String stockpileSubtype = '囤货';

  final String id;
  final String categoryId;
  final String subtype;
  final double cost;
  final double price;
  final DateTime occurredAt;
  final String note;
  final bool isStockpile;

  double get profit => isStockpile ? 0.0 : (price - cost);

  double get marginPercent =>
      (!isStockpile && price > 0) ? (profit / price) * 100.0 : 0.0;

  LedgerRecord copyWith({
    String? categoryId,
    String? subtype,
    double? cost,
    double? price,
    DateTime? occurredAt,
    String? note,
    bool? isStockpile,
  }) {
    return LedgerRecord(
      id: id,
      categoryId: categoryId ?? this.categoryId,
      subtype: subtype ?? this.subtype,
      cost: cost ?? this.cost,
      price: price ?? this.price,
      occurredAt: occurredAt ?? this.occurredAt,
      note: note ?? this.note,
      isStockpile: isStockpile ?? this.isStockpile,
    );
  }

  Map<String, Object?> toDb() => {
        'id': id,
        'category_id': categoryId,
        'subtype': subtype,
        'cost': cost,
        'price': isStockpile ? 0.0 : price,
        'occurred_at': occurredAt.millisecondsSinceEpoch,
        'note': note,
        'is_stockpile': isStockpile ? 1 : 0,
      };

  factory LedgerRecord.fromDb(Map<String, Object?> row) {
    final stockFlag = ((row['is_stockpile'] as num?)?.toInt() ?? 0) == 1;
    return LedgerRecord(
      id: row['id'] as String,
      categoryId: row['category_id'] as String,
      subtype: row['subtype'] as String,
      cost: (row['cost'] as num?)?.toDouble() ?? 0,
      price: (row['price'] as num?)?.toDouble() ?? 0,
      occurredAt: DateTime.fromMillisecondsSinceEpoch(
        (row['occurred_at'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      ),
      note: row['note'] as String? ?? '',
      isStockpile: stockFlag,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'categoryId': categoryId,
        'subtype': subtype,
        'cost': cost,
        'price': isStockpile ? 0.0 : price,
        'occurredAt': occurredAt.toIso8601String(),
        'note': note,
        'isStockpile': isStockpile,
      };

  factory LedgerRecord.fromJson(Map<String, dynamic> map) {
    final isStock = map['isStockpile'] == true ||
        (map['subtype']?.toString().trim() == stockpileSubtype &&
            map['isStockpile'] != false);
    return LedgerRecord(
      id: (map['id'] ?? '').toString(),
      categoryId: (map['categoryId'] ?? '').toString(),
      subtype: (map['subtype'] ?? '').toString(),
      cost: (map['cost'] as num?)?.toDouble() ?? 0,
      price: isStock ? 0.0 : ((map['price'] as num?)?.toDouble() ?? 0),
      occurredAt: DateTime.tryParse((map['occurredAt'] ?? '').toString()) ??
          DateTime.now(),
      note: (map['note'] ?? '').toString(),
      isStockpile: isStock,
    );
  }
}

class LedgerSummary {
  const LedgerSummary({
    required this.totalCost,
    required this.totalRevenue,
    required this.totalProfit,
    required this.marginPercent,
    required this.avgProfit,
    required this.saleCount,
    required this.totalStockpileCost,
    required this.stockpileCount,
  });

  final double totalCost;
  final double totalRevenue;
  final double totalProfit;
  final double marginPercent;
  final double avgProfit;
  final int saleCount;
  final double totalStockpileCost;
  final int stockpileCount;

  int get count => saleCount + stockpileCount;

  factory LedgerSummary.fromRecords(List<LedgerRecord> records) {
    double saleCost = 0;
    double saleRev = 0;
    int sales = 0;
    double stockCost = 0;
    int stocks = 0;

    for (final r in records) {
      if (r.isStockpile) {
        stockCost += r.cost;
        stocks += 1;
      } else {
        saleCost += r.cost;
        saleRev += r.price;
        sales += 1;
      }
    }
    final profit = saleRev - saleCost;
    final margin = saleRev > 0 ? (profit / saleRev) * 100.0 : 0.0;
    final avg = sales > 0 ? profit / sales : 0.0;
    return LedgerSummary(
      totalCost: saleCost,
      totalRevenue: saleRev,
      totalProfit: profit,
      marginPercent: margin,
      avgProfit: avg,
      saleCount: sales,
      totalStockpileCost: stockCost,
      stockpileCount: stocks,
    );
  }
}

class LedgerBackup {
  const LedgerBackup({
    required this.schemaVersion,
    required this.exportedAt,
    required this.categories,
    required this.records,
  });

  final int schemaVersion;
  final DateTime exportedAt;
  final List<LedgerCategory> categories;
  final List<LedgerRecord> records;

  String toPrettyJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'pixel_ledger',
      'schemaVersion': schemaVersion,
      'exportedAt': exportedAt.toIso8601String(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'records': records.map((r) => r.toJson()).toList(),
    });
  }

  factory LedgerBackup.fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('备份文件格式无效');
    }
    final rawCats = decoded['categories'];
    final rawRecs = decoded['records'];
    if (rawCats is! List || rawRecs is! List) {
      throw const FormatException('备份缺少分类或账目数据');
    }
    final cats = rawCats
        .whereType<Map<String, dynamic>>()
        .map(LedgerCategory.fromJson)
        .where((c) => c.id.isNotEmpty && c.name.isNotEmpty)
        .toList();
    final recs = rawRecs
        .whereType<Map<String, dynamic>>()
        .map(LedgerRecord.fromJson)
        .where((r) => r.id.isNotEmpty && r.subtype.isNotEmpty)
        .toList();
    return LedgerBackup(
      schemaVersion: (decoded['schemaVersion'] as num?)?.toInt() ?? 1,
      exportedAt:
          DateTime.tryParse((decoded['exportedAt'] ?? '').toString()) ??
              DateTime.now(),
      categories: cats,
      records: recs,
    );
  }
}

class LedgerFormatters {
  static String money(double value) {
    return value.toStringAsFixed(2);
  }

  static String compactMoney(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    final s = value.toStringAsFixed(2);
    return s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  static String signedCompact(double value) {
    final sign = value > 0
        ? '+'
        : value < 0
            ? '-'
            : '';
    return '$sign¥${compactMoney(value.abs())}';
  }

  static String signedFixed(double value) {
    final sign = value > 0
        ? '+'
        : value < 0
            ? '-'
            : '';
    return '$sign¥ ${money(value.abs())}';
  }

  static String dateTime(DateTime d) {
    String p(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${p(d.month)}-${p(d.day)} ${p(d.hour)}:${p(d.minute)}';
  }

  static String dateOnly(DateTime d) {
    String p(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${p(d.month)}-${p(d.day)}';
  }

  static bool matchesPeriod(DateTime dt, PeriodFilter period, {DateTime? now}) {
    if (period == PeriodFilter.all) return true;
    final ref = now ?? DateTime.now();
    final startToday = DateTime(ref.year, ref.month, ref.day);
    switch (period) {
      case PeriodFilter.today:
        return !dt.isBefore(startToday);
      case PeriodFilter.week:
        final weekday = ref.weekday;
        final startWeek = startToday.subtract(Duration(days: weekday - 1));
        return !dt.isBefore(startWeek);
      case PeriodFilter.month:
        final startMonth = DateTime(ref.year, ref.month, 1);
        return !dt.isBefore(startMonth);
      case PeriodFilter.all:
        return true;
    }
  }

  static String buildCsv({
    required List<LedgerRecord> records,
    required Map<String, LedgerCategory> categoryById,
  }) {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final lines = <String>[
      ['记录类型', '大类', '子类别', '成本/囤货成本(¥)', '售价(¥)', '净收益(¥)', '毛利率(%)', '日期时间', '备注']
          .map(esc)
          .join(','),
    ];
    for (final r in records) {
      final catName = categoryById[r.categoryId]?.name ?? '未分类';
      lines.add([
        r.isStockpile ? '囤货' : '售卖',
        catName,
        r.subtype,
        r.cost.toStringAsFixed(2),
        r.isStockpile ? '' : r.price.toStringAsFixed(2),
        r.isStockpile ? '' : r.profit.toStringAsFixed(2),
        r.isStockpile ? '' : '${r.marginPercent.toStringAsFixed(1)}%',
        dateTime(r.occurredAt),
        r.note,
      ].map(esc).join(','));
    }
    return '\uFEFF${lines.join('\r\n')}';
  }
}
