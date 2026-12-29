package com.dmj.cvthread.cv_thread

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.time.Duration
import java.time.Instant

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var pendingBytes: ByteArray? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Flutter draws its own app bars, so the native title bar stays hidden.
        actionBar?.hide()
        // Lets the blink finish before the system splash disappears (Android 12+).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { view ->
                val start = view.iconAnimationStart
                val length = view.iconAnimationDuration
                val left = if (start != null && length != null) {
                    length.minus(Duration.between(start, Instant.now())).toMillis().coerceIn(0L, 1000L)
                } else {
                    0L
                }
                view.postDelayed({ view.remove() }, left)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cv_thread/files")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "save" -> {
                        if (pending != null) {
                            result.error("busy", "A save is already open", null)
                        } else {
                            pending = result
                            pendingBytes = call.argument<ByteArray>("bytes")
                            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
                                .addCategory(Intent.CATEGORY_OPENABLE)
                                .setType(call.argument<String>("mime"))
                                .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                            startActivityForResult(intent, SAVE_REQUEST)
                        }
                    }
                    "open" -> {
                        val intent = Intent(Intent.ACTION_VIEW)
                            .setDataAndType(
                                Uri.parse(call.argument<String>("uri")),
                                call.argument<String>("mime"),
                            )
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        try {
                            startActivity(intent)
                            result.success(true)
                        } catch (e: ActivityNotFoundException) {
                            result.success(false)
                        } catch (e: SecurityException) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE_REQUEST) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pending ?: return
        val bytes = pendingBytes
        pending = null
        pendingBytes = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null || bytes == null) {
            result.success(null)
            return
        }
        try {
            contentResolver.openOutputStream(uri)!!.use { it.write(bytes) }
            try {
                // Keeps the file openable from a notification after a restart.
                contentResolver.takePersistableUriPermission(
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION,
                )
            } catch (_: SecurityException) {
            }
            result.success(uri.toString())
        } catch (e: Exception) {
            result.error("write_failed", e.message, null)
        }
    }

    private companion object {
        const val SAVE_REQUEST = 4201
    }
}
