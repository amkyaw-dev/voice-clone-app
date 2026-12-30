package com.amkyawdev.myanmar_voice_studio

import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.provider.Settings
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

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
                    "captureWebView" -> {
                        val bytes = captureWebView()
                        if (bytes == null) {
                            result.error("no_browser_view", "No WebView on screen", null)
                        } else {
                            result.success(bytes)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /// PNG of the first WebView in the view tree - the HTML preview - so the
    /// renderer records what the browser engine painted.
    private fun captureWebView(): ByteArray? {
        val web = findWebView(window.decorView) ?: return null
        if (web.width <= 0 || web.height <= 0) return null
        val bitmap = Bitmap.createBitmap(web.width, web.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        web.draw(canvas)
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        bitmap.recycle()
        return out.toByteArray()
    }

    private fun findWebView(view: View): WebView? {
        if (view is WebView) return view
        if (view is ViewGroup) {
            for (i in 0 until view.childCount) {
                val found = findWebView(view.getChildAt(i))
                if (found != null) return found
            }
        }
        return null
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
