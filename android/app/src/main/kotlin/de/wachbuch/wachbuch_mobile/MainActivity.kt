package de.wachbuch.wachbuch_mobile

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Nur die Variante „direct“ bringt hier Code mit; siehe docs/UPDATES.md.
        AppUpdates.register(this, flutterEngine.dartExecutor.binaryMessenger)
        Push.register(this, flutterEngine.dartExecutor.binaryMessenger)
        ChatMedia.register(this, flutterEngine.dartExecutor.binaryMessenger)
        ChatBiometrics.register(this, flutterEngine.dartExecutor.binaryMessenger)
        Push.onIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        Push.onIntent(intent)
    }
}
