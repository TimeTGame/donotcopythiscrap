package org.sharix.mobile.attention

import android.app.Activity
import android.media.AudioAttributes
import android.media.MediaPlayer
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

object SharixAttentionBridge {
    private const val CHANNEL = "org.sharix.mobile/attention"
    private const val CACHE_FILE = "sharix_notification_chime.wav"

    private var channel: MethodChannel? = null
    private var player: MediaPlayer? = null

    fun attach(activity: Activity, messenger: BinaryMessenger) {
        channel?.setMethodCallHandler(null)
        channel = MethodChannel(messenger, CHANNEL).also { methodChannel ->
            methodChannel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "playChime" -> {
                        playChime(activity, call)
                        result.success(null)
                    }
                    "stop" -> {
                        stopPlayer()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    fun detach() {
        channel?.setMethodCallHandler(null)
        channel = null
        stopPlayer()
    }

    private fun playChime(activity: Activity, call: MethodCall) {
        val wav = call.argument<ByteArray>("wav") ?: return
        if (wav.isEmpty()) return

        val audioFile = File(activity.cacheDir, CACHE_FILE)
        try {
            if (!audioFile.exists() || audioFile.length() != wav.size.toLong()) {
                audioFile.writeBytes(wav)
            }
        } catch (_: Exception) {
            return
        }

        stopPlayer()
        val nextPlayer = MediaPlayer()
        try {
            nextPlayer.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            nextPlayer.setDataSource(audioFile.absolutePath)
            nextPlayer.setOnCompletionListener { completed ->
                if (player === completed) player = null
                completed.release()
            }
            nextPlayer.prepare()
            player = nextPlayer
            nextPlayer.start()
        } catch (_: Exception) {
            nextPlayer.release()
        }
    }

    private fun stopPlayer() {
        val current = player
        player = null
        if (current != null) {
            try {
                if (current.isPlaying) current.stop()
            } catch (_: IllegalStateException) {
                // The player may already be completing or released.
            }
            current.release()
        }
    }
}
