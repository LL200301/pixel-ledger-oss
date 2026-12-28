// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_ledger/services/app_update.dart';

void main() {
  final validHash = List.filled(64, 'a').join();

  test('parses valid update.json manifest', () {
    final raw = jsonEncode({
      'package': 'com.pixelledger.pixel_ledger',
      'version': '1.0.1',
      'build': 2,
      'size': 22450176,
      'sha256': validHash,
      'notes': ['新增导出筛选', '修复暗夜像素主题细节'],
    });

    final release = UpdateRelease.parse(raw);
    expect(release.version, '1.0.1');
    expect(release.build, 2);
    expect(release.notes.length, 2);
    expect(
      release.apkUri.toString(),
      'https://github.com/LL200301/pixel-ledger-updates/releases/download/v1.0.1/pixel-ledger.apk',
    );
  });

  test('rejects mismatched package or invalid sha256', () {
    final badPkg = jsonEncode({
      'package': 'com.other.app',
      'version': '1.0.1',
      'build': 2,
      'size': 1024,
      'sha256': validHash,
      'notes': ['note'],
    });
    expect(() => UpdateRelease.parse(badPkg), throwsFormatException);

    final badHash = jsonEncode({
      'package': 'com.pixelledger.pixel_ledger',
      'version': '1.0.1',
      'build': 2,
      'size': 1024,
      'sha256': '1234',
      'notes': ['note'],
    });
    expect(() => UpdateRelease.parse(badHash), throwsFormatException);
  });

  test('allowlists only trusted GitHub HTTPS hosts', () {
    expect(
      AppUpdateService.isAllowedUri(
        Uri.parse('https://github.com/LL200301/pixel-ledger-updates/releases/latest/download/update.json'),
      ),
      isTrue,
    );
    expect(
      AppUpdateService.isAllowedUri(
        Uri.parse('http://github.com/LL200301/pixel-ledger-updates'),
      ),
      isFalse,
    );
    expect(
      AppUpdateService.isAllowedUri(
        Uri.parse('https://evil.example.com/pixel-ledger.apk'),
      ),
      isFalse,
    );
  });
}
