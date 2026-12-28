// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

package com.pixelledger.pixel_ledger

import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.security.MessageDigest

class UpdateFileProvider : FileProvider()

object UpdateInstaller {
    private const val CHANNEL = "com.pixelledger/update"
    private const val UPDATE_DIR = "pixel-ledger-update"
    private const val APK_NAME = "update.apk"

    fun register(context: Context, flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "installed" -> handleInstalled(context, result)
                    "permission" -> handlePermission(context, call, result)
                    "install" -> handleInstall(context, call, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun handleInstalled(context: Context, result: MethodChannel.Result) {
        try {
            val info = getInstalledPackageInfo(context)
            val build = getVersionCode(info)
            val version = info.versionName ?: "1.0.0"
            result.success(mapOf("version" to version, "build" to build))
        } catch (e: Exception) {
            result.error("INSTALLED_ERROR", e.message, null)
        }
    }

    private fun handlePermission(context: Context, call: MethodCall, result: MethodChannel.Result) {
        val openSettings = call.argument<Boolean>("openSettings") ?: false
        val canInstall = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.packageManager.canRequestPackageInstalls()
        } else {
            true
        }
        if (!canInstall && openSettings && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${context.packageName}")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        }
        result.success(canInstall)
    }

    private fun handleInstall(context: Context, call: MethodCall, result: MethodChannel.Result) {
        try {
            val expectedVersion = call.argument<String>("version") ?: ""
            val expectedBuild = (call.argument<Number>("build") ?: 0L).toLong()
            val expectedSize = (call.argument<Number>("size") ?: 0L).toLong()
            val expectedSha256 = (call.argument<String>("sha256") ?: "").lowercase()

            val apkFile = File(File(context.cacheDir, UPDATE_DIR), APK_NAME)
            if (!apkFile.exists() || !apkFile.isFile) {
                result.error("MISSING_APK", "安装包不存在", null)
                return
            }
            if (expectedSize > 0 && apkFile.length() != expectedSize) {
                result.error("SIZE_MISMATCH", "安装包大小校验失败", null)
                return
            }
            if (expectedSha256.length == 64) {
                val actualHash = sha256File(apkFile)
                if (actualHash != expectedSha256) {
                    result.error("SHA256_MISMATCH", "安装包完整性校验失败", null)
                    return
                }
            }

            val installedInfo = getInstalledPackageInfo(context)
            val currentBuild = getVersionCode(installedInfo)
            val archiveInfo = getArchivePackageInfo(context, apkFile.absolutePath)
                ?: run {
                    result.error("INVALID_APK", "无法解析安装包", null)
                    return
                }

            if (archiveInfo.packageName != context.packageName) {
                result.error("PACKAGE_MISMATCH", "安装包应用标识不匹配", null)
                return
            }
            val archiveBuild = getVersionCode(archiveInfo)
            if (archiveBuild <= currentBuild || (expectedBuild > 0 && archiveBuild != expectedBuild)) {
                result.error("VERSION_MISMATCH", "安装包版本号不符合升级条件", null)
                return
            }
            if (expectedVersion.isNotEmpty() && archiveInfo.versionName != expectedVersion) {
                result.error("VERSION_NAME_MISMATCH", "安装包版本名称不匹配", null)
                return
            }

            val installedSigners = extractSignerDigests(installedInfo)
            val archiveSigners = extractSignerDigests(archiveInfo)
            if (installedSigners.isEmpty() || installedSigners != archiveSigners) {
                result.error("SIGNATURE_MISMATCH", "安装包签名证书与当前应用不一致", null)
                return
            }

            val uri = FileProvider.getUriForFile(
                context,
                "${context.packageName}.updates",
                apkFile
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("INSTALL_ERROR", e.message ?: "启动安装失败", null)
        }
    }

    @Suppress("DEPRECATION")
    private fun getInstalledPackageInfo(context: Context): PackageInfo {
        val pm = context.packageManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            pm.getPackageInfo(context.packageName, PackageManager.GET_SIGNING_CERTIFICATES)
        } else {
            pm.getPackageInfo(context.packageName, PackageManager.GET_SIGNATURES)
        }
    }

    @Suppress("DEPRECATION")
    private fun getArchivePackageInfo(context: Context, apkPath: String): PackageInfo? {
        val pm = context.packageManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            pm.getPackageArchiveInfo(apkPath, PackageManager.GET_SIGNING_CERTIFICATES)
        } else {
            pm.getPackageArchiveInfo(apkPath, PackageManager.GET_SIGNATURES)
        }
    }

    @Suppress("DEPRECATION")
    private fun getVersionCode(info: PackageInfo): Long {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode
        } else {
            info.versionCode.toLong()
        }
    }

    @Suppress("DEPRECATION")
    private fun extractSignerDigests(info: PackageInfo): Set<String> {
        val sigs = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.signingInfo?.let {
                if (it.hasMultipleSigners()) it.apkContentsSigners else it.signingCertificateHistory
            } ?: emptyArray()
        } else {
            info.signatures ?: emptyArray()
        }
        return sigs.map { sig ->
            MessageDigest.getInstance("SHA-256")
                .digest(sig.toByteArray())
                .joinToString("") { "%02x".format(it) }
        }.toSet()
    }

    private fun sha256File(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        FileInputStream(file).use { fis ->
            val buf = ByteArray(16384)
            while (true) {
                val n = fis.read(buf)
                if (n <= 0) break
                digest.update(buf, 0, n)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }
}
