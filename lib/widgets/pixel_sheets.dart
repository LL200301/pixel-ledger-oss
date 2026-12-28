// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

import 'package:flutter/material.dart';

import '../models/ledger_models.dart';
import '../theme/pixel_theme.dart';
import 'app_update.dart';

const List<String> kCategoryHexColors = [
  '#3B6EF6',
  '#148A4B',
  '#F27B29',
  '#9B51E0',
  '#D92B48',
  '#00A3A3',
  '#E0A100',
];

Color parseHexColor(String hex) {
  final clean = hex.replaceFirst('#', '');
  if (clean.length == 6) {
    final val = int.tryParse('FF$clean', radix: 16);
    if (val != null) return Color(val);
  }
  return const Color(0xFF3B6EF6);
}

class ComboboxSelection {
  const ComboboxSelection({
    required this.categoryId,
    required this.subtype,
    this.isStockpile = false,
    this.createdSubtype = false,
  });

  final String categoryId;
  final String subtype;
  final bool isStockpile;
  final bool createdSubtype;
}

/// 1. 6-Theme Pixel Switcher Sheet
Future<PixelThemeId?> showPixelThemeSheet(
  BuildContext context, {
  required PixelPalette current,
}) {
  return showModalBottomSheet<PixelThemeId>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.78,
        ),
        decoration: BoxDecoration(
          color: current.bg,
          border: Border(top: BorderSide(color: current.border, width: 3)),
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
                  '选择像素主题（共 ${PixelPalette.all.length} 套皮肤）',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: current.ink,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.pop(ctx),
                  child: Icon(Icons.close, size: 20, color: current.inkSecondary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: PixelPalette.all.length,
                itemBuilder: (_, idx) {
                  final theme = PixelPalette.all[idx];
                  final active = theme.id == current.id;
                  return GestureDetector(
                    onTap: () => Navigator.pop(ctx, theme.id),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: theme.surface,
                        border: Border.all(
                          color: active ? theme.accent : theme.border,
                          width: active ? 3 : 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: theme.shadow,
                            offset: const Offset(3, 3),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 36,
                            decoration: BoxDecoration(
                              color: theme.bg,
                              border: Border.all(color: theme.border, width: 2),
                            ),
                            child: Column(
                              children: [
                                Container(height: 10, color: theme.barBg),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Expanded(child: Container(color: theme.accent)),
                                      Expanded(child: Container(color: theme.profit)),
                                      Expanded(child: Container(color: theme.stock)),
                                      Expanded(child: Container(color: theme.coinBg)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  theme.name,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: theme.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  theme.subtitle,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: theme.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (active)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: theme.activeTabBg,
                                border: Border.all(color: theme.border, width: 1.5),
                              ),
                              child: Text(
                                '使用中',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: theme.activeTabText,
                                ),
                              ),
                            ),
                        ],
                      ),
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
}

/// 2. Subtype Combobox Sheet (Every Category Automatically Includes 囤货!)
Future<ComboboxSelection?> showSubtypeComboboxSheet(
  BuildContext context, {
  required PixelPalette palette,
  required List<LedgerCategory> categories,
  required String currentCategoryId,
  required String currentSubtype,
  bool currentIsStockpile = false,
}) {
  return showModalBottomSheet<ComboboxSelection>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SubtypeComboboxBody(
      palette: palette,
      categories: categories,
      currentCategoryId: currentCategoryId,
      currentSubtype: currentSubtype,
      currentIsStockpile: currentIsStockpile,
    ),
  );
}

class _SubtypeComboboxBody extends StatefulWidget {
  const _SubtypeComboboxBody({
    required this.palette,
    required this.categories,
    required this.currentCategoryId,
    required this.currentSubtype,
    required this.currentIsStockpile,
  });

  final PixelPalette palette;
  final List<LedgerCategory> categories;
  final String currentCategoryId;
  final String currentSubtype;
  final bool currentIsStockpile;

  @override
  State<_SubtypeComboboxBody> createState() => _SubtypeComboboxBodyState();
}

class _SubtypeComboboxBodyState extends State<_SubtypeComboboxBody> {
  final TextEditingController _searchCtrl = TextEditingController();
  late String _targetCatId;

  @override
  void initState() {
    super.initState();
    _targetCatId = widget.currentCategoryId;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final query = _searchCtrl.text.trim();
    final qLower = query.toLowerCase();

    final orderedCats = [
      ...widget.categories.where((c) => c.id == _targetCatId),
      ...widget.categories.where((c) => c.id != _targetCatId),
    ];

    bool exactExists = query == LedgerRecord.stockpileSubtype;
    final items = <Widget>[];
    for (final c in orderedCats) {
      final showStockOpt = qLower.isEmpty ||
          LedgerRecord.stockpileSubtype.contains(query) ||
          c.name.toLowerCase().contains(qLower);
      final matched = c.subtypes
          .where((s) => s != LedgerRecord.stockpileSubtype)
          .where((s) {
        if (qLower.isEmpty) return true;
        return s.toLowerCase().contains(qLower) ||
            c.name.toLowerCase().contains(qLower);
      }).toList();

      if (!showStockOpt && matched.isEmpty) continue;

      items.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 5),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: parseHexColor(c.colorHex),
                  border: Border.all(color: p.border, width: 1.5),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                c.name,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: p.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      );

      // Automatic restrained 囤货 option per category
      if (showStockOpt) {
        final stockSelected =
            c.id == widget.currentCategoryId && widget.currentIsStockpile;
        items.add(
          GestureDetector(
            onTap: () => Navigator.pop(
              context,
              ComboboxSelection(
                categoryId: c.id,
                subtype: LedgerRecord.stockpileSubtype,
                isStockpile: true,
              ),
            ),
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: stockSelected ? p.surfaceHover : p.surface,
                border: Border(
                  left: BorderSide(color: p.stock, width: 5),
                  top: BorderSide(
                    color: stockSelected ? p.stock : p.border,
                    width: stockSelected ? 2 : 1.5,
                  ),
                  right: BorderSide(
                    color: stockSelected ? p.stock : p.border,
                    width: stockSelected ? 2 : 1.5,
                  ),
                  bottom: BorderSide(
                    color: stockSelected ? p.stock : p.border,
                    width: stockSelected ? 2 : 1.5,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      LedgerRecord.stockpileSubtype,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: p.ink,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: p.stockBg,
                      border: Border.all(color: p.stock, width: 1.5),
                    ),
                    child: Text(
                      '仅记成本 + 备注',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: p.stock,
                      ),
                    ),
                  ),
                  if (stockSelected) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.check, size: 16, color: p.stock),
                  ],
                ],
              ),
            ),
          ),
        );
      }

      for (final st in matched) {
        if (st.toLowerCase() == qLower) exactExists = true;
        final selected = c.id == widget.currentCategoryId &&
            !widget.currentIsStockpile &&
            st == widget.currentSubtype;
        items.add(
          GestureDetector(
            onTap: () => Navigator.pop(
              context,
              ComboboxSelection(
                categoryId: c.id,
                subtype: st,
                isStockpile: false,
              ),
            ),
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: selected ? p.surfaceHover : p.surface,
                border: Border.all(
                  color: selected ? p.accent : p.border,
                  width: selected ? 2.5 : 1.5,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      st,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                  ),
                  if (selected) Icon(Icons.check, size: 16, color: p.accent),
                ],
              ),
            ),
          ),
        );
      }
    }

    final targetCat = widget.categories.firstWhere(
      (c) => c.id == _targetCatId,
      orElse: () => widget.categories.first,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.74,
        ),
        decoration: BoxDecoration(
          color: p.bg,
          border: Border(top: BorderSide(color: p.border, width: 3)),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          14,
          16,
          14 + MediaQuery.of(context).viewPadding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '选择子类别',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: p.ink,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Icon(Icons.close, size: 20, color: p.inkSecondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _searchCtrl,
              autofocus: false,
              onChanged: (_) => setState(() {}),
              style: TextStyle(fontSize: 13, color: p.ink, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: '搜索子类别，或直接输入新名称...',
                hintStyle: TextStyle(fontSize: 12.5, color: p.inkTertiary),
                prefixIcon: Icon(Icons.search, size: 18, color: p.inkSecondary),
                filled: true,
                fillColor: p.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: p.border, width: 2),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: p.accent, width: 2.5),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: items.isNotEmpty
                    ? items
                    : [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              '无匹配项，点击下方按钮立即新建',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.inkTertiary,
                              ),
                            ),
                          ),
                        ),
                      ],
              ),
            ),
            if (query.isNotEmpty && !exactExists) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => Navigator.pop(
                  context,
                  ComboboxSelection(
                    categoryId: targetCat.id,
                    subtype: query,
                    isStockpile: false,
                    createdSubtype: true,
                  ),
                ),
                child: PixelBox(
                  palette: p,
                  color: p.accent,
                  shadowOffset: 2,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add, size: 16, color: p.accentText),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '在「${targetCat.name}」下新增：$query',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: p.accentText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 3. New / Edit Category Sheet
