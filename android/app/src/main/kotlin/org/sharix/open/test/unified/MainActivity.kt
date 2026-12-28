package org.sharix.open.test.unified

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import org.sharix.mobile.attention.SharixAttentionBridge
import org.sharix.mobile.push.SharixPushBridge

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SharixPushBridge.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        SharixAttentionBridge.attach(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        SharixPushBridge.handleIntent(intent)
    }

    override fun onDestroy() {
        SharixAttentionBridge.detach()
        SharixPushBridge.detach(this)
        super.onDestroy()
    }
}
