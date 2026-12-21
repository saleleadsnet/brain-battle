package com.inodes.brainbattle

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Saves result-card images to Pictures/Brain Battle (Phase 2).
        // Android 10+ only: MediaStore needs no storage permission there.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.inodes.brainbattle/gallery")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canSave" -> result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q)
                    "savePng" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val name = call.argument<String>("name") ?: "brain-battle.png"
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q || bytes == null) {
                            result.success(null)
                        } else {
                            try {
                                result.success(savePng(bytes, name))
                            } catch (e: Exception) {
                                result.error("save_failed", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun savePng(bytes: ByteArray, name: String): String? {
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, name)
            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
            put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/Brain Battle")
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val resolver = contentResolver
        val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: return null
        try {
            resolver.openOutputStream(uri)?.use { it.write(bytes) } ?: throw IllegalStateException("No output stream")
            values.clear()
            values.put(MediaStore.Images.Media.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
        return uri.toString()
    }
}
