package com.robertobarros.chumbo

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.MatrixCursor
import android.graphics.Bitmap
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.nio.ByteBuffer

/**
 * Lends one picture, the bill of a leaf, to the app that people chose to send it with. There is
 * nothing else to be read here, and nothing at all to be written: whoever was not handed the
 * address by them has no way in.
 */
class BillProvider : ContentProvider() {
    override fun onCreate() = true

    override fun getType(uri: Uri) = TYPE

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        val bill = file(context!!)
        if (mode != "r" || !bill.exists()) throw FileNotFoundException()
        return ParcelFileDescriptor.open(bill, ParcelFileDescriptor.MODE_READ_ONLY)
    }

    /** Whoever receives it asks how it is called and how long it is. */
    override fun query(uri: Uri, projection: Array<out String>?, selection: String?, selectionArgs: Array<out String>?, sortOrder: String?): Cursor {
        val asked = projection ?: arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE)
        return MatrixCursor(asked, 1).apply {
            addRow(asked.map {
                when (it) {
                    OpenableColumns.DISPLAY_NAME -> uri.lastPathSegment
                    OpenableColumns.SIZE -> file(context!!).length()
                    else -> null
                }
            })
        }
    }

    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun update(uri: Uri, values: ContentValues?, selection: String?, selectionArgs: Array<out String>?) = 0
    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?) = 0

    companion object {
        const val TYPE = "image/jpeg"

        /** Always the same file: the last one that was sent. */
        fun file(context: Context) = File(context.cacheDir, "conta.jpg")

        /**
         * Under a new address every time, or some apps would send what they still remember of the
         * last one. It takes the place of the last one only once it is whole: somebody may still be
         * reading that.
         */
        fun put(context: Context, dots: ByteArray, wide: Int): Uri {
            val picture = Bitmap.createBitmap(wide, dots.size / 4 / wide, Bitmap.Config.ARGB_8888)
            picture.copyPixelsFromBuffer(ByteBuffer.wrap(dots))
            val fresh = File(context.cacheDir, "conta.nova")
            val whole = fresh.outputStream().use { picture.compress(Bitmap.CompressFormat.JPEG, 92, it) }
            picture.recycle()
            if (!whole || !fresh.renameTo(file(context))) throw IOException("no room for the picture")
            return Uri.parse("content://${context.packageName}.conta/chumbo-${System.currentTimeMillis()}.jpg")
        }
    }
}
