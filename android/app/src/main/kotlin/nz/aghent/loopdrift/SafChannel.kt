package nz.aghent.loopdrift

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class SafChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(
        messenger,
        "nz.aghent.loopdrift/saf",
    )
    private var pendingPick: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "pickTree" -> pickTree(result)
                "listTree" -> listTree(call, result)
                else -> result.notImplemented()
            }
        }
    }

    private fun pickTree(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error(
                "already_picking",
                "A folder picker is already open",
                null,
            )
            return
        }
        pendingPick = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
            )
        }
        try {
            activity.startActivityForResult(intent, REQUEST_TREE)
        } catch (error: Exception) {
            pendingPick = null
            result.error("picker_failed", error.message, null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != REQUEST_TREE) return
        val result = pendingPick ?: return
        pendingPick = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            activity.contentResolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION,
            )
        } catch (_: SecurityException) {
        }
        val treeDocId = DocumentsContract.getTreeDocumentId(uri)
        result.success(
            mapOf(
                "uri" to uri.toString(),
                "name" to treeName(uri, treeDocId),
            ),
        )
    }

    private fun treeName(treeUri: Uri, treeDocId: String): String {
        val docUri = DocumentsContract.buildDocumentUriUsingTree(
            treeUri,
            treeDocId,
        )
        try {
            activity.contentResolver.query(
                docUri,
                arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val value = cursor.getString(0)
                    if (!value.isNullOrEmpty()) return value
                }
            }
        } catch (_: Exception) {
        }
        val raw = treeUri.lastPathSegment ?: return "Shared folder"
        return raw.substringAfterLast(':')
            .substringAfterLast('/')
            .ifEmpty { "Shared folder" }
    }

    private fun listTree(call: MethodCall, result: MethodChannel.Result) {
        val treeUriText = call.argument<String>("treeUri")
        if (treeUriText == null) {
            result.error("bad_args", "treeUri is required", null)
            return
        }
        val extensions = stringList(call, "videoExtensions")
        val systemDirectories = stringList(call, "systemDirectories")
        Thread {
            try {
                val rows = walkTree(
                    Uri.parse(treeUriText),
                    extensions,
                    systemDirectories,
                )
                activity.runOnUiThread { result.success(rows) }
            } catch (error: Exception) {
                activity.runOnUiThread {
                    result.error("saf_scan_failed", error.message, null)
                }
            }
        }.start()
    }

    private fun stringList(call: MethodCall, name: String): Set<String> {
        val raw = call.argument<List<*>>(name) ?: return emptySet()
        return raw.mapNotNull { it as? String }
            .map { it.lowercase(Locale.ROOT) }
            .toSet()
    }

    private fun walkTree(
        treeUri: Uri,
        extensions: Set<String>,
        systemDirectories: Set<String>,
    ): List<Map<String, Any?>> {
        val resolver = activity.contentResolver
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
        val rows = mutableListOf<Map<String, Any?>>()
        val stack = ArrayDeque<Pair<String, String>>()
        stack.add(
            Pair(
                DocumentsContract.getTreeDocumentId(treeUri),
                "",
            ),
        )
        while (stack.isNotEmpty()) {
            val (documentId, parentPath) = stack.removeLast()
            val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
                treeUri,
                documentId,
            )
            val cursor = try {
                resolver.query(childrenUri, projection, null, null, null)
            } catch (_: Exception) {
                null
            } ?: continue
            cursor.use {
                val idIndex = it.getColumnIndex(
                    DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                )
                val nameIndex = it.getColumnIndex(
                    DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                )
                val mimeIndex = it.getColumnIndex(
                    DocumentsContract.Document.COLUMN_MIME_TYPE,
                )
                val sizeIndex = it.getColumnIndex(
                    DocumentsContract.Document.COLUMN_SIZE,
                )
                val modifiedIndex = it.getColumnIndex(
                    DocumentsContract.Document.COLUMN_LAST_MODIFIED,
                )
                while (it.moveToNext()) {
                    val childId = if (idIndex >= 0) it.getString(idIndex) else null
                    val name = if (nameIndex >= 0) it.getString(nameIndex) else null
                    if (childId == null || name == null) continue
                    val mimeType = if (mimeIndex >= 0) it.getString(mimeIndex) else null
                    val relative = if (parentPath.isEmpty()) {
                        name
                    } else {
                        "$parentPath/$name"
                    }
                    if (mimeType == DocumentsContract.Document.MIME_TYPE_DIR) {
                        if (shouldSkipDirectory(name, systemDirectories)) continue
                        stack.add(Pair(childId, relative))
                        continue
                    }
                    if (!isVideoName(name, extensions)) continue
                    val size = if (sizeIndex >= 0 && !it.isNull(sizeIndex)) {
                        it.getLong(sizeIndex)
                    } else {
                        0L
                    }
                    val modified = if (modifiedIndex >= 0 && !it.isNull(modifiedIndex)) {
                        it.getLong(modifiedIndex)
                    } else {
                        0L
                    }
                    rows.add(
                        mapOf(
                            "uri" to DocumentsContract.buildDocumentUriUsingTree(
                                treeUri,
                                childId,
                            ).toString(),
                            "name" to name,
                            "relativePath" to relative,
                            "parentPath" to parentPath,
                            "sizeBytes" to size,
                            "mtimeMs" to modified,
                            "mimeType" to mimeType,
                        ),
                    )
                }
            }
        }
        return rows
    }

    private fun shouldSkipDirectory(
        name: String,
        systemDirectories: Set<String>,
    ): Boolean {
        if (name.startsWith(".")) return true
        return systemDirectories.contains(name.lowercase(Locale.ROOT))
    }

    private fun isVideoName(name: String, extensions: Set<String>): Boolean {
        val lower = name.lowercase(Locale.ROOT)
        if (lower.startsWith("._")) return false
        val dot = lower.lastIndexOf('.')
        if (dot < 0 || dot == lower.length - 1) return false
        return extensions.contains(lower.substring(dot + 1))
    }

    companion object {
        private const val REQUEST_TREE = 7002
    }
}
