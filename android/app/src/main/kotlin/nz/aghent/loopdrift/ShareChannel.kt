package nz.aghent.loopdrift

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.OpenableColumns
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class ShareChannel(
    context: Context,
    messenger: BinaryMessenger,
) {
    private val appContext = context.applicationContext
    private val channel = MethodChannel(
        messenger,
        "nz.aghent.loopdrift/share",
    )
    private var pending: Map<String, Any?>? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "takePending" -> {
                    val value = pending
                    pending = null
                    result.success(value)
                }
                else -> result.notImplemented()
            }
        }
    }

    fun handleIntent(intent: Intent?, notify: Boolean) {
        if (intent == null || intent.action != Intent.ACTION_SEND) return
        val mimeType = intent.type
            ?: intent.clipData?.description?.getMimeType(0)
        if (mimeType == null || !mimeType.startsWith("video/")) return
        val uri = shareUri(intent) ?: return
        val media = describe(uri, mimeType)
        pending = media
        if (notify) channel.invokeMethod("sharedMedia", media)
    }

    private fun shareUri(intent: Intent): Uri? {
        val clipData = intent.clipData
        if (clipData != null && clipData.itemCount > 0) {
            clipData.getItemAt(0).uri?.let { return it }
        }
        intent.data?.let { return it }
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }
    }

    private fun describe(uri: Uri, mimeType: String): Map<String, Any?> {
        var name = uri.lastPathSegment ?: "Shared video"
        var size = 0L
        var duration = 0L
        try {
            appContext.contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val nameIndex = cursor.getColumnIndex(
                        OpenableColumns.DISPLAY_NAME,
                    )
                    val sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE)
                    if (nameIndex >= 0 && !cursor.isNull(nameIndex)) {
                        name = cursor.getString(nameIndex) ?: name
                    }
                    if (sizeIndex >= 0 && !cursor.isNull(sizeIndex)) {
                        size = cursor.getLong(sizeIndex)
                    }
                }
            }
        } catch (_: Exception) {
        }
        try {
            appContext.contentResolver.query(
                uri,
                arrayOf(MediaStore.Video.Media.DURATION),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val index = cursor.getColumnIndex(
                        MediaStore.Video.Media.DURATION,
                    )
                    if (index >= 0 && !cursor.isNull(index)) {
                        duration = cursor.getLong(index)
                    }
                }
            }
        } catch (_: Exception) {
        }
        return mapOf(
            "uri" to uri.toString(),
            "name" to name,
            "mimeType" to mimeType,
            "sizeBytes" to size,
            "durationMs" to duration,
        )
    }
}
