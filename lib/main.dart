// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_screen.dart';
import 'theme/pixel_theme.dart';
import 'widgets/app_update.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PixelLedgerApp());
}

class PixelLedgerApp extends StatefulWidget {
  const PixelLedgerApp({super.key});

  @override
  State<PixelLedgerApp> createState() => _PixelLedgerAppState();
}

class _PixelLedgerAppState extends State<PixelLedgerApp> {
  static const String _prefThemeKey = 'pixel_ledger_theme_id';

  PixelThemeId _themeId = PixelThemeId.cream;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefThemeKey);
    if (!mounted) return;
    setState(() => _themeId = PixelPalette.parseId(saved));
  }

  Future<void> _selectTheme(PixelThemeId id) async {
    setState(() => _themeId = id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefThemeKey, id.name);
  }

  @override
  Widget build(BuildContext context) {
    final palette = PixelPalette.fromId(_themeId);
    return MaterialApp(
      title: '像素账本',
      debugShowCheckedModeBanner: false,
      theme: palette.toThemeData(),
      home: UpdateHost(
        palette: palette,
        child: HomeScreen(
          palette: palette,
          onSelectTheme: _selectTheme,
        ),
      ),
    );
  }
}
