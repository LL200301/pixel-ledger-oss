// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

import 'package:flutter/material.dart';

enum PixelThemeId {
  cream,
  midnight,
  matcha,
  sakura,
  sunset,
  ocean,
}

class PixelPalette {
  const PixelPalette({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.brightness,
    required this.bg,
    required this.dotColor,
    required this.surface,
    required this.surfaceAlt,
    required this.surfaceHover,
    required this.barBg,
    required this.border,
    required this.divider,
    required this.ink,
    required this.inkSecondary,
    required this.inkTertiary,
    required this.accent,
    required this.accentHighlight,
    required this.accentShadow,
    required this.accentText,
    required this.activeTabBg,
    required this.activeTabText,
    required this.activeTabShadow,
    required this.profit,
    required this.profitBg,
    required this.loss,
    required this.lossBg,
    required this.stock,
    required this.stockBg,
    required this.coinBg,
    required this.coinHighlight,
    required this.coinShadow,
    required this.coinInk,
    required this.shadow,
  });

  final PixelThemeId id;
  final String name;
  final String subtitle;
  final Brightness brightness;
  final Color bg;
  final Color dotColor;
  final Color surface;
  final Color surfaceAlt;
  final Color surfaceHover;
  final Color barBg;
  final Color border;
  final Color divider;
  final Color ink;
  final Color inkSecondary;
  final Color inkTertiary;
  final Color accent;
  final Color accentHighlight;
  final Color accentShadow;
  final Color accentText;
  final Color activeTabBg;
  final Color activeTabText;
  final Color activeTabShadow;
  final Color profit;
  final Color profitBg;
  final Color loss;
  final Color lossBg;
  final Color stock;
  final Color stockBg;
  final Color coinBg;
  final Color coinHighlight;
  final Color coinShadow;
  final Color coinInk;
  final Color shadow;

  static const cream = PixelPalette(
    id: PixelThemeId.cream,
    name: '奶油掌机',
    subtitle: '复古米白纸格 · 街机蓝金',
    brightness: Brightness.light,
    bg: Color(0xFFF3EEDB),
    dotColor: Color(0x262A2433),
    surface: Color(0xFFFFFDF6),
    surfaceAlt: Color(0xFFEAE2CC),
    surfaceHover: Color(0xFFFFF4D6),
    barBg: Color(0xFFEFE7CE),
    border: Color(0xFF2A2433),
    divider: Color(0xFFD6CCB2),
    ink: Color(0xFF231D2B),
    inkSecondary: Color(0xFF5B5268),
    inkTertiary: Color(0xFF7E738E),
    accent: Color(0xFF3B6EF6),
    accentHighlight: Color(0xFF7AA4FF),
    accentShadow: Color(0xFF2349B8),
    accentText: Color(0xFFFFFFFF),
    activeTabBg: Color(0xFF2A2433),
    activeTabText: Color(0xFFFFD65A),
    activeTabShadow: Color(0xFFFFB82E),
    profit: Color(0xFF148A4B),
    profitBg: Color(0xFFD5F6E1),
    loss: Color(0xFFD92B48),
    lossBg: Color(0xFFFFE0E6),
    stock: Color(0xFFC26A00),
    stockBg: Color(0xFFFFF0D1),
    coinBg: Color(0xFFFFB82E),
    coinHighlight: Color(0xFFFFE394),
    coinShadow: Color(0xFFD98A00),
    coinInk: Color(0xFF231D2B),
    shadow: Color(0xFF2A2433),
  );

