package nz.aghent.loopdrift

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapShader
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.RenderEffect
import android.graphics.RuntimeShader
import android.graphics.Shader
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.TextureView
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.VideoSize
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.exoplayer.DefaultRenderersFactory
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.mediacodec.MediaCodecSelector
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformView
import java.io.File

@OptIn(UnstableApi::class)
class NativeCrossfadeView(
    context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
) : PlatformView, MethodChannel.MethodCallHandler {
    private val stage = FrameLayout(context).apply {
        setBackgroundColor(Color.BLACK)
    }
    private val views = arrayOf<TextureView>(
        TextureView(context),
        TextureView(context),
    )
    private val players = arrayOfNulls<ExoPlayer>(2)
    private val ready = booleanArrayOf(false, false)
    private val videoAspect = FloatArray(2)
    private val prepareStart = LongArray(2)
    private val preloadMs = LongArray(2)
    private val preparedRequests = arrayOfNulls<PrepareRequest>(2)
    private val softwareRetryUsed = booleanArrayOf(false, false)
    private val usingSoftware = booleanArrayOf(false, false)

    private data class PrepareRequest(
        val uri: String,
        val visible: Boolean,
        val preloadOnly: Boolean,
        val startPositionMs: Int,
        val headers: Map<String, String>,
        val mimeType: String?,
    )
    private val channel = MethodChannel(messenger, "loopdrift/crossfade_$viewId")
    private var fadeStart = 0L
    private var disposed = false
    private val handler = Handler(Looper.getMainLooper())
    private var volumeAnimator: ValueAnimator? = null
    private var lutBitmap: Bitmap? = null
    private var lutEffect: RenderEffect? = null
    private val positionRunnable = object : Runnable {
        override fun run() {
            if (disposed) return
            for (index in players.indices) {
                val player = players[index] ?: continue
                channel.invokeMethod(
                    "position",
                    mapOf(
                        "index" to index,
                        "positionMs" to player.currentPosition,
                        "durationMs" to player.duration,
                        "playing" to player.isPlaying,
                        "live" to player.isCurrentMediaItemLive,
                        "seekable" to player.isCurrentMediaItemSeekable,
                    ),
                )
            }
            handler.postDelayed(this, 500)
        }
    }

    init {
        for (index in views.indices) {
            views[index].layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
            views[index].alpha = if (index == 0) 1f else 0.001f
            if (index == 1) views[index].visibility = View.INVISIBLE
            views[index].addOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ ->
                applyAspect(index)
            }
            stage.addView(views[index])
        }
        channel.setMethodCallHandler(this)
        handler.postDelayed(positionRunnable, 500)
    }

    override fun getView(): View = stage

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "prepare" -> {
                val index = call.argument<Int>("index") ?: 0
                val uri = call.argument<String>("uri")
                if (uri == null) {
                    result.error("bad_args", "uri required", null)
                    return
                }
                val preferSoftware = call.argument<Boolean>("preferSoftware") ?: false
                val visible = call.argument<Boolean>("visible") ?: (index == 0)
                val preloadOnly =
                    call.argument<Boolean>("preloadOnly") ?: false
                val startPositionMs =
                    call.argument<Int>("startPositionMs") ?: 0
                val headers = stringMap(call.argument<Map<*, *>>("headers"))
                val mimeType = call.argument<String>("mimeType")
                prepare(
                    index,
                    uri,
                    preferSoftware,
                    visible,
                    preloadOnly,
                    startPositionMs,
                    headers,
                    mimeType,
                )
                result.success(null)
            }
            "crossfade" -> {
                val to = call.argument<Int>("to") ?: 1
                val duration = call.argument<Int>("durationMs") ?: 1500
                crossfade(to, duration)
                result.success(null)
            }
            "cut" -> {
                val to = call.argument<Int>("to") ?: 1
                cut(to)
                result.success(null)
            }
            "play" -> {
                val index = call.argument<Int>("index") ?: 0
                players.getOrNull(index)?.play()
                result.success(null)
            }
            "pause" -> {
                val index = call.argument<Int>("index") ?: 0
                players.getOrNull(index)?.pause()
                result.success(null)
            }
            "seek" -> {
                val index = call.argument<Int>("index") ?: 0
                val positionMs = call.argument<Int>("positionMs") ?: 0
                players.getOrNull(index)?.seekTo(positionMs.toLong())
                result.success(null)
            }
            "setRepeat" -> {
                val repeat = call.argument<Boolean>("repeat") ?: true
                players[0]?.repeatMode = if (repeat) {
                    Player.REPEAT_MODE_ONE
                } else {
                    Player.REPEAT_MODE_OFF
                }
                result.success(null)
            }
            "setLut" -> {
                applyLutPath(call.argument<String>("path"))
                result.success(null)
            }
            "metrics" -> result.success(metricsmap(0))
            "dispose" -> {
                dispose()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun applyLutPath(path: String?) {
        if (disposed) return
        if (path.isNullOrEmpty()) {
            lutBitmap?.recycle()
            lutBitmap = null
            lutEffect = null
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                for (view in views) view.setRenderEffect(null)
            }
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            Log.w("NativeCrossfade", "LUT requires Android 13 or newer")
            return
        }
        val file = File(path)
        Thread {
            val built = try {
                buildLutEffect(file)
            } catch (error: Exception) {
                Log.w("NativeCrossfade", "LUT load failed", error)
                null
            }
            handler.post {
                if (disposed) {
                    built?.second?.recycle()
                    return@post
                }
                if (built == null) {
                    Log.w("NativeCrossfade", "LUT rejected: ${file.name}")
                    return@post
                }
                lutBitmap?.recycle()
                lutBitmap = built.second
                lutEffect = built.first
                for (view in views) view.setRenderEffect(built.first)
                Log.i("NativeCrossfade", "LUT applied: ${file.name}")
            }
        }.start()
    }

    private data class LutTable(val size: Int, val values: FloatArray)

    private fun parseCube(file: File): LutTable? {
        if (file.length() > 4L * 1024 * 1024) return null
        var size = 0
        var expected = 0
        val values = ArrayList<Float>()
        for (raw in file.readLines()) {
            val line = raw.trim()
            if (line.isEmpty() || line.startsWith("#")) continue
            val parts = line.split(Regex("\\s+"))
            val key = parts[0].uppercase()
            when (key) {
                "TITLE" -> continue
                "LUT_3D_SIZE" -> {
                    size = parts.getOrNull(1)?.toIntOrNull() ?: return null
                    if (size !in 2..64) return null
                    expected = size * size * size * 3
                }
                "LUT_1D_SIZE" -> return null
                "DOMAIN_MIN", "DOMAIN_MAX" -> continue
                else -> {
                    if (size == 0 || parts.size != 3) return null
                    for (part in parts) {
                        val value = part.toFloatOrNull() ?: return null
                        if (!value.isFinite()) return null
                        values.add(value)
                    }
                }
            }
        }
        if (size == 0 || values.size != expected) return null
        return LutTable(size, values.toFloatArray())
    }

    private fun buildLutEffect(
        file: File,
    ): Pair<RenderEffect, Bitmap>? {
        val table = parseCube(file) ?: return null
        val size = table.size
        val width = size * size
        val height = size
        val pixels = IntArray(width * height)
        val values = table.values
        for (blue in 0 until size) {
            for (green in 0 until size) {
                for (red in 0 until size) {
                    val index = ((blue * size + green) * size + red) * 3
                    val r = (values[index].coerceIn(0f, 1f) * 255f + 0.5f).toInt()
                    val g = (values[index + 1].coerceIn(0f, 1f) * 255f + 0.5f).toInt()
                    val b = (values[index + 2].coerceIn(0f, 1f) * 255f + 0.5f).toInt()
                    pixels[green * width + blue * size + red] =
                        (0xFF shl 24) or (r shl 16) or (g shl 8) or b
                }
            }
        }
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        bitmap.setPixels(pixels, 0, width, 0, 0, width, height)
        val shader = RuntimeShader(LUT_SHADER)
        shader.setFloatUniform("lutSize", size.toFloat())
        shader.setFloatUniform("atlasWidth", width.toFloat())
        shader.setFloatUniform("atlasHeight", height.toFloat())
        shader.setInputShader(
            "lut",
            BitmapShader(bitmap, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP),
        )
        val effect = RenderEffect.createRuntimeShaderEffect(shader, "content")
        return Pair(effect, bitmap)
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
        index: Int,
        uri: String,
        preferSoftware: Boolean,
        visible: Boolean,
        preloadOnly: Boolean,
        startPositionMs: Int,
        headers: Map<String, String>,
        mimeType: String?,
    ) {
        if (disposed || index !in players.indices) return
        preparedRequests[index] = PrepareRequest(
            uri = uri,
            visible = visible,
            preloadOnly = preloadOnly,
            startPositionMs = startPositionMs,
            headers = headers,
            mimeType = mimeType,
        )
        softwareRetryUsed[index] = false
        startPrepare(index, preferSoftware)
    }

    private fun startPrepare(index: Int, preferSoftware: Boolean) {
        if (disposed || index !in players.indices) return
        val request = preparedRequests[index] ?: return
        val uri = request.uri
        val visible = request.visible
        val preloadOnly = request.preloadOnly
        val startPositionMs = request.startPositionMs
        val headers = request.headers
        val mimeType = request.mimeType
        usingSoftware[index] = preferSoftware
        val previous = players[index]
        players[index] = null
        previous?.release()
        ready[index] = false
        videoAspect[index] = 0f
        views[index].setTransform(null)
        views[index].visibility = View.VISIBLE
        views[index].alpha = if (visible) 1f else 0.001f
        prepareStart[index] = System.currentTimeMillis()
        Log.i(
            "NativeCrossfade",
            "prepare index=$index startPositionMs=$startPositionMs " +
                "software=$preferSoftware",
        )

        val renderers = DefaultRenderersFactory(stage.context)
            .setEnableDecoderFallback(true)
        if (preferSoftware) {
            renderers.setMediaCodecSelector(MediaCodecSelector.PREFER_SOFTWARE)
        }
        val builder = ExoPlayer.Builder(stage.context)
            .setRenderersFactory(renderers)
        if (headers.isNotEmpty()) {
            val httpFactory = DefaultHttpDataSource.Factory()
                .setDefaultRequestProperties(headers)
            builder.setMediaSourceFactory(
                DefaultMediaSourceFactory(httpFactory),
            )
        }
        val player = builder.build()
        players[index] = player
        player.setVideoTextureView(views[index])
        player.repeatMode = Player.REPEAT_MODE_ONE
        player.volume = if (visible) 1f else 0f
        player.addListener(object : Player.Listener {
            override fun onVideoSizeChanged(videoSize: VideoSize) {
                if (disposed || players[index] !== player) return
                if (videoSize.width <= 0 || videoSize.height <= 0) return
                var aspect = videoSize.width * videoSize.pixelWidthHeightRatio /
                    videoSize.height
                val rotation = videoSize.unappliedRotationDegrees
                if (rotation == 90 || rotation == 270) aspect = 1f / aspect
                videoAspect[index] = aspect
                applyAspect(index)
            }

            override fun onRenderedFirstFrame() {
                if (disposed || players[index] !== player || ready[index]) return
                if (preloadOnly) {
                    player.pause()
                    player.seekTo(0)
                }
                ready[index] = true
                preloadMs[index] = System.currentTimeMillis() - prepareStart[index]
                Log.i(
                    "NativeCrossfade",
                    "ready index=$index preloadMs=${preloadMs[index]} " +
                        "durationMs=${player.duration}",
                )
                channel.invokeMethod(
                    "ready",
                    mapOf(
                        "index" to index,
                        "preloadMs" to preloadMs[index],
                        "durationMs" to player.duration,
                    ),
                )
            }

            override fun onPlayerError(error: PlaybackException) {
                if (disposed || players[index] !== player) return
                Log.e(
                    "NativeCrossfade",
                    "error index=$index ${error.errorCodeName}",
                    error,
                )
                val retryable = error.errorCode ==
                    PlaybackException.ERROR_CODE_DECODING_FAILED ||
                    error.errorCode ==
                    PlaybackException.ERROR_CODE_DECODER_INIT_FAILED ||
                    error.errorCode ==
                    PlaybackException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED ||
                    error.errorCode ==
                    PlaybackException.ERROR_CODE_DECODING_FORMAT_EXCEEDS_CAPABILITIES
                val request = preparedRequests[index]
                if (retryable &&
                    !softwareRetryUsed[index] &&
                    !usingSoftware[index] &&
                    request != null
                ) {
                    softwareRetryUsed[index] = true
                    val position = try {
                        player.currentPosition.toInt()
                    } catch (_: Exception) {
                        request.startPositionMs
                    }
                    val restart = if (position > 0) {
                        position
                    } else {
                        request.startPositionMs
                    }
                    Log.w(
                        "NativeCrossfade",
                        "retrying index=$index with software decoder",
                    )
                    preparedRequests[index] = request.copy(
                        startPositionMs = restart,
                    )
                    startPrepare(index, true)
                    return
                }
                channel.invokeMethod(
                    "error",
                    mapOf(
                        "index" to index,
                        "message" to error.errorCodeName,
                    ),
                )
            }
        })

        val item = when {
            uri.startsWith("content://") ||
                uri.startsWith("file://") ||
                uri.startsWith("http://") ||
                uri.startsWith("https://") ||
                uri.startsWith("rtsp://") -> Uri.parse(uri)
            else -> Uri.fromFile(File(uri))
        }
        val itemBuilder = MediaItem.Builder().setUri(item)
        if (!mimeType.isNullOrEmpty()) itemBuilder.setMimeType(mimeType)
        player.setMediaItem(itemBuilder.build())
        player.prepare()
        if (startPositionMs > 0) player.seekTo(startPositionMs.toLong())
        player.playWhenReady = true
    }

    private fun applyAspect(index: Int) {
        val view = views[index]
        val width = view.width.toFloat()
        val height = view.height.toFloat()
        val aspect = videoAspect[index]
        if (width <= 0f || height <= 0f || aspect <= 0f) {
            view.setTransform(null)
            return
        }
        val viewAspect = width / height
        val matrix = Matrix()
        if (aspect > viewAspect) {
            matrix.setScale(1f, viewAspect / aspect, width / 2f, height / 2f)
        } else {
            matrix.setScale(aspect / viewAspect, 1f, width / 2f, height / 2f)
        }
        view.setTransform(matrix)
    }

    private fun crossfade(to: Int, durationMs: Int) {
        if (disposed || to !in views.indices) return
        val outgoing = 1 - to
        val incomingView = views[to]
        val outgoingView = views[outgoing]
        players[to]?.play()
        volumeAnimator?.cancel()
        volumeAnimator = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = durationMs.coerceAtLeast(0).toLong()
            addUpdateListener { animator ->
                val value = animator.animatedValue as Float
                players[to]?.volume = value
                players[outgoing]?.volume = 1f - value
            }
            start()
        }
        Log.i(
            "NativeCrossfade",
            "audio ramp durationMs=$durationMs",
        )
        fadeStart = System.currentTimeMillis()
        incomingView.alpha = 0.001f
        incomingView.animate()
            .alpha(1f)
            .setDuration(durationMs.coerceAtLeast(0).toLong())
            .withEndAction {
                if (disposed) return@withEndAction
                outgoingView.alpha = 0f
                players[outgoing]?.stop()
                val metrics = metricsmap(to)
                channel.invokeMethod("metrics", metrics)
                Log.i("NativeCrossfade", "metrics $metrics")
            }
            .start()
    }

    private fun cut(to: Int) {
        if (disposed || to !in views.indices) return
        val outgoing = 1 - to
        views[to].alpha = 1f
        views[outgoing].alpha = 0f
        players[to]?.volume = 1f
        players[outgoing]?.volume = 0f
        players[outgoing]?.stop()
        val metrics = metricsmap(to)
        channel.invokeMethod("metrics", metrics)
        Log.i("NativeCrossfade", "cut $metrics")
    }

    private fun metricsmap(to: Int): Map<String, Any?> {
        val fadeMs = if (fadeStart == 0L) 0L else System.currentTimeMillis() - fadeStart
        val countersA = players[0]?.videoDecoderCounters
        val countersB = players[1]?.videoDecoderCounters
        return mapOf(
            "to" to to,
            "fadeMs" to fadeMs,
            "preloadA" to preloadMs[0],
            "preloadB" to preloadMs[1],
            "dropsA" to (countersA?.droppedBufferCount ?: -1),
            "dropsB" to (countersB?.droppedBufferCount ?: -1),
            "framesA" to (countersA?.renderedOutputBufferCount ?: -1),
            "framesB" to (countersB?.renderedOutputBufferCount ?: -1),
        )
    }

    override fun dispose() {
        if (disposed) return
        disposed = true
        handler.removeCallbacks(positionRunnable)
        volumeAnimator?.cancel()
        volumeAnimator = null
        channel.setMethodCallHandler(null)
        for (index in players.indices) {
            players[index]?.release()
            players[index] = null
        }
        lutBitmap?.recycle()
        lutBitmap = null
        lutEffect = null
        stage.removeAllViews()
    }

    companion object {
        private val LUT_SHADER = """
            uniform shader content;
            uniform shader lut;
            uniform float lutSize;
            uniform float atlasWidth;
            uniform float atlasHeight;

            half3 sampleLut(float red, float green, float blue) {
                float x = blue * lutSize + red + 0.5;
                float y = green + 0.5;
                return half3(lut.eval(float2(x, y)).rgb);
            }

            half4 main(float2 coord) {
                half4 src = content.eval(coord);
                float red = clamp(float(src.r), 0.0, 1.0);
                float green = clamp(float(src.g), 0.0, 1.0);
                float blue = clamp(float(src.b), 0.0, 1.0);
                float maxIndex = lutSize - 1.0;
                float pr = red * maxIndex;
                float pg = green * maxIndex;
                float pb = blue * maxIndex;
                float r0 = floor(pr);
                float g0 = floor(pg);
                float b0 = floor(pb);
                float r1 = min(r0 + 1.0, maxIndex);
                float g1 = min(g0 + 1.0, maxIndex);
                float b1 = min(b0 + 1.0, maxIndex);
                half fr = half(pr - r0);
                half fg = half(pg - g0);
                half fb = half(pb - b0);
                half3 c000 = sampleLut(r0, g0, b0);
                half3 c100 = sampleLut(r1, g0, b0);
                half3 c010 = sampleLut(r0, g1, b0);
                half3 c110 = sampleLut(r1, g1, b0);
                half3 c001 = sampleLut(r0, g0, b1);
                half3 c101 = sampleLut(r1, g0, b1);
                half3 c011 = sampleLut(r0, g1, b1);
                half3 c111 = sampleLut(r1, g1, b1);
                half3 x00 = mix(c000, c100, fr);
                half3 x10 = mix(c010, c110, fr);
                half3 x01 = mix(c001, c101, fr);
                half3 x11 = mix(c011, c111, fr);
                half3 y0 = mix(x00, x10, fg);
                half3 y1 = mix(x01, x11, fg);
                half3 rgb = mix(y0, y1, fb);
                return half4(rgb, src.a);
            }
        """.trimIndent()
    }
}
