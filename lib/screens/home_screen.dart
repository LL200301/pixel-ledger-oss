// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/ledger_models.dart';
import '../services/database_service.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel_sheets.dart';
import '../widgets/pixel_trend_chart.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.palette,
    required this.onSelectTheme,
  });

  final PixelPalette palette;
  final Future<void> Function(PixelThemeId id) onSelectTheme;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  List<LedgerCategory> _categories = [];
  List<LedgerRecord> _records = [];
  bool _loading = true;

  PeriodFilter _period = PeriodFilter.all;
  String? _activeCategoryId; // null == 全部
  RecordFilter _recordFilter = RecordFilter.all;
  SortField _sortField = SortField.dateDesc;
  bool _showChart = false;
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    final cats = await DatabaseService.instance.loadCategories();
    final recs = await DatabaseService.instance.loadRecords();
    if (!mounted) return;
    setState(() {
      _categories = cats;
      _records = recs;
      _loading = false;
    });
  }

  Map<String, LedgerCategory> get _catMap =>
      {for (final c in _categories) c.id: c};

  List<LedgerRecord> get _periodRecords => _records
      .where((r) => LedgerFormatters.matchesPeriod(r.occurredAt, _period))
      .toList();

  List<LedgerRecord> get _filteredRecords {
    final q = _searchCtrl.text.trim().toLowerCase();
    final map = _catMap;
    final list = _periodRecords.where((r) {
      if (_activeCategoryId != null && r.categoryId != _activeCategoryId) {
        return false;
      }
      switch (_recordFilter) {
        case RecordFilter.all:
          break;
        case RecordFilter.salesOnly:
          if (r.isStockpile) return false;
        case RecordFilter.stockpileOnly:
          if (!r.isStockpile) return false;
        case RecordFilter.profitOnly:
          if (r.isStockpile || r.profit <= 0) return false;
        case RecordFilter.lossOrEven:
          if (r.isStockpile || r.profit > 0) return false;
      }
      if (q.isNotEmpty) {
        final catName = map[r.categoryId]?.name ?? '';
        final kindTag = r.isStockpile ? '囤货' : '售卖';
        final hay =
            '$kindTag $catName ${r.subtype} ${r.note} ${LedgerFormatters.dateTime(r.occurredAt)}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    switch (_sortField) {
      case SortField.dateDesc:
        list.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
      case SortField.profitDesc:
        list.sort((a, b) {
          if (a.isStockpile != b.isStockpile) return a.isStockpile ? 1 : -1;
          return b.profit.compareTo(a.profit);
        });
      case SortField.priceDesc:
        list.sort((a, b) => b.price.compareTo(a.price));
      case SortField.costDesc:
        list.sort((a, b) => b.cost.compareTo(a.cost));
    }
    return list;
  }

  Future<void> _addSubtypeToCategory(String catId, String newSubtype) async {
    final idx = _categories.indexWhere((c) => c.id == catId);
    if (idx == -1) return;
    final cat = _categories[idx];
    if (cat.subtypes.contains(newSubtype)) return;
    final updated = cat.copyWith(subtypes: [...cat.subtypes, newSubtype]);
    await DatabaseService.instance.upsertCategory(updated);
    if (!mounted) return;
    setState(() => _categories[idx] = updated);
  }

  Future<void> _openThemePicker() async {
    final chosen = await showPixelThemeSheet(
      context,
      current: widget.palette,
    );
    if (chosen != null) {
      await widget.onSelectTheme(chosen);
    }
  }

  Future<void> _openAddCategory() async {
    final created = await showCategoryEditorSheet(
      context,
      palette: widget.palette,
      nextOrder: _categories.length,
    );
    if (created == null) return;
    await DatabaseService.instance.upsertCategory(created);
    await _loadAll();
    if (!mounted) return;
    setState(() => _activeCategoryId = created.id);
    _showSnack('已添加大类「${created.name}」');
  }

  Future<void> _openCategoryManager() async {
    final p = widget.palette;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.72,
              ),
              decoration: BoxDecoration(
                color: p.bg,
                border: Border(top: BorderSide(color: p.border, width: 3)),
              ),
              padding: EdgeInsets.fromLTRB(
                16,
                14,
                16,
                16 + MediaQuery.of(ctx).viewPadding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '管理大类与子类别',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: p.ink,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () async {
                          final created = await showCategoryEditorSheet(
                            context,
                            palette: p,
                            nextOrder: _categories.length,
                          );
                          if (created != null) {
                            await DatabaseService.instance
                                .upsertCategory(created);
                            await _loadAll();
                            setSheetState(() {});
                          }
                        },
                        child: PixelBox(
                          palette: p,
                          color: p.accent,
                          shadowOffset: 2,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            '+ 新建',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: p.accentText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _categories.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final c = _categories[idx];
                        return PixelBox(
                          palette: p,
                          shadowOffset: 2,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: parseHexColor(c.colorHex),
                                  border: Border.all(color: p.border, width: 1.5),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.name,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: p.ink,
                                      ),
                                    ),
                                    Text(
                                      '囤货 · ${c.subtypes.join(' · ')}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: p.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.edit_outlined, size: 18, color: p.inkSecondary),
                                onPressed: () async {
                                  final edited = await showCategoryEditorSheet(
                                    context,
                                    palette: p,
                                    initial: c,
                                    nextOrder: c.sortOrder,
                                  );
                                  if (edited != null) {
                                    await DatabaseService.instance
                                        .upsertCategory(edited);
                                    await _loadAll();
                                    setSheetState(() {});
                                  }
                                },
                              ),
                              if (_categories.length > 1)
                                IconButton(
                                  icon: Icon(Icons.delete_outline, size: 18, color: p.loss),
                                  onPressed: () async {
                                    await DatabaseService.instance
                                        .deleteCategory(c.id);
                                    if (_activeCategoryId == c.id) {
                                      _activeCategoryId = null;
                                    }
                                    await _loadAll();
                                    setSheetState(() {});
                                  },
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openAddOrEditRecord({LedgerRecord? initial}) async {
    if (_categories.isEmpty) {
      await _openAddCategory();
      if (_categories.isEmpty) return;
    }
    if (!mounted) return;
    final defaultCatId = _activeCategoryId ?? _categories.first.id;
    final saved = await showRecordEditorSheet(
      context,
      palette: widget.palette,
      categories: _categories,
      defaultCategoryId: defaultCatId,
      onAddSubtype: _addSubtypeToCategory,
      initial: initial,
    );
    if (saved == null) return;
    await DatabaseService.instance.upsertRecord(saved);
    await _loadAll();
    if (saved.isStockpile) {
      _showSnack(
        initial == null
            ? '已记囤货：-¥${LedgerFormatters.compactMoney(saved.cost)}'
            : '已更新囤货记录',
      );
    } else {
      _showSnack(
        initial == null
            ? '已记一笔：${saved.subtype} (${LedgerFormatters.signedCompact(saved.profit)})'
            : '已更新：${saved.subtype}',
      );
    }
  }

  Future<void> _quickChangeSubtype(LedgerRecord rec) async {
    final res = await showSubtypeComboboxSheet(
      context,
      palette: widget.palette,
      categories: _categories,
      currentCategoryId: rec.categoryId,
      currentSubtype: rec.subtype,
      currentIsStockpile: rec.isStockpile,
    );
    if (res == null) return;
    if (res.createdSubtype) {
      await _addSubtypeToCategory(res.categoryId, res.subtype);
    }
    final updated = rec.copyWith(
      categoryId: res.categoryId,
      subtype: res.isStockpile ? LedgerRecord.stockpileSubtype : res.subtype,
      isStockpile: res.isStockpile,
      price: res.isStockpile ? 0.0 : rec.price,
    );
    await DatabaseService.instance.upsertRecord(updated);
    await _loadAll();
  }

  Future<void> _quickEditAmount(
    LedgerRecord rec, {
    required bool isCost,
  }) async {
    final p = widget.palette;
    final label = rec.isStockpile ? '囤货成本' : (isCost ? '成本价' : '售价');
    final ctrl = TextEditingController(
      text: LedgerFormatters.compactMoney(isCost ? rec.cost : rec.price),
    );
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: PixelBox(
          palette: p,
          borderWidth: 3,
          shadowOffset: 4,
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '修改$label · ${rec.subtype}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: rec.isStockpile ? p.stock : p.ink,
                ),
                decoration: InputDecoration(
                  prefixText: '¥ ',
                  filled: true,
                  fillColor: p.surface,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: p.border, width: 2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: p.accent, width: 2.5),
                  ),
                ),
                onSubmitted: (v) =>
                    Navigator.pop(ctx, double.tryParse(v.trim())),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: PixelBox(
                      palette: p,
                      shadowOffset: 2,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        '取消',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () =>
                        Navigator.pop(ctx, double.tryParse(ctrl.text.trim())),
                    child: PixelBox(
                      palette: p,
                      color: p.accent,
                      shadowOffset: 2,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: Text(
                        '确定',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: p.accentText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    ctrl.dispose();
    if (result == null || result < 0) return;
    final updated =
        isCost ? rec.copyWith(cost: result) : rec.copyWith(price: result);
    await DatabaseService.instance.upsertRecord(updated);
    await _loadAll();
  }

  Future<void> _quickEditNote(LedgerRecord rec) async {
    final p = widget.palette;
    final ctrl = TextEditingController(text: rec.note);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: PixelBox(
          palette: p,
          borderWidth: 3,
          shadowOffset: 4,
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '编辑囤货备注',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                autofocus: true,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
                decoration: InputDecoration(
                  hintText: '输入进货数量、渠道或说明',
                  hintStyle: TextStyle(fontSize: 12.5, color: p.inkTertiary),
                  filled: true,
                  fillColor: p.surface,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: p.border, width: 2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: p.accent, width: 2.5),
                  ),
                ),
                onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: PixelBox(
                      palette: p,
                      shadowOffset: 2,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        '取消',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx, ctrl.text.trim()),
                    child: PixelBox(
                      palette: p,
                      color: p.accent,
                      shadowOffset: 2,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: Text(
                        '确定',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: p.accentText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    ctrl.dispose();
    if (result == null) return;
    await DatabaseService.instance.upsertRecord(rec.copyWith(note: result));
    await _loadAll();
  }

  Future<void> _duplicateRecord(LedgerRecord src) async {
    final copy = LedgerRecord(
      id: 'rec_${DateTime.now().millisecondsSinceEpoch}',
      categoryId: src.categoryId,
      subtype: src.subtype,
      cost: src.cost,
      price: src.price,
      occurredAt: DateTime.now(),
      note: src.note,
      isStockpile: src.isStockpile,
    );
    await DatabaseService.instance.upsertRecord(copy);
    await _loadAll();
    _showSnack('已复制：${copy.subtype}');
  }

  Future<void> _duplicateLatest() async {
    final list = _filteredRecords;
    if (list.isEmpty) {
      await _openAddOrEditRecord();
      return;
    }
    await _duplicateRecord(list.first);
  }

  Future<void> _deleteRecordsWithUndo(List<LedgerRecord> targets) async {
    if (targets.isEmpty) return;
    final ids = targets.map((e) => e.id).toList();
    await DatabaseService.instance.deleteRecords(ids);
    setState(() => _selectedIds.removeAll(ids));
    await _loadAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已删除 ${targets.length} 条记录'),
        action: SnackBarAction(
          label: '撤销',
          textColor: widget.palette.coinBg,
          onPressed: () async {
            for (final r in targets) {
              await DatabaseService.instance.upsertRecord(r);
            }
            await _loadAll();
          },
        ),
      ),
    );
  }

  Future<void> _exportCsv() async {
    final list = _filteredRecords;
    if (list.isEmpty) {
      _showSnack('当前没有可导出的账目');
      return;
    }
    final csv = LedgerFormatters.buildCsv(
      records: list,
      categoryById: _catMap,
    );
    final dir = await getTemporaryDirectory();
    final file = File(
      p.join(
        dir.path,
        '像素账本_${LedgerFormatters.dateOnly(DateTime.now())}.csv',
      ),
    );
    await file.writeAsString(csv, encoding: utf8);
    await Share.shareXFiles([XFile(file.path)], text: '像素账本 CSV 导出');
  }

  Future<void> _exportJsonBackup() async {
    final backup = LedgerBackup(
      schemaVersion: 2,
      exportedAt: DateTime.now(),
      categories: _categories,
      records: _records,
    );
    final dir = await getTemporaryDirectory();
    final file = File(
      p.join(
        dir.path,
        'pixel_ledger_backup_${LedgerFormatters.dateOnly(DateTime.now())}.json',
      ),
    );
    await file.writeAsString(backup.toPrettyJson(), encoding: utf8);
    await Share.shareXFiles([XFile(file.path)], text: '像素账本 JSON 备份');
  }

  Future<void> _importJsonBackup() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked == null || picked.files.single.path == null) return;
    try {
      final raw = await File(picked.files.single.path!).readAsString();
      final backup = LedgerBackup.fromJsonString(raw);
      await DatabaseService.instance.restoreBackup(backup);
      setState(() {
        _activeCategoryId = null;
        _selectedIds.clear();
      });
      await _loadAll();
      _showSnack('已恢复 ${backup.records.length} 条记录');
    } catch (e) {
      _showSnack('导入失败：${e.toString()}');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final list = _filteredRecords;
    final summary = LedgerSummary.fromRecords(list);
    final periodCounts = <String, int>{};
    for (final r in _periodRecords) {
      periodCounts[r.categoryId] = (periodCounts[r.categoryId] ?? 0) + 1;
    }

    return Scaffold(
      backgroundColor: p.bg,
      body: PixelDotBackground(
        palette: p,
        child: SafeArea(
          child: Column(
            children: [
              _buildTopBar(p),
              Expanded(
                child: _loading
                    ? Center(
                        child: Text(
                          'LOADING...',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: p.inkSecondary,
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 28),
                        children: [
                          _buildCompactKpiBar(p, summary),
                          if (_showChart) ...[
                            const SizedBox(height: 10),
                            PixelTrendChart(palette: p, records: list),
                          ],
                          const SizedBox(height: 10),
                          _buildLedgerSheet(p, list, periodCounts),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(PixelPalette p) {
    return Container(
      decoration: BoxDecoration(
        color: p.barBg,
        border: Border(bottom: BorderSide(color: p.border, width: 3)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        children: [
          Row(
            children: [
              PixelCoinIcon(palette: p, size: 28),
              const SizedBox(width: 8),
              Text(
                '像素账本',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: p.ink,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              _TopIconBtn(
                palette: p,
                icon: Icons.palette_outlined,
                tooltip: '切换像素主题',
                onTap: _openThemePicker,
              ),
              const SizedBox(width: 6),
              _TopIconBtn(
                palette: p,
                icon: Icons.show_chart,
                active: _showChart,
                tooltip: '收益趋势图',
                onTap: () => setState(() => _showChart = !_showChart),
              ),
              const SizedBox(width: 6),
              _TopIconBtn(
                palette: p,
                icon: Icons.tune,
                tooltip: '设置与导出',
                onTap: () => showSettingsSheet(
                  context,
                  palette: p,
                  onOpenThemePicker: _openThemePicker,
                  onManageCategories: _openCategoryManager,
                  onExportCsv: _exportCsv,
                  onExportJson: _exportJsonBackup,
                  onImportJson: _importJsonBackup,
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => _openAddOrEditRecord(),
                child: PixelBox(
                  palette: p,
                  color: p.accent,
                  shadowOffset: 2,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, size: 15, color: p.accentText),
                      const SizedBox(width: 2),
                      Text(
                        '记一笔',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: p.accentText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              border: Border.all(color: p.border, width: 2),
            ),
            child: Row(
              children: [
                for (final entry in const [
                  (PeriodFilter.today, '今日'),
                  (PeriodFilter.week, '本周'),
                  (PeriodFilter.month, '本月'),
                  (PeriodFilter.all, '全部'),
                ])
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _period = entry.$1;
                        _selectedIds.clear();
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        decoration: _period == entry.$1
                            ? BoxDecoration(
                                color: p.surface,
                                border: Border.all(color: p.border, width: 1.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: p.shadow,
                                    offset: const Offset(1.5, 1.5),
                                    blurRadius: 0,
                                  ),
                                ],
                              )
                            : null,
                        alignment: Alignment.center,
                        child: Text(
                          entry.$2,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: _period == entry.$1
                                ? FontWeight.w900
                                : FontWeight.w700,
                            color: _period == entry.$1
                                ? p.ink
                                : p.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Calm Unified Compact Pixel KPI Card (4 bottom metrics including 累计囤货)
  Widget _buildCompactKpiBar(PixelPalette p, LedgerSummary s) {
    final periodLabel = switch (_period) {
      PeriodFilter.today => '今日销售净收益',
      PeriodFilter.week => '本周销售净收益',
      PeriodFilter.month => '本月销售净收益',
      PeriodFilter.all => '累计销售净收益',
    };
    final catLabel = _activeCategoryId == null
        ? '全部品类'
        : (_catMap[_activeCategoryId!]?.name ?? '全部');
    final isPos = s.totalProfit >= 0;

    return PixelBox(
      palette: p,
      borderWidth: 3,
      shadowOffset: 4,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$periodLabel · $catLabel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: p.inkSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isPos ? p.profitBg : p.lossBg,
                        border: Border.all(
                          color: isPos ? p.profit : p.loss,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        '毛利率 ${s.marginPercent.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isPos ? p.profit : p.loss,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      LedgerFormatters.signedFixed(s.totalProfit),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: isPos ? p.profit : p.loss,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.stockpileCount > 0
                            ? '${s.saleCount} 笔售出 · ${s.stockpileCount} 笔囤货'
                            : '${s.saleCount} 笔售出',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: p.inkTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(height: 2, color: p.border),
          IntrinsicHeight(
            child: Row(
              children: [
                _MiniKpiCell(
                  palette: p,
                  label: '总售价',
                  value: '¥${LedgerFormatters.compactMoney(s.totalRevenue)}',
                  valueColor: p.ink,
                ),
                Container(width: 1.5, color: p.divider),
                _MiniKpiCell(
                  palette: p,
                  label: '销售成本',
                  value: '¥${LedgerFormatters.compactMoney(s.totalCost)}',
                  valueColor: p.ink,
                ),
                Container(width: 1.5, color: p.divider),
                _MiniKpiCell(
                  palette: p,
                  label: '单均收益',
                  value: LedgerFormatters.signedCompact(s.avgProfit),
                  valueColor: s.avgProfit >= 0 ? p.profit : p.loss,
                ),
                Container(width: 1.5, color: p.divider),
                _MiniKpiCell(
                  palette: p,
                  label: '累计囤货',
                  value: '¥${LedgerFormatters.compactMoney(s.totalStockpileCost)}',
                  valueColor: s.totalStockpileCost > 0 ? p.stock : p.inkSecondary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLedgerSheet(
    PixelPalette p,
    List<LedgerRecord> list,
    Map<String, int> periodCounts,
  ) {
    return PixelBox(
      palette: p,
      borderWidth: 3,
      shadowOffset: 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: p.barBg,
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _CategoryTabPill(
                        palette: p,
                        label: '全部',
                        count: _periodRecords.length,
                        active: _activeCategoryId == null,
                        onTap: () => setState(() {
                          _activeCategoryId = null;
                          _selectedIds.clear();
                        }),
                      ),
                      const SizedBox(width: 6),
                      for (final c in _categories) ...[
                        _CategoryTabPill(
                          palette: p,
                          label: c.name,
                          dotColor: parseHexColor(c.colorHex),
                          count: periodCounts[c.id] ?? 0,
                          active: _activeCategoryId == c.id,
                          onTap: () => setState(() {
                            _activeCategoryId = c.id;
                            _selectedIds.clear();
                          }),
                        ),
                        const SizedBox(width: 6),
                      ],
                      GestureDetector(
                        onTap: _openAddCategory,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceAlt,
                            border: Border.all(color: p.border, width: 2),
                          ),
                          child: Text(
                            '+ 添加大类',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: p.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: '搜索子类别 / 囤货备注 / 日期...',
                    hintStyle: TextStyle(fontSize: 12, color: p.inkTertiary),
                    prefixIcon: Icon(Icons.search, size: 16, color: p.inkSecondary),
                    prefixIconConstraints: const BoxConstraints(minWidth: 34),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                            child: Icon(Icons.close, size: 16, color: p.inkSecondary),
                          )
                        : null,
                    filled: true,
                    fillColor: p.surface,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: p.border, width: 2),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: p.accent, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _PixelDropdownChip<RecordFilter>(
                        palette: p,
                        value: _recordFilter,
                        items: const [
                          (RecordFilter.all, '全部记录'),
                          (RecordFilter.salesOnly, '仅看售卖'),
                          (RecordFilter.stockpileOnly, '仅看囤货'),
                          (RecordFilter.profitOnly, '仅看盈利'),
                          (RecordFilter.lossOrEven, '亏损/持平'),
                        ],
                        onChanged: (v) => setState(() => _recordFilter = v),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _PixelDropdownChip<SortField>(
                        palette: p,
                        value: _sortField,
                        items: const [
                          (SortField.dateDesc, '按日期新'),
                          (SortField.profitDesc, '按收益高'),
                          (SortField.priceDesc, '按售价高'),
                          (SortField.costDesc, '按成本高'),
                        ],
                        onChanged: (v) => setState(() => _sortField = v),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: _duplicateLatest,
                      child: PixelBox(
                        palette: p,
                        color: p.surface,
                        shadowOffset: 2,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.copy, size: 13, color: p.ink),
                            const SizedBox(width: 4),
                            Text(
                              '复制上条',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: p.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(height: 2, color: p.border),

          if (_selectedIds.isNotEmpty)
            Container(
              color: p.surfaceHover,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Text(
                    '已选 ${_selectedIds.length} 项',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: p.ink,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() => _selectedIds.clear()),
                    child: Text(
                      '取消',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.inkSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  GestureDetector(
                    onTap: () {
                      final targets = _records
                          .where((r) => _selectedIds.contains(r.id))
                          .toList();
                      _deleteRecordsWithUndo(targets);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.lossBg,
                        border: Border.all(color: p.loss, width: 1.5),
                      ),
                      child: Text(
                        '批量删除',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: p.loss,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
              child: Column(
                children: [
                  PixelCoinIcon(palette: p, size: 36),
                  const SizedBox(height: 10),
                  Text(
                    '当前还没有符合条件的记录',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '点击右上角「+ 记一笔」记录售卖或囤货',
                    style: TextStyle(fontSize: 12, color: p.inkTertiary),
                  ),
                ],
              ),
            )
          else
            for (int i = 0; i < list.length; i++) ...[
              _buildRecordRow(p, list[i]),
              if (i != list.length - 1) Container(height: 1.5, color: p.divider),
            ],

          Container(
            color: p.barBg,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                Text(
                  '绿=销售收益 · 琥珀=囤货成本 · 长按多选',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: p.inkSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  '${list.length}/${_records.length} 条',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: p.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Sub-pixel aligned Row: Sale (18 | 9+9 | 11) vs Stockpile (18 | 18 note | 11 amber cost)
  Widget _buildRecordRow(PixelPalette p, LedgerRecord rec) {
    final cat = _catMap[rec.categoryId];
    final catName = cat?.name ?? '未分类';
    final dotColor = parseHexColor(cat?.colorHex ?? '#3B6EF6');
    final isPos = rec.profit >= 0;
    final selected = _selectedIds.contains(rec.id);

    return GestureDetector(
      onLongPress: () {
        setState(() {
          if (selected) {
            _selectedIds.remove(rec.id);
          } else {
            _selectedIds.add(rec.id);
          }
        });
      },
      child: Container(
        color: selected ? p.surfaceHover : p.surface,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
        child: Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_selectedIds.isNotEmpty) ...[
                    GestureDetector(
                      onTap: () => setState(() {
                        if (selected) {
                          _selectedIds.remove(rec.id);
                        } else {
                          _selectedIds.add(rec.id);
                        }
                      }),
                      child: Container(
                        width: 24,
                        alignment: Alignment.center,
                        child: Icon(
                          selected
                              ? Icons.check_box
                              : Icons.check_box_outline_blank,
                          size: 18,
                          color: selected ? p.accent : p.inkSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  // Column 1 (flex 18): Subtype Combobox (unified calm surface!)
                  Expanded(
                    flex: 18,
                    child: GestureDetector(
                      onTap: () => _quickChangeSubtype(rec),
                      child: PixelBox(
                        palette: p,
                        shadowOffset: 2,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 6,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: dotColor,
                                    border: Border.all(
                                      color: p.border,
                                      width: 1,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    catName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.inkSecondary,
                                    ),
                                  ),
                                ),
                                Text(
                                  '▾',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              rec.isStockpile
                                  ? LedgerRecord.stockpileSubtype
                                  : rec.subtype,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: rec.isStockpile ? p.stock : p.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Middle Zone (flex 18): Exact same horizontal span for BOTH sale & stockpile!
                  Expanded(
                    flex: 18,
                    child: rec.isStockpile
                        ? GestureDetector(
                            onTap: () => _quickEditNote(rec),
                            child: PixelBox(
                              palette: p,
                              shadowOffset: 2,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 6,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '备注',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: p.inkTertiary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    rec.note.isNotEmpty ? rec.note : '点击填写备货备注',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: rec.note.isNotEmpty
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                      color: rec.note.isNotEmpty
                                          ? p.inkSecondary
                                          : p.inkTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _quickEditAmount(rec, isCost: true),
                                  child: PixelBox(
                                    palette: p,
                                    shadowOffset: 2,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 6,
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '成本',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: p.inkTertiary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '¥${LedgerFormatters.compactMoney(rec.cost)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: p.inkSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _quickEditAmount(rec, isCost: false),
                                  child: PixelBox(
                                    palette: p,
                                    shadowOffset: 2,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 6,
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '售价',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: p.inkTertiary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '¥${LedgerFormatters.compactMoney(rec.price)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: p.ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(width: 6),

                  // Column 3 (flex 11): Single Right-Hand Semantic Color Rail!
                  Expanded(
                    flex: 11,
                    child: rec.isStockpile
                        ? GestureDetector(
                            onTap: () => _quickEditAmount(rec, isCost: true),
                            child: PixelBox(
                              palette: p,
                              color: p.stockBg,
                              borderColor: p.stock,
                              shadowColor: p.stock,
                              shadowOffset: 2,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 6,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '囤货',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: p.stock,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '-¥${LedgerFormatters.compactMoney(rec.cost)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                      color: p.stock,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : GestureDetector(
                            onTap: () => _openAddOrEditRecord(initial: rec),
                            child: PixelBox(
                              palette: p,
                              color: isPos ? p.profitBg : p.lossBg,
                              borderColor: isPos ? p.profit : p.loss,
                              shadowColor: isPos ? p.profit : p.loss,
                              shadowOffset: 2,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 6,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '收益',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: isPos ? p.profit : p.loss,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    LedgerFormatters.signedCompact(rec.profit),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                      color: isPos ? p.profit : p.loss,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _openAddOrEditRecord(initial: rec),
                    child: Text(
                      rec.isStockpile
                          ? '${LedgerFormatters.dateTime(rec.occurredAt)} · 囤货成本'
                          : '${LedgerFormatters.dateTime(rec.occurredAt)} · 率 ${rec.marginPercent.toStringAsFixed(0)}%${rec.note.isNotEmpty ? ' · ${rec.note}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.inkTertiary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _duplicateRecord(rec),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      '复制',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.inkSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => _deleteRecordsWithUndo([rec]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      '删除',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: p.loss,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TopIconBtn extends StatelessWidget {
  const _TopIconBtn({
    required this.palette,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final PixelPalette palette;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: PixelBox(
          palette: palette,
          color: active ? palette.activeTabBg : palette.surface,
          shadowOffset: 2,
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 16,
            color: active ? palette.activeTabText : palette.ink,
          ),
        ),
      ),
    );
  }
}

class _MiniKpiCell extends StatelessWidget {
  const _MiniKpiCell({
    required this.palette,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final PixelPalette palette;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: palette.inkSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTabPill extends StatelessWidget {
  const _CategoryTabPill({
    required this.palette,
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
    this.dotColor,
  });

  final PixelPalette palette;
  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: PixelBox(
        palette: palette,
        color: active ? palette.activeTabBg : palette.surface,
        shadowColor: active ? palette.activeTabShadow : palette.shadow,
        shadowOffset: 2,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: dotColor,
                  border: Border.all(color: palette.border, width: 1.2),
                ),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: active ? palette.activeTabText : palette.ink,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: active
                    ? palette.activeTabText.withOpacity(0.78)
                    : palette.inkTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PixelDropdownChip<T> extends StatelessWidget {
  const _PixelDropdownChip({
    required this.palette,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final PixelPalette palette;
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.border, width: 2),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: palette.surface,
          icon: Icon(Icons.arrow_drop_down, size: 18, color: palette.ink),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: palette.ink,
          ),
          items: [
            for (final it in items)
              DropdownMenuItem<T>(
                value: it.$1,
                child: Text(it.$2, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}
