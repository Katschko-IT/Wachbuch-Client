package de.wachbuch.wachbuch_mobile

import android.content.Context
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.FrameDropEffect
import androidx.media3.effect.Presentation
import androidx.media3.transformer.AudioEncoderSettings
import androidx.media3.transformer.Composition
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.InAppMp4Muxer
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import androidx.media3.transformer.VideoEncoderSettings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Verkleinert Videos für den Chat (ADR-0003): immer neu kodiert als H.264/AAC, ohne Metadaten
 * des Originals und damit ohne Aufnahmeort. Gegenstück: `lib/services/chat_media_device.dart`.
 */
@OptIn(UnstableApi::class)
object ChatMedia {
    private const val CHANNEL = "de.katschko.staffeta/media"
    private const val AUDIO_BITRATE = 96_000
    private const val MAX_FRAME_RATE = 30f
    private const val PROGRESS_INTERVAL_MS = 300L

    private val handler = Handler(Looper.getMainLooper())
    private var cancelRunning: (() -> Unit)? = null

    fun register(context: Context, messenger: BinaryMessenger) {
        val channel = MethodChannel(messenger, CHANNEL)
        val app = context.applicationContext
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "compressVideo" -> compress(app, channel, call, result)
                "cancel" -> {
                    cancelRunning?.invoke()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private class VideoInfo(val width: Int, val height: Int, val durationMs: Long)

    /** Maße wie angezeigt, also nach der Drehung; `null`, wenn kein lesbares Video. */
    private fun probe(path: String): VideoInfo? {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(path)
            fun number(key: Int) = retriever.extractMetadata(key)?.toLongOrNull()
            val width = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toInt() ?: return null
            val height = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toInt() ?: return null
            val duration = number(MediaMetadataRetriever.METADATA_KEY_DURATION) ?: return null
            val turned = (number(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION) ?: 0L) % 180L != 0L
            if (width < 1 || height < 1 || duration < 1) return null
            if (turned) VideoInfo(height, width, duration) else VideoInfo(width, height, duration)
        } catch (_: RuntimeException) {
            null
        } finally {
            retriever.release()
        }
    }

    private fun compress(
        context: Context,
        channel: MethodChannel,
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val input = call.argument<String>("input")
        val output = call.argument<String>("output")
        val maxShortSide = call.argument<Int>("shortSide")
        val maxDurationMs = call.argument<Int>("maxDurationMs")?.toLong()
        val videoBitrate = call.argument<Int>("videoBitrate")
        if (input == null || output == null || maxShortSide == null || maxDurationMs == null || videoBitrate == null) {
            return result.error("failed", "Angaben fehlen.", null)
        }
        if (cancelRunning != null) return result.error("busy", "Es läuft schon ein Video.", null)
        val source = probe(input) ?: return result.error("unsupported", "Kein lesbares Video.", null)

        // Nie vergrößern; H.264 verlangt gerade Kantenlängen.
        val shortSide = minOf(maxShortSide, source.width, source.height) / 2 * 2
        if (shortSide < 2) return result.error("unsupported", "Video ist zu klein.", null)

        lateinit var transformer: Transformer
        val holder = ProgressHolder()
        val progress =
            object : Runnable {
                override fun run() {
                    if (transformer.getProgress(holder) == Transformer.PROGRESS_STATE_AVAILABLE) {
                        channel.invokeMethod("progress", holder.progress / 100.0)
                    }
                    handler.postDelayed(this, PROGRESS_INTERVAL_MS)
                }
            }

        fun finish(answer: () -> Unit) {
            handler.removeCallbacks(progress)
            cancelRunning = null
            answer()
        }

        fun fail(code: String, message: String?) = finish {
            File(output).delete()
            result.error(code, message, null)
        }

        val listener =
            object : Transformer.Listener {
                override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                    val info = probe(output) ?: return fail("failed", "Ergebnis ist nicht lesbar.")
                    finish {
                        result.success(
                            mapOf(
                                "width" to info.width,
                                "height" to info.height,
                                "durationMs" to info.durationMs.toInt(),
                                "sourceDurationMs" to
                                    source.durationMs.coerceAtMost(Int.MAX_VALUE.toLong()).toInt(),
                            ),
                        )
                    }
                }

                override fun onError(
                    composition: Composition,
                    exportResult: ExportResult,
                    exportException: ExportException,
                ) = fail("failed", exportException.errorCodeName)
            }

        transformer =
            Transformer.Builder(context)
                .setVideoMimeType(MimeTypes.VIDEO_H264)
                .setAudioMimeType(MimeTypes.AUDIO_AAC)
                // Eigene Bitraten erzwingen das Neukodieren; sonst würde Media3 passende
                // Spuren unverändert übernehmen.
                .setEncoderFactory(
                    DefaultEncoderFactory.Builder(context)
                        .setRequestedVideoEncoderSettings(
                            VideoEncoderSettings.Builder().setBitrate(videoBitrate).build(),
                        ).setRequestedAudioEncoderSettings(
                            AudioEncoderSettings.Builder().setBitrate(AUDIO_BITRATE).build(),
                        ).build(),
                )
                // Media3 überträgt Metadaten des Originals (Aufnahmeort, Gerät): alle verwerfen.
                .setMuxerFactory(InAppMp4Muxer.Factory { entries -> entries.clear() })
                .addListener(listener)
                .build()

        val item = MediaItem.Builder().setUri(Uri.fromFile(File(input)))
        if (source.durationMs > maxDurationMs) {
            item.setClippingConfiguration(
                MediaItem.ClippingConfiguration.Builder().setEndPositionMs(maxDurationMs).build(),
            )
        }
        val edited =
            EditedMediaItem.Builder(item.build())
                .setEffects(
                    Effects(
                        emptyList(),
                        listOf(
                            FrameDropEffect.createDefaultFrameDropEffect(MAX_FRAME_RATE),
                            Presentation.createForShortSide(shortSide),
                        ),
                    ),
                ).build()
        // Fehlt die Tonspur, ergänzt Media3 Stille.
        val composition = Composition.Builder(EditedMediaItemSequence.withAudioAndVideoFrom(listOf(edited)))
        // HDR-Aufnahmen für H.264 in den normalen Farbraum umrechnen.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            composition.setHdrMode(Composition.HDR_MODE_TONE_MAP_HDR_TO_SDR_USING_OPEN_GL)
        }

        cancelRunning = {
            transformer.cancel()
            fail("cancelled", null)
        }
        try {
            transformer.start(composition.build(), output)
            handler.post(progress)
        } catch (error: RuntimeException) {
            fail("failed", error.message)
        }
    }
}
