package com.robertobarros.chumbo

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.os.Build
import java.util.Calendar
import java.util.GregorianCalendar
import java.util.Random
import java.util.TimeZone
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/**
 * The block of the calendar, printed on the same paper and in the same type as in the game, where
 * it is `lib/ui/leaf.dart`: whatever changes there changes here. [today] is counted from the first
 * of 2000; torn, two people have beaten so many [steps] of it.
 */
class Leaf(context: Context, private val today: Int, private val steps: Int?) {
    private val paper = context.assets.open("flutter_assets/assets/img/leaf_pad.webp").use { BitmapFactory.decodeStream(it) }
    private val type = Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
        typeface = Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/Bitter-Variable.ttf")
        textAlign = Paint.Align.CENTER
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) fontVariationSettings = "'wght' 900" else isFakeBoldText = true
    }

    private val shown = if (steps == null) today else today + 1
    private val date = GregorianCalendar(TimeZone.getTimeZone("UTC")).apply { timeInMillis = EPOCH + shown * DAY }
    private val day = date.get(Calendar.DAY_OF_MONTH)
    private val month = date.get(Calendar.MONTH)
    private val week = WEEK[date.get(Calendar.DAY_OF_WEEK) - 1]

    val spoken = "${if (steps == null) "Folha de hoje" else "Amanhã tem outra"}: ${week.lowercase()}, $day de ${MONTHS[month]}"

    fun print(wide: Int): Bitmap {
        val w = wide.toFloat()
        val all = Bitmap.createBitmap(wide, (w * TALL).toInt(), Bitmap.Config.ARGB_8888)
        val c = Canvas(all)
        val r = RectF(.035f * w, .16f * w, .965f * w, .16f * w + .93f * w * 1.2f)
        val u = r.width()
        fun pad(clip: Path? = null) {
            c.save()
            clip?.let { c.clipPath(it) }
            c.drawBitmap(paper, null, RectF(0f, 0f, w, w * TALL), Paint(Paint.FILTER_BITMAP_FLAG))
            c.restore()
        }
        pad()

        val ink = if (date.get(Calendar.DAY_OF_WEEK) == Calendar.SUNDAY || feast()) RED else BLACK
        press(c, r) {
            line(it, "$day", .79f * u, r.centerX(), r.top + .605f * u, .92f * u, ink)
            if (steps != null) return@press line(it, "AMANHÃ", .2f * u, r.centerX(), r.top + 1.035f * u, .86f * u, BLACK)
            val name = MONTHS[month].take(3).uppercase()
            val round = .094f * u
            type.textSize = .215f * u
            val long = type.measureText(name)
            val left = r.centerX() - (long + 2 * round + .07f * u) / 2
            line(it, name, .215f * u, left + long / 2, r.top + 1.035f * u, u, ink)
            moon(it, left + long + .07f * u + round, r.top + 1.035f * u, round, ink)
        }
        val bar = RectF(r.left + .045f * u, r.top + .05f * u, r.left + .955f * u, r.top + .285f * u)
        if (steps == null) {
            press(c, r) { it.drawRoundRect(bar, .022f * u, .022f * u, flat(RED)) }
            line(c, week, .186f * u, r.centerX(), r.top + .1675f * u, .85f * u, BARE)
            curl(c, r, w)
            return all
        }

        // It is not its turn yet; and over it, what the tin keeps of today's.
        c.drawRect(r, Paint().apply { color = 0xFFDDC9A6.toInt(); xfermode = PorterDuffXfermode(PorterDuff.Mode.MULTIPLY) })
        c.drawPath(rip(r, .016f * u, 4), flat(0xB3160A03.toInt()).apply { maskFilter = BlurMaskFilter(.022f * u, BlurMaskFilter.Blur.NORMAL) })
        c.drawPath(rip(r, .016f * u, 4), flat(0xFFFFF7E2.toInt()))
        pad(rip(r, -.006f * u, 5))
        press(c, r) { it.drawRoundRect(bar, .022f * u, .022f * u, flat(RED)) }
        flames(c, RectF(bar.centerX() - bar.width() * .475f, bar.centerY() - bar.height() * .37f, bar.centerX() + bar.width() * .475f, bar.centerY() + bar.height() * .37f), steps)
        // The tin goes over all of them.
        pad(Path().apply { addRect(0f, 0f, w, .17f * w, Path.Direction.CW) })
        return all
    }

    private fun flat(ink: Int) = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = ink }

    /** One line in the fat type of the grocer, with the middle of its capitals on [y]. */
    private fun line(c: Canvas, text: String, size: Float, x: Float, y: Float, wide: Float, ink: Int) {
        type.textSize = size
        type.color = ink
        val long = type.measureText(text)
        if (long > wide) type.textSize = size * wide / long
        val box = Rect().also { type.getTextBounds("0", 0, 1, it) }
        c.drawText(text, x, y - box.exactCenterY(), type)
    }

    /** Ink on cheap paper: there are places where it did not take. */
    private fun press(c: Canvas, area: RectF, draw: (Canvas) -> Unit) {
        c.saveLayer(area, null)
        draw(c)
        c.drawRect(area, WORN)
        c.restore()
    }

    /** The corner that will not lie flat: bent over on top of the leaf, with the shade that it makes. */
    private fun curl(c: Canvas, r: RectF, w: Float) {
        val x = -.095f * w
        val y = -.086f * w
        val mx = r.right + x / 2
        val my = r.bottom + y / 2
        // The bend goes from one side of the paper to the other, square to where the tip went.
        fun three(tx: Float, ty: Float) = Path().apply {
            moveTo(r.right, my + x * x / y / 2)
            lineTo(tx, ty)
            lineTo(mx + y * y / x / 2, r.bottom)
            close()
        }
        fun shade(tx: Float, ty: Float, inks: LongArray, stops: FloatArray) = flat(-1).apply {
            shader = LinearGradient(mx, my, tx, ty, IntArray(inks.size) { inks[it].toInt() }, stops, Shader.TileMode.CLAMP)
        }
        c.drawPath(three(r.right, r.bottom), shade(mx - x / 2, my - y / 2, longArrayOf(0xB3160A03, 0x4D160A03, 0x00160A03), floatArrayOf(0f, .45f, 1f)))
        val flap = three(r.right + x, r.bottom + y)
        c.drawPath(Path(flap).apply { offset(0f, .012f * w) }, flat(0x99120701.toInt()).apply { maskFilter = BlurMaskFilter(.02f * w, BlurMaskFilter.Blur.NORMAL) })
        c.drawPath(flap, flat(0xFFE6D2A8.toInt()))
        // Paper is round where it turns: dark at the bend, then the lamp runs along it.
        c.drawPath(flap, shade(mx + x / 2, my + y / 2, longArrayOf(0x8C3A2008, 0x1A3A2008, 0x8CFFFBEA, 0x26FFFBEA, 0x333A2008), floatArrayOf(0f, .16f, .4f, .7f, 1f)))
        c.drawPath(flap, flat(0xB3FFF8DE.toInt()).apply { style = Paint.Style.STROKE; strokeWidth = .004f * w })
    }

    /** What there is of a leaf above the line where it gives way, just under the red bar. */
    private fun rip(r: RectF, by: Float, seed: Long) = Path().apply {
        val luck = Random(seed)
        val u = r.width()
        var slow = 0f
        moveTo(r.left, r.top)
        for (i in 0..46) {
            slow = slow * .8f + (luck.nextFloat() - .5f) * .014f
            lineTo(r.left + u * i / 46, r.top + (.3f + slow + (luck.nextFloat() - .5f) * .011f) * u + by)
        }
        lineTo(r.right, r.top)
        close()
    }

    /** One for each step of the stairs: cold on those they beat, gold on all of them once they saw the sun. */
    private fun flames(c: Canvas, r: RectF, steps: Int) {
        val h = min(r.height(), r.width() / 8 * 1.2f)
        val dawn = steps >= 8
        for (i in 0 until 8) {
            val last = !dawn && i == steps
            val size = if (last) h * .9f else h
            val flame = Path().apply {
                moveTo(size * .06f, -size)
                cubicTo(size * .11f, -size * .72f, size * .4f, -size * .55f, size * .36f, -size * .22f)
                cubicTo(size * .33f, size * .03f, -size * .33f, size * .03f, -size * .36f, -size * .22f)
                cubicTo(-size * .39f, -size * .46f, -size * .2f, -size * .52f, -size * .17f, -size * .7f)
                cubicTo(-size * .1f, -size * .6f, -size * .06f, -size * .62f, -size * .05f, -size * .58f)
                cubicTo(-size * .1f, -size * .78f, size * .02f, -size * .88f, size * .06f, -size)
                close()
            }
            // Where they stopped there is a draught.
            val foot = r.centerY() + h / 2
            flame.transform(Matrix().apply { setRotate(if (last) 16f else 0f); postTranslate(r.left + (i + .5f) * r.width() / 8 - (if (last) .09f * h else 0f), foot) })
            val fire = when {
                dawn -> intArrayOf(0xFFF59A25.toInt(), 0xFFFFCB4A.toInt(), 0xFFFFF6CF.toInt())
                last -> intArrayOf(0xFF6C98F8.toInt(), 0xFF9FBEFF.toInt(), 0xFFDDE8FF.toInt())
                i < steps -> intArrayOf(0xFFB4CDFF.toInt(), 0xFFE4EDFF.toInt(), 0xFFFFFFFF.toInt())
                else -> null
            }
            c.drawPath(flame, if (fire == null) flat(0xFF570B09.toInt()) else flat(-1).apply { shader = LinearGradient(0f, foot - h, 0f, foot, fire, floatArrayOf(0f, .5f, .9f), Shader.TileMode.CLAMP) })
        }
    }

    /** As it stands at nine in the evening in Brasília. Seen from there it fills from the left. */
    private fun moon(c: Canvas, x: Float, y: Float, r: Float, ink: Int) {
        val t = (shown + .5) / 36525
        fun arc(from: Double, pace: Double) = (from + pace * t) * PI / 180
        val far = arc(297.8501921, 445267.1114034)
        val sun = arc(357.5291092, 35999.0502909)
        val own = arc(134.9633964, 477198.8675055)
        val round = (far * 180 / PI + 6.289 * sin(own) - 2.1 * sin(sun) + 1.274 * sin(2 * far - own) + .658 * sin(2 * far) + .214 * sin(2 * own) + .11 * sin(far)).mod(360.0)
        val side = if (round < 180) -1 else 1
        val edge = cos(round * PI / 180)
        val face = Path()
        for (i in 0..48) {
            val a = ((if (i <= 24) i else 48 - i) / 24.0 - .5) * PI
            val px = x + (side * (if (i <= 24) 1.0 else edge) * cos(a) * r * .88).toFloat()
            val py = y + (sin(a) * r * .88).toFloat()
            if (i == 0) face.moveTo(px, py) else face.lineTo(px, py)
        }
        face.close()
        c.drawCircle(x, y, r, flat(ink))
        c.drawPath(face, flat(0xFFFFF8E2.toInt()))
        c.save()
        c.clipPath(face)
        for ((sx, sy, size) in listOf(Triple(-.3f, -.3f, .27f), Triple(.26f, -.12f, .19f), Triple(-.08f, .36f, .22f), Triple(.44f, .34f, .11f))) {
            c.drawCircle(x + sx * r, y + sy * r, size * r, flat(0xFFD5B989.toInt()))
        }
        c.restore()
    }

    /** The holidays of the whole country, as in `lib/content/rotulos.dart`. */
    private fun feast(): Boolean {
        if (month * 100 + day in FEASTS) return true
        // Easter, by the rule of Meeus.
        val y = date.get(Calendar.YEAR)
        val a = y % 19
        val b = y / 100
        val h = (19 * a + b - b / 4 - (b - (b + 8) / 25 + 1) / 3 + 15) % 30
        val l = (32 + 2 * (b % 4) + 2 * (y % 100 / 4) - h - y % 100 % 4) % 7
        val m = h + l - 7 * ((a + 11 * h + 22 * l) / 451) + 114
        val easter = number(GregorianCalendar(y, m / 31 - 1, m % 31 + 1))
        return easter - shown in intArrayOf(0, 2, 47)
    }

    companion object {
        /** As many widths high as the block is in the game. */
        const val TALL = 1.32f
        private const val DAY = 86_400_000L
        private const val RED = 0xFF961410.toInt()
        private const val BLACK = 0xFF1D110B.toInt()
        private const val BARE = 0xFFFBF0D5.toInt()
        private val EPOCH = utc(2000, 0, 1)
        private val WEEK = arrayOf("DOMINGO", "SEGUNDA", "TERÇA", "QUARTA", "QUINTA", "SEXTA", "SÁBADO")
        private val MONTHS = arrayOf("janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro")

        /** Month, from 0, and day. */
        private val FEASTS = setOf(1, 321, 401, 807, 912, 1002, 1015, 1020, 1125)

        private fun utc(year: Int, month: Int, day: Int) = GregorianCalendar(TimeZone.getTimeZone("UTC")).run {
            clear()
            set(year, month, day)
            timeInMillis
        }

        /** The day that it is where the phone is, whatever the hour: days since the first of 2000. */
        fun number(now: Calendar) = ((utc(now.get(Calendar.YEAR), now.get(Calendar.MONTH), now.get(Calendar.DAY_OF_MONTH)) - EPOCH) / DAY).toInt()

        /** What wears the ink: the same blots every day. */
        private val WORN = Paint().apply {
            val luck = Random(7)
            val blots = Bitmap.createBitmap(256, 256, Bitmap.Config.ARGB_8888)
            val c = Canvas(blots)
            val p = Paint(Paint.ANTI_ALIAS_FLAG)
            repeat(420) {
                p.color = (40 + luck.nextInt(80)) shl 24
                val r = .6f + 3.4f * luck.nextFloat() * luck.nextFloat()
                val x = luck.nextFloat() * 256
                val y = luck.nextFloat() * 256
                repeat(3) { c.drawCircle(x + (luck.nextFloat() - .5f) * 3 * r, y + (luck.nextFloat() - .5f) * 2 * r, r, p) }
            }
            shader = BitmapShader(blots, Shader.TileMode.REPEAT, Shader.TileMode.REPEAT)
            xfermode = PorterDuffXfermode(PorterDuff.Mode.DST_OUT)
        }
    }
}