  static const midnight = PixelPalette(
    id: PixelThemeId.midnight,
    name: '暗夜像素',
    subtitle: '深靛夜光屏 · 薄荷霓虹',
    brightness: Brightness.dark,
    bg: Color(0xFF141320),
    dotColor: Color(0x289B92D4),
    surface: Color(0xFF1E1C30),
    surfaceAlt: Color(0xFF282540),
    surfaceHover: Color(0xFF312D4F),
    barBg: Color(0xFF191728),
    border: Color(0xFF8F86C2),
    divider: Color(0xFF383457),
    ink: Color(0xFFF3F1FF),
    inkSecondary: Color(0xFFB5AED9),
    inkTertiary: Color(0xFF7F78A6),
    accent: Color(0xFF4D8BFF),
    accentHighlight: Color(0xFF89B4FF),
    accentShadow: Color(0xFF2352B8),
    accentText: Color(0xFFFFFFFF),
    activeTabBg: Color(0xFFFFD166),
    activeTabText: Color(0xFF141320),
    activeTabShadow: Color(0xFF52488C),
    profit: Color(0xFF34E89E),
    profitBg: Color(0xFF143B2E),
    loss: Color(0xFFFF6B8B),
    lossBg: Color(0xFF401B29),
    stock: Color(0xFFFFBE55),
    stockBg: Color(0xFF3B2B14),
    coinBg: Color(0xFFFFD166),
    coinHighlight: Color(0xFFFFE9A8),
    coinShadow: Color(0xFFC9941A),
    coinInk: Color(0xFF141320),
    shadow: Color(0xFF07060D),
  );

  static const matcha = PixelPalette(
    id: PixelThemeId.matcha,
    name: '经典抹茶',
    subtitle: '致敬 Game Boy · 森系绿野',
    brightness: Brightness.light,
    bg: Color(0xFFD9E6C5),
    dotColor: Color(0x281D3822),
    surface: Color(0xFFF0F6E4),
    surfaceAlt: Color(0xFFC9DBB0),
    surfaceHover: Color(0xFFE4F0CE),
    barBg: Color(0xFFCEDEB6),
    border: Color(0xFF1C3522),
    divider: Color(0xFFAEC493),
    ink: Color(0xFF15291A),
    inkSecondary: Color(0xFF3B5C41),
    inkTertiary: Color(0xFF5F8064),
    accent: Color(0xFF277B4A),
    accentHighlight: Color(0xFF5CB87F),
    accentShadow: Color(0xFF16522F),
    accentText: Color(0xFFF6FCEB),
    activeTabBg: Color(0xFF1C3522),
    activeTabText: Color(0xFFDDF5A6),
    activeTabShadow: Color(0xFF5C9448),
    profit: Color(0xFF13753F),
    profitBg: Color(0xFFC8F0D0),
    loss: Color(0xFFC7333D),
    lossBg: Color(0xFFFAD8D8),
    stock: Color(0xFFB36B00),
    stockBg: Color(0xFFF8E8C1),
    coinBg: Color(0xFFEAB338),
    coinHighlight: Color(0xFFFFDC82),
    coinShadow: Color(0xFFB58012),
    coinInk: Color(0xFF15291A),
    shadow: Color(0xFF1C3522),
  );

  static const sakura = PixelPalette(
    id: PixelThemeId.sakura,
    name: '樱花甜筒',
    subtitle: '草莓奶油粉 · 莓果薄荷',
    brightness: Brightness.light,
    bg: Color(0xFFFCECF2),
    dotColor: Color(0x243D1F2E),
    surface: Color(0xFFFFF9FB),
    surfaceAlt: Color(0xFFF6D8E4),
    surfaceHover: Color(0xFFFDE3ED),
    barBg: Color(0xFFF9E0EA),
    border: Color(0xFF3D1F2E),
    divider: Color(0xFFE9C1D2),
    ink: Color(0xFF2E1522),
    inkSecondary: Color(0xFF75465D),
    inkTertiary: Color(0xFF9C6E84),
    accent: Color(0xFFE24B85),
    accentHighlight: Color(0xFFF68BB4),
    accentShadow: Color(0xFFAD285C),
    accentText: Color(0xFFFFFFFF),
    activeTabBg: Color(0xFF3D1F2E),
    activeTabText: Color(0xFFFFD6E8),
    activeTabShadow: Color(0xFFE24B85),
    profit: Color(0xFF168A5B),
    profitBg: Color(0xFFD5F5E7),
    loss: Color(0xFFD92B4B),
    lossBg: Color(0xFFFFDCE5),
    stock: Color(0xFFB85A14),
    stockBg: Color(0xFFFFEFE0),
    coinBg: Color(0xFFFFB86C),
    coinHighlight: Color(0xFFFFD8AB),
    coinShadow: Color(0xFFD4832E),
    coinInk: Color(0xFF3D1F2E),
    shadow: Color(0xFF3D1F2E),
  );

