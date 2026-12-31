package com.robertobarros.chumbo

import android.content.ClipData
import android.content.Intent
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Some vendors cap apps at 60 Hz unless they ask for the fastest mode.
        refreshRate(Float.MAX_VALUE)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "chumbo/screen").setMethodCallHandler { call, result ->
            when (call.method) {
                "steady" -> refreshRate(60.5f)
                "edges" -> keepEdges(call.arguments == true)
                "share" -> share(call.argument("text")!!, call.argument("picture"), call.argument("wide") ?: 0)
                "leaf" -> LeafWidget.tell(this, call.argument("day") ?: -1, call.argument("steps") ?: 0)
                "nail" -> return@setMethodCallHandler result.success(LeafWidget.nail(this))
                "hang" -> LeafWidget.hang(this)
                else -> return@setMethodCallHandler result.notImplemented()
            }
            result.success(null)
        }
    }

    /**
     * Hands a few lines of text to whichever app they choose, and the picture they go under:
     * its [dots], four bytes each and so many to a row as it is [wide].
     */
    private fun share(text: String, dots: ByteArray?, wide: Int) {
        val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        if (dots == null || wide <= 0) return startActivity(Intent.createChooser(send, null))
        thread {
            // With no room left on the phone, or in its memory, the words still go.
            val at = try {
                BillProvider.put(this, dots, wide)
            } catch (e: IOException) {
                null
            } catch (e: OutOfMemoryError) {
                null
            }
            runOnUiThread {
                if (at != null) {
                    send.setType(BillProvider.TYPE).putExtra(Intent.EXTRA_STREAM, at).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    // The list of apps shows it too, and it only reads what is on the clip.
                    send.clipData = ClipData.newRawUri(null, at)
                }
                if (!isFinishing) startActivity(Intent.createChooser(send, null).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
            }
        }
    }

    /** Whether swipes that start at the sides belong to the game or to the "back" gesture. */
    private fun keepEdges(ours: Boolean) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        val all = window.decorView
        all.systemGestureExclusionRects = if (ours) listOf(Rect(0, 0, all.width, all.height)) else emptyList()
    }

    /** Asks for the fastest mode of the current resolution up to [limit] Hz. */
    private fun refreshRate(limit: Float) {
        @Suppress("DEPRECATION")
        val screen = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display else windowManager.defaultDisplay) ?: return
        val now = screen.mode
        val best = screen.supportedModes
            .filter { it.physicalWidth == now.physicalWidth && it.physicalHeight == now.physicalHeight && it.refreshRate <= limit }
            .maxByOrNull { it.refreshRate } ?: return
        window.attributes = window.attributes.apply { preferredDisplayModeId = best.modeId }
    }
}
