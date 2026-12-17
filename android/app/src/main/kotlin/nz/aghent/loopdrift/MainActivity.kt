package nz.aghent.loopdrift

import android.Manifest
import android.content.ContentUris
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformViewsController

class MainActivity : FlutterActivity() {
    private val channelName = "nz.aghent.loopdrift/media_store"
    private val probeChannelName = "nz.aghent.loopdrift/video_probe"
    private var pendingPermissionResult: MethodChannel.Result? = null
    private lateinit var shareChannel: ShareChannel
    private lateinit var safChannel: SafChannel

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "loopdrift/crossfade",
            NativeCrossfadeFactory(flutterEngine.dartExecutor.binaryMessenger),
        )
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "loopdrift/hdr",
            HdrPlayerFactory(flutterEngine.dartExecutor.binaryMessenger),
        )
        SecretStoreChannel(
            this,
            flutterEngine.dartExecutor.binaryMessenger,
        )
        shareChannel = ShareChannel(
            this,
            flutterEngine.dartExecutor.binaryMessenger,
        )
        shareChannel.handleIntent(intent, notify = false)
        safChannel = SafChannel(
            this,
            flutterEngine.dartExecutor.binaryMessenger,
        )
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasPermission" -> result.success(hasMediaPermission())
                    "requestPermission" -> requestMediaPermission(result)
                    "listVideos" -> listVideos(result)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, probeChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "probe") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val uri = call.argument<String>("uri")
                if (uri == null) {
                    result.error("bad_args", "uri is required", null)
                    return@setMethodCallHandler
                }
                Thread {
                    try {
                        val probe = probeVideo(uri)
                        runOnUiThread { result.success(probe) }
                    } catch (error: Exception) {
                        runOnUiThread {
                            result.error("probe_failed", error.message, null)
                        }
                    }
                }.start()
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (::shareChannel.isInitialized) {
            shareChannel.handleIntent(intent, notify = true)
        }
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ) {
        super.onActivityResult(requestCode, resultCode, data)
        if (::safChannel.isInitialized) {
            safChannel.onActivityResult(requestCode, resultCode, data)
        }
    }

    private fun probeVideo(uri: String): Map<String, Any?> {
        val extractor = MediaExtractor()
        try {
            if (uri.startsWith("content://")) {
                extractor.setDataSource(this, Uri.parse(uri), null)
            } else {
                extractor.setDataSource(uri)
            }
            var videoFormat: MediaFormat? = null
            for (index in 0 until extractor.trackCount) {
                val format = extractor.getTrackFormat(index)
                val mime = format.getString(MediaFormat.KEY_MIME) ?: continue
                if (mime.startsWith("video/")) {
                    videoFormat = format
                    break
                }
            }
            val format = videoFormat
                ?: throw IllegalArgumentException("No video track")
            val colorTransfer = if (format.containsKey("color-transfer")) {
                format.getInteger("color-transfer")
            } else {
                null
            }
            val colorStandard = if (format.containsKey("color-standard")) {
                format.getInteger("color-standard")
            } else {
                null
            }
            val transfer = when (colorTransfer) {
                6 -> "pq"
                7 -> "hlg"
                3 -> "sdr"
                else -> "other"
            }
            val primaries = when (colorStandard) {
                6 -> "bt2020"
                1 -> "bt709"
                else -> "other"
            }
            return mapOf(
                "isHdr" to (transfer == "pq" || transfer == "hlg"),
                "transfer" to transfer,
                "primaries" to primaries,
                "bitDepth" to if (format.containsKey("bit-depth")) {
                    format.getInteger("bit-depth")
                } else {
                    null
                },
                "width" to format.getInteger(MediaFormat.KEY_WIDTH),
                "height" to format.getInteger(MediaFormat.KEY_HEIGHT),
                "frameRate" to if (format.containsKey(MediaFormat.KEY_FRAME_RATE)) {
                    format.getInteger(MediaFormat.KEY_FRAME_RATE).toDouble()
                } else {
                    null
                },
                "codec" to format.getString(MediaFormat.KEY_MIME),
            )
        } finally {
            extractor.release()
        }
    }

    private fun mediaPermission(): String {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_VIDEO
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }
    }

    private fun hasMediaPermission(): Boolean {
        return checkSelfPermission(mediaPermission()) == PackageManager.PERMISSION_GRANTED
    }

    private fun requestMediaPermission(result: MethodChannel.Result) {
        if (hasMediaPermission()) {
            result.success(true)
            return
        }
        if (pendingPermissionResult != null) {
            result.error("already_requesting", "A permission request is already running", null)
            return
        }
        pendingPermissionResult = result
        requestPermissions(arrayOf(mediaPermission()), 7001)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 7001) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun listVideos(result: MethodChannel.Result) {
        if (!hasMediaPermission()) {
            result.error("permission_denied", "Media permission is not granted", null)
            return
        }
        Thread {
            try {
                val videos = queryVideos()
                runOnUiThread { result.success(videos) }
            } catch (error: Exception) {
                runOnUiThread { result.error("query_failed", error.message, null) }
            }
        }.start()
    }

    @Suppress("DEPRECATION")
    private fun queryVideos(): List<Map<String, Any?>> {
        val videos = mutableListOf<Map<String, Any?>>()
        val projection = arrayOf(
            MediaStore.Video.Media._ID,
            MediaStore.Video.Media.DISPLAY_NAME,
            MediaStore.Video.Media.RELATIVE_PATH,
            MediaStore.Video.Media.DURATION,
            MediaStore.Video.Media.SIZE,
            MediaStore.Video.Media.DATE_MODIFIED,
            MediaStore.Video.Media.WIDTH,
            MediaStore.Video.Media.HEIGHT,
            MediaStore.Video.Media.MIME_TYPE,
            MediaStore.Video.Media.DATA,
        )
        val volumes = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.getExternalVolumeNames(this)
        } else {
            setOf("external")
        }
        for (volume in volumes) {
            val collection = MediaStore.Video.Media.getContentUri(volume)
            contentResolver.query(
                collection,
                projection,
                null,
                null,
                "${MediaStore.Video.Media.DATE_MODIFIED} DESC",
            )?.use { cursor ->
                val idIndex = cursor.getColumnIndexOrThrow(MediaStore.Video.Media._ID)
                val nameIndex = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DISPLAY_NAME)
                val pathIndex = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.RELATIVE_PATH)
                val durationIndex = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DURATION)
                val sizeIndex = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.SIZE)
                val modifiedIndex = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DATE_MODIFIED)
                val widthIndex = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.WIDTH)
                val heightIndex = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.HEIGHT)
                val mimeIndex = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.MIME_TYPE)
                val dataIndex = cursor.getColumnIndexOrThrow(MediaStore.Video.Media.DATA)

                while (cursor.moveToNext()) {
                    val id = cursor.getLong(idIndex)
                    val relativePath = cursor.getString(pathIndex) ?: ""
                    val name = cursor.getString(nameIndex) ?: ""
                    videos.add(
                        mapOf(
                            "id" to id,
                            "volumeName" to volume,
                            "uri" to ContentUris.withAppendedId(collection, id).toString(),
                            "name" to name,
                            "relativePath" to relativePath,
                            "durationMs" to cursor.getLong(durationIndex),
                            "sizeBytes" to cursor.getLong(sizeIndex),
                            "dateModifiedMs" to cursor.getLong(modifiedIndex) * 1000,
                            "width" to cursor.getInt(widthIndex),
                            "height" to cursor.getInt(heightIndex),
                            "mimeType" to cursor.getString(mimeIndex),
                            "dataPath" to cursor.getString(dataIndex),
                        ),
                    )
                }
            }
        }
        return videos.sortedByDescending { (it["dateModifiedMs"] as? Long) ?: 0L }
    }

}
