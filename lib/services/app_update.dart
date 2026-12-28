// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class InstalledAppInfo {
  const InstalledAppInfo({required this.version, required this.build});

  final String version;
  final int build;
}

class UpdateRelease {
  const UpdateRelease({
    required this.packageName,
    required this.version,
    required this.build,
    required this.size,
    required this.sha256,
    required this.notes,
  });

  static const String expectedPackage = 'com.pixelledger.pixel_ledger';
  static const int maxManifestBytes = 16 * 1024;
  static const int maxApkBytes = 150 * 1024 * 1024;

  final String packageName;
  final String version;
  final int build;
  final int size;
  final String sha256;
  final List<String> notes;

  Uri get apkUri => Uri.parse(
        'https://github.com/LL200301/pixel-ledger-updates/releases/download/v$version/pixel-ledger.apk',
      );

  static UpdateRelease parse(String rawJson) {
    if (utf8.encode(rawJson).length > maxManifestBytes) {
      throw const FormatException('更新清单体积超出限制');
    }
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('更新清单格式无效');
    }
    final pkg = (decoded['package'] ?? '').toString().trim();
    if (pkg != expectedPackage) {
      throw const FormatException('更新包应用标识不匹配');
    }
    final version = (decoded['version'] ?? '').toString().trim();
    if (!RegExp(r'^[0-9]+\.[0-9]+\.[0-9]+$').hasMatch(version)) {
      throw const FormatException('版本号格式无效');
    }
    final build = (decoded['build'] as num?)?.toInt() ?? 0;
    if (build <= 0) {
      throw const FormatException('构建号无效');
    }
    final size = (decoded['size'] as num?)?.toInt() ?? 0;
    if (size <= 0 || size > maxApkBytes) {
      throw const FormatException('安装包大小超出安全范围');
    }
    final hash = (decoded['sha256'] ?? '').toString().trim().toLowerCase();
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(hash)) {
      throw const FormatException('SHA-256 校验值格式无效');
    }
    final rawNotes = decoded['notes'];
    if (rawNotes is! List || rawNotes.isEmpty || rawNotes.length > 8) {
      throw const FormatException('更新日志条数无效');
    }
    final notes = rawNotes
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty && e.length <= 160)
        .toList();
    if (notes.length != rawNotes.length) {
      throw const FormatException('更新日志内容格式无效');
    }
    return UpdateRelease(
      packageName: pkg,
      version: version,
      build: build,
      size: size,
      sha256: hash,
      notes: notes,
    );
  }
}

class AppUpdateService {
  AppUpdateService._();

  static final AppUpdateService instance = AppUpdateService._();

  static const MethodChannel _channel = MethodChannel('com.pixelledger/update');

  static final Uri manifestUri = Uri.parse(
    'https://github.com/LL200301/pixel-ledger-updates/releases/latest/download/update.json',
  );

  static const Set<String> allowedHosts = {
    'github.com',
    'release-assets.githubusercontent.com',
    'objects.githubusercontent.com',
    'github-releases.githubusercontent.com',
  };

  Future<InstalledAppInfo> getInstalledInfo() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('installed');
      if (res != null) {
        return InstalledAppInfo(
          version: (res['version'] ?? '1.0.0').toString(),
          build: (res['build'] as num?)?.toInt() ?? 1,
        );
      }
    } catch (_) {}
    return const InstalledAppInfo(version: '1.0.0', build: 1);
  }

  Future<bool> hasInstallPermission({bool openSettings = false}) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'permission',
        {'openSettings': openSettings},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<UpdateRelease?> checkForUpdate() async {
    final installed = await getInstalledInfo();
    final raw = await _fetchManifestText(manifestUri);
    final release = UpdateRelease.parse(raw);
    if (release.build > installed.build) {
      return release;
    }
    return null;
  }

  Future<File> downloadApk(
    UpdateRelease release, {
    void Function(int received, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final tmp = await getTemporaryDirectory();
    final dir = Directory(p.join(tmp.path, 'pixel-ledger-update'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final partFile = File(p.join(dir.path, 'update.apk.part'));
    final finalFile = File(p.join(dir.path, 'update.apk'));
    if (await partFile.exists()) await partFile.delete();

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final response = await _getWithAllowlistedRedirects(client, release.apkUri);
      if (response.statusCode != 200) {
        throw HttpException('下载失败 (HTTP ${response.statusCode})');
      }

      final sink = partFile.openWrite();
      final hashOutput = _SingleDigestSink();
      final hasher = sha256.startChunkedConversion(hashOutput);
      int received = 0;

      try {
        await for (final chunk in response) {
          if (isCancelled != null && isCancelled()) {
            throw const UpdateCancelledException();
          }
          received += chunk.length;
          if (received > release.size) {
            throw const FormatException('下载文件超出预期大小');
          }
          sink.add(chunk);
          hasher.add(chunk);
          onProgress?.call(received, release.size);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      hasher.close();

      if (received != release.size) {
        throw const FormatException('安装包下载不完整');
      }
      final digest = hashOutput.digest.toString().toLowerCase();
      if (digest != release.sha256) {
        throw const FormatException('安装包 SHA-256 校验未通过');
      }

      if (await finalFile.exists()) await finalFile.delete();
      await partFile.rename(finalFile.path);
      return finalFile;
    } catch (e) {
      if (await partFile.exists()) {
        await partFile.delete();
      }
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> triggerInstall(UpdateRelease release) async {
    await _channel.invokeMethod<bool>('install', {
      'version': release.version,
      'build': release.build,
      'size': release.size,
      'sha256': release.sha256,
    });
  }

  static bool isAllowedUri(Uri uri) {
    if (uri.scheme != 'https') return false;
    if (uri.hasPort && uri.port != 443) return false;
    return allowedHosts.contains(uri.host.toLowerCase());
  }

  Future<String> _fetchManifestText(Uri uri) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final response = await _getWithAllowlistedRedirects(client, uri);
      if (response.statusCode == 404) {
        throw const HttpException('尚未发布远程版本');
      }
      if (response.statusCode != 200) {
        throw HttpException('检查更新失败 (HTTP ${response.statusCode})');
      }
      final bytes = <int>[];
      await for (final chunk in response) {
        bytes.addAll(chunk);
        if (bytes.length > UpdateRelease.maxManifestBytes) {
          throw const FormatException('更新清单过大');
        }
      }
      return utf8.decode(bytes);
    } finally {
      client.close(force: true);
    }
  }

  Future<HttpClientResponse> _getWithAllowlistedRedirects(
    HttpClient client,
    Uri initial,
  ) async {
    Uri current = initial;
    for (int hop = 0; hop <= 6; hop++) {
      if (!isAllowedUri(current)) {
        throw HttpException('已拦截非可信更新地址: ${current.host}');
      }
      final req = await client.getUrl(current);
      req.followRedirects = false;
      req.headers.set(HttpHeaders.userAgentHeader, 'PixelLedger-Android');
      final res = await req.close();
      if (res.isRedirect) {
        final loc = res.headers.value(HttpHeaders.locationHeader);
        await res.drain<void>();
        if (loc == null || loc.isEmpty) {
          throw const HttpException('更新重定向地址缺失');
        }
        current = current.resolve(loc);
        continue;
      }
      return res;
    }
    throw const HttpException('更新重定向次数过多');
  }
}

class UpdateCancelledException implements Exception {
  const UpdateCancelledException();
}

class _SingleDigestSink implements Sink<Digest> {
  Digest? _digest;

  Digest get digest => _digest!;

  @override
  void add(Digest data) => _digest = data;

  @override
  void close() {}
}