  static const sunset = PixelPalette(
    id: PixelThemeId.sunset,
    name: '落日街机',
    subtitle: '焦糖暖杏底 · 复古橘红',
    brightness: Brightness.light,
    bg: Color(0xFFF9E8D2),
    dotColor: Color(0x24381F15),
    surface: Color(0xFFFFF9F0),
    surfaceAlt: Color(0xFFEED4B4),
    surfaceHover: Color(0xFFFCE9CF),
    barBg: Color(0xFFF4DEC0),
    border: Color(0xFF381F15),
    divider: Color(0xFFDEC19E),
    ink: Color(0xFF2D170E),
    inkSecondary: Color(0xFF734836),
    inkTertiary: Color(0xFF996E5B),
    accent: Color(0xFFE55928),
    accentHighlight: Color(0xFFF7916C),
    accentShadow: Color(0xFFAD360D),
    accentText: Color(0xFFFFFFFF),
    activeTabBg: Color(0xFF381F15),
    activeTabText: Color(0xFFFFD275),
    activeTabShadow: Color(0xFFE55928),
    profit: Color(0xFF17824B),
    profitBg: Color(0xFFD4F3DF),
    loss: Color(0xFFC92A3E),
    lossBg: Color(0xFFFCDCE0),
    stock: Color(0xFF8C3B9E),
    stockBg: Color(0xFFF4E6FA),
    coinBg: Color(0xFFFFC145),
    coinHighlight: Color(0xFFFFE199),
    coinShadow: Color(0xFFCC8A14),
    coinInk: Color(0xFF381F15),
    shadow: Color(0xFF381F15),
  );

  static const ocean = PixelPalette(
    id: PixelThemeId.ocean,
    name: '深海冰蓝',
    subtitle: '极地冰雾蓝 · 藏青钴蓝',
    brightness: Brightness.light,
    bg: Color(0xFFDFEEF9),
    dotColor: Color(0x26162E4D),
    surface: Color(0xFFF7FCFF),
    surfaceAlt: Color(0xFFC7E0F4),
    surfaceHover: Color(0xFFE4F2FC),
    barBg: Color(0xFFD2E7F7),
    border: Color(0xFF162E4D),
    divider: Color(0xFFAFCBE2),
    ink: Color(0xFF10243E),
    inkSecondary: Color(0xFF416287),
    inkTertiary: Color(0xFF6B89AB),
    accent: Color(0xFF0F76D6),
    accentHighlight: Color(0xFF5CA8F5),
    accentShadow: Color(0xFF0A4F94),
    accentText: Color(0xFFFFFFFF),
    activeTabBg: Color(0xFF162E4D),
    activeTabText: Color(0xFF7EE8FA),
    activeTabShadow: Color(0xFF0F76D6),
    profit: Color(0xFF0E8A63),
    profitBg: Color(0xFFCFF6E8),
    loss: Color(0xFFD92B48),
    lossBg: Color(0xFFFFDFE5),
    stock: Color(0xFFC46800),
    stockBg: Color(0xFFFFF1D6),
    coinBg: Color(0xFFFFD447),
    coinHighlight: Color(0xFFFFE99C),
    coinShadow: Color(0xFFCFA015),
    coinInk: Color(0xFF162E4D),
    shadow: Color(0xFF162E4D),
  );

  static const List<PixelPalette> all = [
    cream,
    midnight,
    matcha,
    sakura,
    sunset,
    ocean,
  ];

  static PixelPalette fromId(PixelThemeId id) {
    switch (id) {
      case PixelThemeId.cream:
        return cream;
      case PixelThemeId.midnight:
        return midnight;
      case PixelThemeId.matcha:
        return matcha;
      case PixelThemeId.sakura:
        return sakura;
      case PixelThemeId.sunset:
        return sunset;
      case PixelThemeId.ocean:
        return ocean;
    }
  }

  static PixelThemeId parseId(String? raw) {
    switch (raw) {
      case 'midnight':
        return PixelThemeId.midnight;
      case 'matcha':
        return PixelThemeId.matcha;
      case 'sakura':
        return PixelThemeId.sakura;
      case 'sunset':
        return PixelThemeId.sunset;
      case 'ocean':
        return PixelThemeId.ocean;
      case 'cream':
      default:
        return PixelThemeId.cream;
    }
  }

