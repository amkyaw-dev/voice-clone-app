package com.amkyawdev.myanmar_voice_studio

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.yausername.ffmpeg.FFmpeg
import com.yausername.youtubedl_android.YoutubeDL
import com.yausername.youtubedl_android.YoutubeDLRequest
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * yt-dlp engine (youtubedl-android: bundled Python + FFmpeg, updatable
 * extractors) exposed to Dart for both YouTube and TikTok.
 */
class YtDlpChannel(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "amkyaw/ytdlp")
    private val executor: ExecutorService = Executors.newCachedThreadPool()
    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    private var initialized = false

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "init" -> runAsync(result) {
                ensureInit()
                engineVersion()
            }
            "info" -> {
                val url = call.argument<String>("url")
                    ?: return result.error("BAD_ARGS", "url is required", null)
                runAsync(result) {
                    ensureInit()
                    val request = YoutubeDLRequest(url).apply {
                        addOption("--dump-single-json")
                        addOption("--no-playlist")
                    }
                    YoutubeDL.getInstance().execute(request).out.trim()
                }
            }
            "download" -> {
                val url = call.argument<String>("url")
                    ?: return result.error("BAD_ARGS", "url is required", null)
                val outputDir = call.argument<String>("outputDir")
                    ?: return result.error("BAD_ARGS", "outputDir is required", null)
                val taskId = call.argument<String>("taskId") ?: "amkyaw-dl"
                val format = call.argument<String>("format") ?: "best"
                val audioFormat = call.argument<String>("audioFormat")
                val subtitleOnly = call.argument<Boolean>("subtitleOnly") ?: false
                val subtitles = call.argument<Boolean>("subtitles") ?: false
                val subtitleLangs = call.argument<String>("subtitleLangs") ?: "my,en.*"
                runAsync(result) {
                    ensureInit()
                    download(
                        url, outputDir, taskId, format, audioFormat,
                        subtitleOnly, subtitles, subtitleLangs,
                    )
                }
            }
            "cancel" -> {
                val taskId = call.argument<String>("taskId")
                    ?: return result.error("BAD_ARGS", "taskId is required", null)
                result.success(YoutubeDL.getInstance().destroyProcessById(taskId))
            }
            "version" -> runAsync(result) {
                ensureInit()
                engineVersion()
            }
            else -> result.notImplemented()
        }
    }

    @Synchronized
    private fun ensureInit() {
        if (initialized) return
        YoutubeDL.getInstance().init(context)
        FFmpeg.getInstance().init(context)
        try {
            YoutubeDL.getInstance().updateYoutubeDL(context, YoutubeDL.UpdateChannel.STABLE)
        } catch (e: Exception) {
            // Offline devices keep the yt-dlp version shipped in the AAR.
        }
        initialized = true
    }

    private fun engineVersion(): String = try {
        YoutubeDL.getInstance().version(context) ?: "unknown"
    } catch (e: Exception) {
        "unknown"
    }

    private val mediaExtensions = setOf(
        "mp4", "mkv", "webm", "mov", "m4a", "mp3", "aac", "opus", "wav", "flac",
    )

    private fun newestMediaFile(dir: File, startedAt: Long): File? =
        dir.listFiles()
            ?.filter { file ->
                file.isFile &&
                    file.extension.lowercase() in mediaExtensions &&
                    file.lastModified() >= startedAt - 2000
            }
            ?.maxByOrNull { it.lastModified() }

    private fun download(
        url: String,
        outputDir: String,
        taskId: String,
        format: String,
        audioFormat: String?,
        subtitleOnly: Boolean,
        subtitles: Boolean,
        subtitleLangs: String,
    ): Map<String, Any?> {
        val dir = File(outputDir)
        dir.mkdirs()
        val startedAt = System.currentTimeMillis()

        val request = YoutubeDLRequest(url).apply {
            addOption("--no-playlist")
            // Line oriented output so the engine can parse "[download] xx.x% ... ETA"
            addOption("--newline")
            addOption("--force-overwrites")
            addOption("-f", format)
            if (audioFormat != null) {
                addOption("-x")
                addOption("--audio-format", audioFormat)
            } else if (!subtitleOnly) {
                addOption("--merge-output-format", "mp4")
            }
            addOption("-o", "$outputDir/%(title).70s.%(ext)s")
            if (subtitleOnly) {
                addOption("--skip-download")
            }
            if (subtitles || subtitleOnly) {
                addOption("--write-subs")
                addOption("--write-auto-subs")
                addOption("--sub-langs", subtitleLangs)
                addOption("--convert-subs", "srt")
            }
        }

        // The engine reports progress as 0..100 and ETA in seconds.
        val response = YoutubeDL.getInstance().execute(request, taskId) { progress, eta, _ ->
            mainHandler.post {
                channel.invokeMethod(
                    "progress",
                    mapOf(
                        "taskId" to taskId,
                        "progress" to (progress / 100f),
                        "eta" to eta,
                    ),
                )
            }
        }

        val media = newestMediaFile(dir, startedAt)
        val path = media?.absolutePath
            ?: response.out.lines()
                .map { it.trim() }
                .lastOrNull { it.startsWith("/") && File(it).exists() }

        val base = media?.nameWithoutExtension
        val subs = dir.listFiles()
            ?.filter { file ->
                file.isFile &&
                    file.extension.equals("srt", ignoreCase = true) &&
                    file.lastModified() >= startedAt - 2000 &&
                    (base == null || file.nameWithoutExtension == base || subtitleOnly)
            }
            ?.map { it.absolutePath }
            ?: emptyList()

        return mapOf(
            "path" to path,
            "subtitles" to subs,
        )
    }

    private fun runAsync(result: MethodChannel.Result, block: () -> Any?) {
        executor.execute {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (e: YoutubeDL.CanceledException) {
                mainHandler.post { result.error("CANCELLED", "Download cancelled", null) }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("YTDLP_ERROR", e.message ?: e.javaClass.simpleName, null)
                }
            }
        }
    }
}
