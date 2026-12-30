package com.amkyawdev.myanmar_voice_studio

import android.content.Intent
import android.provider.Settings
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "amkyaw/system")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "ttsSettings" -> result.success(openTtsSettings())
                    "ttsInstallData" -> result.success(
                        open(Intent(TextToSpeech.Engine.ACTION_INSTALL_TTS_DATA)),
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun openTtsSettings(): Boolean =
        open(Intent("com.android.settings.TTS_SETTINGS")) || open(Intent(Settings.ACTION_SETTINGS))

    private fun open(intent: Intent): Boolean {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }
}