  ThemeData toThemeData() {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: accentText,
      secondary: profit,
      onSecondary: Colors.white,
      error: loss,
      onError: Colors.white,
      surface: surface,
      onSurface: ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      fontFamilyFallback: const ['monospace'],
      textTheme: TextTheme(
        bodyMedium: TextStyle(color: ink, fontSize: 13),
        bodySmall: TextStyle(color: inkSecondary, fontSize: 12),
        titleMedium: TextStyle(
          color: ink,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
      dividerColor: divider,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: activeTabBg,
        contentTextStyle: TextStyle(
          color: activeTabText,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: border, width: 2),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class PixelDotBackground extends StatelessWidget {
  const PixelDotBackground({
    super.key,
    required this.palette,
    required this.child,
  });

  final PixelPalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PixelDotPainter(bg: palette.bg, dot: palette.dotColor),
      child: child,
    );
  }
}

class _PixelDotPainter extends CustomPainter {
  const _PixelDotPainter({required this.bg, required this.dot});

  final Color bg;
  final Color dot;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    final paint = Paint()..color = dot;
    const step = 12.0;
    for (double y = 4; y < size.height; y += step) {
      for (double x = 4; x < size.width; x += step) {
        canvas.drawRect(Rect.fromLTWH(x, y, 2, 2), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelDotPainter oldDelegate) =>
      oldDelegate.bg != bg || oldDelegate.dot != dot;
}

class PixelBox extends StatelessWidget {
  const PixelBox({
    super.key,
    required this.palette,
    required this.child,
    this.color,
    this.borderColor,
    this.shadowColor,
    this.borderWidth = 2,
    this.shadowOffset = 3,
    this.padding,
  });

  final PixelPalette palette;
  final Widget child;
  final Color? color;
  final Color? borderColor;
  final Color? shadowColor;
  final double borderWidth;
  final double shadowOffset;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? palette.surface,
        border: Border.all(
          color: borderColor ?? palette.border,
          width: borderWidth,
        ),
        boxShadow: shadowOffset > 0
            ? [
                BoxShadow(
                  color: shadowColor ?? palette.shadow,
                  offset: Offset(shadowOffset, shadowOffset),
                  blurRadius: 0,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

class PixelCoinIcon extends StatelessWidget {
  const PixelCoinIcon({super.key, required this.palette, this.size = 30});

  final PixelPalette palette;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.coinBg,
        border: Border.all(color: palette.border, width: 2),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            offset: const Offset(2, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: CustomPaint(
        painter: _CoinGlyphPainter(
          ink: palette.coinInk,
          highlight: palette.coinHighlight,
          shade: palette.coinShadow,
        ),
      ),
    );
  }
}

class _CoinGlyphPainter extends CustomPainter {
  const _CoinGlyphPainter({
    required this.ink,
    required this.highlight,
    required this.shade,
  });

  final Color ink;
  final Color highlight;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 10;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, u), Paint()..color = highlight);
    canvas.drawRect(Rect.fromLTWH(0, 0, u, size.height), Paint()..color = highlight);
    canvas.drawRect(Rect.fromLTWH(0, size.height - u, size.width, u), Paint()..color = shade);
    canvas.drawRect(Rect.fromLTWH(size.width - u, 0, u, size.height), Paint()..color = shade);
    final p = Paint()..color = ink;
    canvas.drawRect(Rect.fromLTWH(u * 4.2, u * 2.2, u * 1.6, u * 5.6), p);
    canvas.drawRect(Rect.fromLTWH(u * 2.6, u * 3.2, u * 1.6, u * 1.2), p);
    canvas.drawRect(Rect.fromLTWH(u * 5.8, u * 3.2, u * 1.6, u * 1.2), p);
  }

  @override
  bool shouldRepaint(covariant _CoinGlyphPainter oldDelegate) =>
      oldDelegate.ink != ink ||
      oldDelegate.highlight != highlight ||
      oldDelegate.shade != shade;
}
