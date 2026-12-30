package com.amkyawdev.myanmar_voice_studio

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        YtDlpChannel(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }
}
