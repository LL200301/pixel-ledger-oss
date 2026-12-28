// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/app_update.dart';
import '../theme/pixel_theme.dart';

class UpdateHost extends StatefulWidget {
  const UpdateHost({
    super.key,
    required this.palette,
    required this.child,
  });

  final PixelPalette palette;
  final Widget child;

  @override
  State<UpdateHost> createState() => _UpdateHostState();
}

class _UpdateHostState extends State<UpdateHost> with WidgetsBindingObserver {
  static const String _prefLaterBuild = 'update_later_build';
  static const String _prefLaterUntil = 'update_later_until_ms';

  DateTime? _lastAutoCheck;
  bool _checking = false;
  Timer? _startupTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startupTimer = Timer(const Duration(seconds: 3), _maybeAutoCheck);
  }

  @override
  void dispose() {
    _startupTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _maybeAutoCheck();
    }
  }

  Future<void> _maybeAutoCheck() async {
    if (_checking || !mounted) return;
    final now = DateTime.now();
    if (_lastAutoCheck != null &&
        now.difference(_lastAutoCheck!) < const Duration(hours: 6)) {
      return;
    }
    _checking = true;
    _lastAutoCheck = now;
    try {
      final release = await AppUpdateService.instance.checkForUpdate();
      if (release == null || !mounted) return;

      final prefs = await SharedPreferences.getInstance();
      final laterBuild = prefs.getInt(_prefLaterBuild) ?? 0;
      final laterUntil = prefs.getInt(_prefLaterUntil) ?? 0;
      if (laterBuild == release.build &&
          now.millisecondsSinceEpoch < laterUntil) {
        return;
      }

      if (!mounted) return;
      final deferred = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => UpdateDialog(
          palette: widget.palette,
          release: release,
        ),
      );
      if (deferred == true) {
        await prefs.setInt(_prefLaterBuild, release.build);
        await prefs.setInt(
          _prefLaterUntil,
          DateTime.now()
              .add(const Duration(hours: 12))
              .millisecondsSinceEpoch,
        );
      }
    } catch (_) {
      // Silent failure on automatic background checks
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    required this.palette,
    required this.release,
  });

  final PixelPalette palette;
  final UpdateRelease release;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _downloading = false;
  bool _cancelled = false;
  double _progress = 0;
  String? _statusText;
  String? _error;

  Future<void> _startUpdate() async {
    setState(() {
      _downloading = true;
      _cancelled = false;
      _progress = 0;
      _error = null;
      _statusText = '正在检查安装权限...';
    });

    try {
      final allowed =
          await AppUpdateService.instance.hasInstallPermission(openSettings: false);
      if (!allowed) {
        await AppUpdateService.instance.hasInstallPermission(openSettings: true);
        if (!mounted) return;
        setState(() {
          _downloading = false;
          _error = '请先在系统设置中允许「像素账本」安装未知应用，返回后再点击升级。';
        });
        return;
      }

      if (!mounted) return;
      setState(() => _statusText = '正在下载安装包并校验 SHA-256...');

      await AppUpdateService.instance.downloadApk(
        widget.release,
        isCancelled: () => _cancelled,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _progress = total > 0 ? (received / total).clamp(0.0, 1.0) : 0;
            _statusText =
                '下载中 ${(received / (1024 * 1024)).toStringAsFixed(1)} / ${(total / (1024 * 1024)).toStringAsFixed(1)} MB';
          });
        },
      );

      if (!mounted || _cancelled) return;
      setState(() => _statusText = '校验通过，正在调起系统安装...');
      await AppUpdateService.instance.triggerInstall(widget.release);
      if (mounted) Navigator.of(context).pop(false);
    } on UpdateCancelledException {
      if (mounted) {
        setState(() {
          _downloading = false;
          _statusText = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _downloading = false;
          _error = e.toString().replaceFirst('Exception: ', '');
          _statusText = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final mb = (widget.release.size / (1024 * 1024)).toStringAsFixed(1);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22),
      child: PixelBox(
        palette: p,
        borderWidth: 3,
        shadowOffset: 5,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PixelCoinIcon(palette: p, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '发现新版本 v${widget.release.version}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: p.ink,
                        ),
                      ),
                      Text(
                        'Build ${widget.release.build} · $mb MB',
                        style: TextStyle(fontSize: 11.5, color: p.inkSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.surfaceAlt,
                border: Border.all(color: p.border, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in widget.release.notes)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        '▪ $line',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: p.ink,
                          height: 1.35,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_downloading) ...[
              const SizedBox(height: 12),
              Container(
                height: 14,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: p.surfaceAlt,
                  border: Border.all(color: p.border, width: 2),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: _progress,
                  child: Container(color: p.profit),
                ),
              ),
              if (_statusText != null) ...[
                const SizedBox(height: 6),
                Text(
                  _statusText!,
                  style: TextStyle(fontSize: 11.5, color: p.inkSecondary),
                ),
              ],
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: p.lossBg,
                  border: Border.all(color: p.loss, width: 2),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 12,
                    color: p.loss,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: () {
                    if (_downloading) {
                      _cancelled = true;
                    } else {
                      Navigator.of(context).pop(true);
                    }
                  },
                  child: PixelBox(
                    palette: p,
                    color: p.surface,
                    shadowOffset: 2,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Text(
                      _downloading ? '取消下载' : '稍后再说',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ),
                ),
                if (!_downloading) ...[
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _startUpdate,
                    child: PixelBox(
                      palette: p,
                      color: p.accent,
                      shadowOffset: 2,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Text(
                        _error != null ? '重试更新' : '立即更新',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: p.accentText,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class UpdateTile extends StatefulWidget {
  const UpdateTile({super.key, required this.palette});

  final PixelPalette palette;

  @override
  State<UpdateTile> createState() => _UpdateTileState();
}

class _UpdateTileState extends State<UpdateTile> {
  InstalledAppInfo? _installed;
  bool _checking = false;
  String? _hint;

  @override
  void initState() {
    super.initState();
    AppUpdateService.instance.getInstalledInfo().then((info) {
      if (mounted) setState(() => _installed = info);
    });
  }

  Future<void> _checkNow() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _hint = '正在检查最新版本...';
    });
    try {
      final release = await AppUpdateService.instance.checkForUpdate();
      if (!mounted) return;
      if (release == null) {
        setState(() => _hint = '当前已是最新版本');
      } else {
        setState(() => _hint = '发现 v${release.version}');
        await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => UpdateDialog(
            palette: widget.palette,
            release: release,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _hint = e.toString().replaceFirst('HttpException: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final ver = _installed == null
        ? 'v1.0.0'
        : 'v${_installed!.version} (Build ${_installed!.build})';
    return GestureDetector(
      onTap: _checkNow,
      child: PixelBox(
        palette: p,
        color: p.surface,
        shadowOffset: 2,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.system_update_alt, size: 18, color: p.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '检查应用更新',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    _hint ?? '当前版本 $ver · 对接公开版本库',
                    style: TextStyle(fontSize: 11.5, color: p.inkSecondary),
                  ),
                ],
              ),
            ),
            Text(
              _checking ? '...' : '检查',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: p.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
