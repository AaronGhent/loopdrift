package nz.aghent.loopdrift

import android.content.Context
import android.graphics.Color
import android.graphics.Matrix
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.VideoSize
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.ui.AspectRatioFrameLayout
import androidx.media3.ui.PlayerView
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformView
import java.io.File

@OptIn(UnstableApi::class)
class HdrPlayerView(
    context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
) : PlatformView, MethodChannel.MethodCallHandler {
    private val stage = FrameLayout(context).apply {
        setBackgroundColor(Color.BLACK)
    }
    private val playerView = PlayerView(context).apply {
        useController = false
        resizeMode = AspectRatioFrameLayout.RESIZE_MODE_FIT
        setBackgroundColor(Color.BLACK)
        layoutParams = FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.MATCH_PARENT,
        )
    }
    private val channel = MethodChannel(messenger, "loopdrift/hdr_$viewId")
    private val handler = Handler(Looper.getMainLooper())
    private var player: ExoPlayer? = null
    private var disposed = false
    private var ready = false
    private var repeatRemaining = 1
    private var infiniteRepeat = false
    private var errorSent = false
    private var videoWidth = 0
    private var videoHeight = 0
    private val positionRunnable = object : Runnable {
        override fun run() {
            if (disposed) return
            val current = player
            if (current == null) {
                handler.postDelayed(this, 150)
                return
            }
            channel.invokeMethod(
                "position",
                mapOf(
                    "positionMs" to current.currentPosition,
                    "durationMs" to current.duration,
                    "playing" to current.isPlaying,
                    "live" to current.isCurrentMediaItemLive,
                    "seekable" to current.isCurrentMediaItemSeekable,
                ),
            )
            handler.postDelayed(this, 150)
        }
    }

    init {
        stage.addView(playerView)
        channel.setMethodCallHandler(this)
        handler.postDelayed(positionRunnable, 150)
    }

    override fun getView(): View = stage

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "prepare" -> {
                val uri = call.argument<String>("uri")
                if (uri == null) {
                    result.error("bad_args", "uri required", null)
                    return
                }
                prepare(
                    uri = uri,
                    startPositionMs = call.argument<Int>("startPositionMs") ?: 0,
                    headers = stringMap(call.argument<Map<*, *>>("headers")),
                    mimeType = call.argument<String>("mimeType"),
                )
                result.success(null)
            }
            "play" -> {
                player?.play()
                result.success(null)
            }
            "pause" -> {
                player?.pause()
                result.success(null)
            }
            "stop" -> {
                player?.stop()
                result.success(null)
            }
            "seek" -> {
                val positionMs = call.argument<Int>("positionMs") ?: 0
                player?.seekTo(positionMs.toLong())
                result.success(null)
            }
            "setRepeat" -> {
                val count = call.argument<Int>("repeatCount") ?: 1
                if (count < 0) {
                    infiniteRepeat = true
                    repeatRemaining = 1
                } else {
                    infiniteRepeat = false
                    repeatRemaining = count.coerceAtLeast(1)
                }
                result.success(null)
            }
            "dispose" -> {
                dispose()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun stringMap(raw: Map<*, *>?): Map<String, String> {
        if (raw == null) return emptyMap()
        val result = mutableMapOf<String, String>()
        for ((key, value) in raw) {
            if (key is String && value is String) result[key] = value
        }
        return result
    }

    private fun prepare(
        uri: String,
        startPositionMs: Int,
        headers: Map<String, String>,
        mimeType: String?,
    ) {
        if (disposed) return
        player?.release()
        player = null
        playerView.player = null
        ready = false
        errorSent = false
        videoWidth = 0
        videoHeight = 0
        repeatRemaining = 1
        infiniteRepeat = false

        val renderers = androidx.media3.exoplayer.DefaultRenderersFactory(stage.context)
            .setEnableDecoderFallback(true)
        val builder = ExoPlayer.Builder(stage.context)
            .setRenderersFactory(renderers)
        if (headers.isNotEmpty()) {
            val httpFactory = DefaultHttpDataSource.Factory()
                .setDefaultRequestProperties(headers)
            builder.setMediaSourceFactory(
                DefaultMediaSourceFactory(httpFactory),
            )
        }
        val current = builder.build()
        player = current
        playerView.player = current
        current.repeatMode = Player.REPEAT_MODE_OFF
        val itemBuilder = MediaItem.Builder().setUri(mediaUri(uri))
        if (!mimeType.isNullOrEmpty()) itemBuilder.setMimeType(mimeType)
        current.setMediaItem(itemBuilder.build())
        if (startPositionMs > 0) {
            current.seekTo(startPositionMs.toLong())
        }
        current.addListener(object : Player.Listener {
            override fun onVideoSizeChanged(videoSize: VideoSize) {
                if (disposed || player !== current) return
                videoWidth = videoSize.width
                videoHeight = videoSize.height
            }

            override fun onPlaybackStateChanged(playbackState: Int) {
                if (disposed || player !== current) return
                if (playbackState == Player.STATE_READY && !ready) {
                    ready = true
                    errorSent = false
                    val colorInfo = current.videoFormat?.colorInfo
                    val transfer = colorInfo?.colorTransfer
                    val hdr = transfer == C.COLOR_TRANSFER_ST2084 ||
                        transfer == C.COLOR_TRANSFER_HLG
                    val counters = current.videoDecoderCounters
                    val frames = counters?.renderedOutputBufferCount ?: -1
                    val drops = counters?.droppedBufferCount ?: -1
                    Log.i(
                        "HdrPlayer",
                        "ready ${videoWidth}x${videoHeight} " +
                            "durationMs=${current.duration} " +
                            "hdr=$hdr transfer=$transfer " +
                            "colorSpace=${colorInfo?.colorSpace} " +
                            "frames=$frames drops=$drops",
                    )
                    channel.invokeMethod(
                        "ready",
                        mapOf(
                            "width" to videoWidth,
                            "height" to videoHeight,
                            "durationMs" to current.duration,
                            "live" to current.isCurrentMediaItemLive,
                            "seekable" to current.isCurrentMediaItemSeekable,
                            "hdr" to hdr,
                            "transfer" to transfer,
                            "colorSpace" to colorInfo?.colorSpace,
                            "frames" to frames,
                            "drops" to drops,
                        ),
                    )
                }
                if (playbackState == Player.STATE_ENDED) {
                    handleEnded(current)
                }
            }

            override fun onPlayerError(error: PlaybackException) {
                if (disposed || player !== current || errorSent) return
                errorSent = true
                Log.w(
                    "HdrPlayer",
                    "error ${error.errorCodeName}: ${error.message}",
                )
                channel.invokeMethod(
                    "error",
                    mapOf(
                        "code" to error.errorCodeName,
                        "message" to error.message,
                    ),
                )
            }
        })
        Log.i("HdrPlayer", "prepare startPositionMs=$startPositionMs")
        current.prepare()
    }

    private fun mediaUri(uri: String): Uri {
        return if (uri.startsWith("content://") ||
            uri.startsWith("file://") ||
            uri.startsWith("http://") ||
            uri.startsWith("https://") ||
            uri.startsWith("rtsp://")
        ) {
            Uri.parse(uri)
        } else {
            Uri.fromFile(File(uri))
        }
    }

    private fun handleEnded(current: ExoPlayer) {
        if (infiniteRepeat) {
            current.seekTo(0)
            current.play()
            return
        }
        if (repeatRemaining > 1) {
            repeatRemaining--
            current.seekTo(0)
            current.play()
            return
        }
        val counters = current.videoDecoderCounters
        Log.i(
            "HdrPlayer",
            "ended frames=${counters?.renderedOutputBufferCount ?: -1} " +
                "drops=${counters?.droppedBufferCount ?: -1}",
        )
        channel.invokeMethod("ended", null)
    }

    override fun dispose() {
        if (disposed) return
        disposed = true
        handler.removeCallbacks(positionRunnable)
        channel.setMethodCallHandler(null)
        playerView.player = null
        player?.release()
        player = null
        stage.removeAllViews()
    }
}

class HdrPlayerFactory(
    private val messenger: BinaryMessenger,
) : io.flutter.plugin.platform.PlatformViewFactory(
    io.flutter.plugin.common.StandardMessageCodec.INSTANCE,
) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        return HdrPlayerView(context, messenger, viewId)
    }
}