Future<LedgerCategory?> showCategoryEditorSheet(
  BuildContext context, {
  required PixelPalette palette,
  LedgerCategory? initial,
  required int nextOrder,
}) {
  return showModalBottomSheet<LedgerCategory>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CategoryEditorBody(
      palette: palette,
      initial: initial,
      nextOrder: nextOrder,
    ),
  );
}

class _CategoryEditorBody extends StatefulWidget {
  const _CategoryEditorBody({
    required this.palette,
    this.initial,
    required this.nextOrder,
  });

  final PixelPalette palette;
  final LedgerCategory? initial;
  final int nextOrder;

  @override
  State<_CategoryEditorBody> createState() => _CategoryEditorBodyState();
}

class _CategoryEditorBodyState extends State<_CategoryEditorBody> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _subCtrl;
  late String _colorHex;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initial?.name ?? '');
    _subCtrl = TextEditingController(
      text: widget.initial?.subtypes.join(', ') ?? '',
    );
    _colorHex = widget.initial?.colorHex ?? kCategoryHexColors.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final subs = _subCtrl.text
        .split(RegExp(r'[,，\n]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && e != LedgerRecord.stockpileSubtype)
        .toSet()
        .toList();
    final cat = LedgerCategory(
      id: widget.initial?.id ??
          'cat_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      colorHex: _colorHex,
      subtypes: subs.isNotEmpty ? subs : ['$name 标准项', '$name 体验项'],
      sortOrder: widget.initial?.sortOrder ?? widget.nextOrder,
    );
    Navigator.pop(context, cat);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: p.bg,
          border: Border(top: BorderSide(color: p.border, width: 3)),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          14,
          16,
          16 + MediaQuery.of(context).viewPadding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.initial == null ? '新建记账大类' : '编辑大类',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 12),
            Text('大类名称', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.inkSecondary)),
            const SizedBox(height: 4),
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              style: TextStyle(fontSize: 13.5, color: p.ink, fontWeight: FontWeight.w700),
              decoration: _pixelInputDec(p, '例如：潮玩 / 数码 / 卡券 / 副业'),
            ),
            const SizedBox(height: 12),
            Text(
              '售卖子类别（用逗号分隔；每个大类会自动内置「囤货」选项）',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.inkSecondary),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _subCtrl,
              maxLines: 2,
              style: TextStyle(fontSize: 13, color: p.ink, fontWeight: FontWeight.w600),
              decoration: _pixelInputDec(p, '标准版, 体验版, 独享款'),
            ),
            const SizedBox(height: 12),
            Text('像素标识色', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.inkSecondary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: [
                for (final hex in kCategoryHexColors)
                  GestureDetector(
                    onTap: () => setState(() => _colorHex = hex),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: parseHexColor(hex),
                        border: Border.all(
                          color: _colorHex == hex ? p.ink : p.border,
                          width: _colorHex == hex ? 3 : 1.5,
                        ),
                        boxShadow: _colorHex == hex
                            ? [
                                BoxShadow(
                                  color: p.shadow,
                                  offset: const Offset(2, 2),
                                  blurRadius: 0,
                                ),
                              ]
                            : null,
                      ),
                      child: _colorHex == hex
                          ? const Icon(Icons.check, size: 16, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: PixelBox(
                    palette: p,
                    shadowOffset: 2,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Text('取消', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.ink)),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _save,
                  child: PixelBox(
                    palette: p,
                    color: p.accent,
                    shadowOffset: 2,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    child: Text('保存大类', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.accentText)),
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

/// 4. Record Add / Edit Sheet (Adapts cleanly for Sale vs Stockpile)
Future<LedgerRecord?> showRecordEditorSheet(
  BuildContext context, {
  required PixelPalette palette,
  required List<LedgerCategory> categories,
  required String defaultCategoryId,
  required Future<void> Function(String catId, String newSubtype) onAddSubtype,
  LedgerRecord? initial,
}) {
  return showModalBottomSheet<LedgerRecord>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _RecordEditorBody(
      palette: palette,
      categories: categories,
      defaultCategoryId: defaultCategoryId,
      onAddSubtype: onAddSubtype,
      initial: initial,
    ),
  );
}

class _RecordEditorBody extends StatefulWidget {
  const _RecordEditorBody({
    required this.palette,
    required this.categories,
    required this.defaultCategoryId,
    required this.onAddSubtype,
    this.initial,
  });

  final PixelPalette palette;
  final List<LedgerCategory> categories;
  final String defaultCategoryId;
  final Future<void> Function(String catId, String newSubtype) onAddSubtype;
  final LedgerRecord? initial;

  @override
  State<_RecordEditorBody> createState() => _RecordEditorBodyState();
}

class _RecordEditorBodyState extends State<_RecordEditorBody> {
  late String _categoryId;
  late String _subtype;
  late bool _isStockpile;
  late DateTime _occurredAt;
  late final TextEditingController _costCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    final defaultCat = widget.categories.firstWhere(
      (c) => c.id == (widget.initial?.categoryId ?? widget.defaultCategoryId),
      orElse: () => widget.categories.first,
    );
    _categoryId = defaultCat.id;
    _isStockpile = widget.initial?.isStockpile ?? false;
    _subtype = widget.initial?.subtype ??
        (defaultCat.subtypes.isNotEmpty
            ? defaultCat.subtypes.first
            : defaultCat.name);
    _occurredAt = widget.initial?.occurredAt ?? DateTime.now();
    _costCtrl = TextEditingController(
      text: widget.initial != null
          ? LedgerFormatters.compactMoney(widget.initial!.cost)
          : '',
    );
    _priceCtrl = TextEditingController(
      text: (widget.initial != null && !widget.initial!.isStockpile)
          ? LedgerFormatters.compactMoney(widget.initial!.price)
          : '',
    );
    _noteCtrl = TextEditingController(text: widget.initial?.note ?? '');
  }

  @override
  void dispose() {
    _costCtrl.dispose();
    _priceCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  double get _cost => double.tryParse(_costCtrl.text.trim()) ?? 0;
  double get _price => double.tryParse(_priceCtrl.text.trim()) ?? 0;
  double get _profit => _isStockpile ? 0 : (_price - _cost);
  double get _margin => (!_isStockpile && _price > 0) ? (_profit / _price) * 100 : 0;

  Future<void> _pickSubtype() async {
    final res = await showSubtypeComboboxSheet(
      context,
      palette: widget.palette,
      categories: widget.categories,
      currentCategoryId: _categoryId,
      currentSubtype: _subtype,
      currentIsStockpile: _isStockpile,
    );
    if (res == null) return;
    if (res.createdSubtype) {
      await widget.onAddSubtype(res.categoryId, res.subtype);
    }
    if (!mounted) return;
    setState(() {
      _categoryId = res.categoryId;
      _subtype = res.subtype;
      _isStockpile = res.isStockpile;
    });
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurredAt),
    );
    if (!mounted) return;
    setState(() {
      _occurredAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _occurredAt.hour,
        time?.minute ?? _occurredAt.minute,
      );
    });
  }

  void _submit() {
    final rec = LedgerRecord(
      id: widget.initial?.id ??
          'rec_${DateTime.now().millisecondsSinceEpoch}',
      categoryId: _categoryId,
      subtype: _isStockpile ? LedgerRecord.stockpileSubtype : _subtype,
      cost: _cost,
      price: _isStockpile ? 0.0 : _price,
      occurredAt: _occurredAt,
      note: _noteCtrl.text.trim(),
      isStockpile: _isStockpile,
    );
    Navigator.pop(context, rec);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final cat = widget.categories.firstWhere(
      (c) => c.id == _categoryId,
      orElse: () => widget.categories.first,
    );
    final isPos = _profit >= 0;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: p.bg,
          border: Border(top: BorderSide(color: p.border, width: 3)),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          14,
          16,
          16 + MediaQuery.of(context).viewPadding.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    widget.initial == null
                        ? (_isStockpile ? '记一笔囤货' : '记一笔新账目')
                        : (_isStockpile ? '编辑囤货记录' : '编辑账目'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: p.ink,
                    ),
                  ),
                  const Spacer(),
                  if (_isStockpile)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.stockBg,
                        border: Border.all(color: p.stock, width: 2),
                      ),
                      child: Text(
                        '囤货成本 -¥${LedgerFormatters.compactMoney(_cost)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: p.stock,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isPos ? p.profitBg : p.lossBg,
                        border: Border.all(color: isPos ? p.profit : p.loss, width: 2),
                      ),
                      child: Text(
                        '净收益 ${LedgerFormatters.signedCompact(_profit)} (${_margin.toStringAsFixed(0)}%)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isPos ? p.profit : p.loss,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text('类别（点击展开列表，可选「囤货」）', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.inkSecondary)),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: _pickSubtype,
                child: PixelBox(
                  palette: p,
                  shadowOffset: 2,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: parseHexColor(cat.colorHex),
                          border: Border.all(color: p.border, width: 1.5),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${cat.name} · ',
                        style: TextStyle(fontSize: 12.5, color: p.inkSecondary, fontWeight: FontWeight.w700),
                      ),
                      Expanded(
                        child: Text(
                          _subtype,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: _isStockpile ? p.stock : p.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Icon(Icons.arrow_drop_down, color: p.ink),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_isStockpile) ...[
                Text('囤货成本 (¥)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.inkSecondary)),
                const SizedBox(height: 4),
                TextField(
                  controller: _costCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.stock),
                  decoration: _pixelInputDec(p, '输入本次进货/备货总成本'),
                ),
                const SizedBox(height: 12),
                Text('备货备注', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.inkSecondary)),
                const SizedBox(height: 4),
                TextField(
                  controller: _noteCtrl,
                  style: TextStyle(fontSize: 13.5, color: p.ink, fontWeight: FontWeight.w600),
                  decoration: _pixelInputDec(p, '例如：进货 10 张月卡备货 / 渠道拿货'),
                ),
                const SizedBox(height: 12),
                Text('日期时间', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.inkSecondary)),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: _pickDateTime,
                  child: PixelBox(
                    palette: p,
                    shadowOffset: 2,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    child: Row(
                      children: [
                        Icon(Icons.schedule, size: 15, color: p.inkSecondary),
                        const SizedBox(width: 6),
                        Text(
                          LedgerFormatters.dateTime(_occurredAt),
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('成本价 (¥)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.inkSecondary)),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _costCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.ink),
                            decoration: _pixelInputDec(p, '0'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('售价 (¥)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.inkSecondary)),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _priceCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.ink),
                            decoration: _pixelInputDec(p, '0'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('日期时间', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.inkSecondary)),
                          const SizedBox(height: 4),
                          GestureDetector(
                            onTap: _pickDateTime,
                            child: PixelBox(
                              palette: p,
                              shadowOffset: 2,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              child: Row(
                                children: [
                                  Icon(Icons.schedule, size: 15, color: p.inkSecondary),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      LedgerFormatters.dateTime(_occurredAt),
                                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('备注（可选）', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.inkSecondary)),
                          const SizedBox(height: 4),
                          TextField(
                            controller: _noteCtrl,
                            style: TextStyle(fontSize: 13, color: p.ink, fontWeight: FontWeight.w600),
                            decoration: _pixelInputDec(p, '渠道 / 简注'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: PixelBox(
                      palette: p,
                      shadowOffset: 2,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      child: Text('取消', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.ink)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _submit,
                    child: PixelBox(
                      palette: p,
                      color: p.accent,
                      shadowOffset: 2,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                      child: Text('保存记录', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.accentText)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 5. Settings & Tools Sheet
Future<void> showSettingsSheet(
  BuildContext context, {
  required PixelPalette palette,
  required VoidCallback onOpenThemePicker,
  required VoidCallback onManageCategories,
  required Future<void> Function() onExportCsv,
  required Future<void> Function() onExportJson,
  required Future<void> Function() onImportJson,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return Container(
        decoration: BoxDecoration(
          color: palette.bg,
          border: Border(top: BorderSide(color: palette.border, width: 3)),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          14,
          16,
          16 + MediaQuery.of(ctx).viewPadding.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '设置与数据工具',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: palette.ink,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Icon(Icons.close, size: 20, color: palette.inkSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _SettingsTile(
                palette: palette,
                icon: Icons.palette_outlined,
                title: '切换像素主题',
                subtitle: '当前：${palette.name}（共 ${PixelPalette.all.length} 套皮肤）',
                onTap: () {
                  Navigator.pop(ctx);
                  onOpenThemePicker();
                },
              ),
              const SizedBox(height: 8),
              _SettingsTile(
                palette: palette,
                icon: Icons.category_outlined,
                title: '管理大类与子类别',
                subtitle: '新增、编辑或删除自定义分类',
                onTap: () {
                  Navigator.pop(ctx);
                  onManageCategories();
                },
              ),
              const SizedBox(height: 8),
              _SettingsTile(
                palette: palette,
                icon: Icons.table_view_outlined,
                title: '导出 Excel 表格 (CSV)',
                subtitle: '带 UTF-8 BOM，含售卖与囤货分类',
                onTap: () async {
                  Navigator.pop(ctx);
                  await onExportCsv();
                },
              ),
              const SizedBox(height: 8),
              _SettingsTile(
                palette: palette,
                icon: Icons.backup_outlined,
                title: '导出 JSON 完整备份',
                subtitle: '包含全部大类、子类别与历史账目',
                onTap: () async {
                  Navigator.pop(ctx);
                  await onExportJson();
                },
              ),
              const SizedBox(height: 8),
              _SettingsTile(
                palette: palette,
                icon: Icons.restore_outlined,
                title: '从 JSON 备份恢复',
                subtitle: '选择备份文件导入还原',
                onTap: () async {
                  Navigator.pop(ctx);
                  await onImportJson();
                },
              ),
              const SizedBox(height: 8),
              UpdateTile(palette: palette),
            ],
          ),
        ),
      );
    },
  );
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.palette,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final PixelPalette palette;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: PixelBox(
        palette: palette,
        color: palette.surface,
        shadowOffset: 2,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 18, color: palette.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: palette.ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11.5, color: palette.inkSecondary),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: palette.inkTertiary),
          ],
        ),
      ),
    );
  }
}

InputDecoration _pixelInputDec(PixelPalette p, String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(fontSize: 12.5, color: p.inkTertiary),
    filled: true,
    fillColor: p.surface,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: p.border, width: 2),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: p.accent, width: 2.5),
    ),
  );
}
