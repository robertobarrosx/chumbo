package com.robertobarros.chumbo

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.widget.RemoteViews
import java.util.Calendar
import java.util.GregorianCalendar
import kotlin.math.max
import kotlin.math.min

/**
 * The calendar of the bar on the wall of the phone: the leaf of today or, once the last two who sat
 * down have torn it, what is left of it over tomorrow's. It asks for nothing and says nothing: it
 * hangs there, turns at midnight with the game shut, and a touch opens the game.
 */
class LeafWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = turn(context)

    /** Somebody has pulled it larger, or smaller: it is printed again for that. */
    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) = turn(context)

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        // Midnight has come, or somebody has moved the clock.
        if (intent.action in CLOCK) turn(context)
    }

    override fun onDisabled(context: Context) = alarms(context).cancel(midnight(context))

    companion object {
        private const val MIDNIGHT = "com.robertobarros.chumbo.MIDNIGHT"
        private val CLOCK = setOf(MIDNIGHT, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED)

        private fun memory(context: Context) = context.getSharedPreferences("folhinha", Context.MODE_PRIVATE)
        private fun alarms(context: Context) = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        private fun midnight(context: Context) =
            PendingIntent.getBroadcast(context, 0, Intent(MIDNIGHT).setClass(context, LeafWidget::class.java), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

        /** These two have torn the leaf of [day], counted from the first of 2000, and beat so many [steps]. */
        fun tell(context: Context, day: Int, steps: Int) {
            memory(context).edit().putInt("day", day).putInt("steps", steps).apply()
            turn(context)
        }

        /** Whether there is a wall here to hang it on, and nothing of ours on it yet. */
        fun nail(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            val manager = AppWidgetManager.getInstance(context) ?: return false
            return manager.isRequestPinAppWidgetSupported && manager.getAppWidgetIds(ComponentName(context, LeafWidget::class.java)).isEmpty()
        }

        /** The phone asks them itself whether they want it there. */
        fun hang(context: Context) {
            if (nail(context)) AppWidgetManager.getInstance(context).requestPinAppWidget(ComponentName(context, LeafWidget::class.java), null, null)
        }

        /**
         * How many dots wide it has to be printed to fill what they gave it, whichever way the
         * phone is held. The home screen takes no picture much larger than the screen itself, and
         * not every home screen tells how much room there is.
         */
        private fun wide(context: Context, room: Bundle): Int {
            val screen = context.resources.displayMetrics
            fun fits(wide: String, tall: String) = min(room.getInt(wide).toFloat(), room.getInt(tall) / Leaf.TALL)
            val most = max(
                fits(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT),
                fits(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT),
            )
            val dots = if (most > 0) (most * screen.density).toInt().coerceIn(360, 960) else 480
            return min(dots, min(screen.widthPixels, screen.heightPixels) * 4 / 5)
        }

        private fun turn(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(ComponentName(context, LeafWidget::class.java))
            if (ids.isEmpty()) return
            val now = GregorianCalendar()
            val today = Leaf.number(now)
            val torn = memory(context).getInt("day", -1) == today
            val leaf = Leaf(context, today, if (torn) memory(context).getInt("steps", 0) else null)
            for ((wide, those) in ids.groupBy { wide(context, manager.getAppWidgetOptions(it)) }) {
                val view = RemoteViews(context.packageName, R.layout.leaf_widget)
                view.setImageViewBitmap(R.id.leaf, leaf.print(wide))
                view.setContentDescription(R.id.leaf, leaf.spoken)
                context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
                    view.setOnClickPendingIntent(R.id.leaf, PendingIntent.getActivity(context, 0, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
                }
                manager.updateAppWidget(those.toIntArray(), view)
            }

            // A minute or ten late is no matter: nobody looks at it while the phone sleeps.
            now.add(Calendar.DAY_OF_MONTH, 1)
            for (part in intArrayOf(Calendar.HOUR_OF_DAY, Calendar.MINUTE, Calendar.SECOND, Calendar.MILLISECOND)) now.set(part, 0)
            alarms(context).setWindow(AlarmManager.RTC, now.timeInMillis, 600_000, midnight(context))
        }
    }
}
