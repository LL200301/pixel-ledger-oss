// Copyright (C) 2026 LL200301
// SPDX-License-Identifier: GPL-3.0-only

package com.pixelledger.pixel_ledger

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        UpdateInstaller.register(this, flutterEngine)
    }
}
