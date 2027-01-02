package `in`.shashwat.gita

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.util.SizeF
import android.widget.RemoteViews
import java.time.LocalDate
import java.time.ZoneId
import java.util.concurrent.Executors

/// The home screen widget (D118): today's verse without opening the app.
///
/// It stands apart from the Flutter app on purpose. The phone calls this
/// class by itself; it reads one small file made from the app's own data
/// (assets/data/widget_daily.json), draws, and ends. The app is never started
/// for it, and every drawing happens off the app's main thread, so neither
/// opening nor scrolling waits for it (D86).
class DailyVerseWidget : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            NEW_DAY,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_LOCALE_CHANGED,
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED -> inBackground(context, ids(context))
            else -> super.onReceive(context, intent)
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        inBackground(context, ids)

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) = inBackground(context, intArrayOf(id))

    override fun onDisabled(context: Context) {
        context.getSystemService(AlarmManager::class.java).cancel(newDay(context))
    }

    private fun inBackground(context: Context, ids: IntArray) {
        if (ids.isEmpty()) return
        val done = goAsync()
        refresh(context, ids = ids) { done.finish() }
    }

    companion object {
        const val NEW_DAY = "in.shashwat.gita.WIDGET_NEW_DAY"
        private const val TAG = "DailyVerseWidget"
        private val worker = Executors.newSingleThreadExecutor()

        /// The date last drawn, in this process; the app compares it when it
        /// comes to the front, in case the phone held the midnight alarm.
        @Volatile private var drawnFor: LocalDate? = null

        fun ids(context: Context): IntArray =
            AppWidgetManager.getInstance(context)
                .getAppWidgetIds(ComponentName(context, DailyVerseWidget::class.java))

        /// Draws the widgets again on a worker thread. [look] is the language
        /// and theme just chosen in the app, which may not be saved yet.
        fun refresh(
            context: Context,
            look: WidgetLook? = null,
            ids: IntArray? = null,
            done: () -> Unit = {},
        ) {
            val app = context.applicationContext
            worker.execute {
                try {
                    val which = ids ?: ids(app)
                    if (which.isNotEmpty()) {
                        planNewDay(app)
                        draw(app, which, look ?: WidgetLook.saved(app))
                    }
                } catch (e: Exception) {
                    // The widget keeps what it shows; the app is not touched.
                    Log.w(TAG, "widget not drawn", e)
                } finally {
                    done()
                }
            }
        }

        /// Draws only if the day has changed since the last drawing.
        fun refreshIfNewDay(context: Context) {
            if (drawnFor != LocalDate.now()) refresh(context)
        }

        private fun draw(context: Context, ids: IntArray, look: WidgetLook) {
            val manager = AppWidgetManager.getInstance(context)
            val day = LocalDate.now()
            val verse = DailyVerses.on(context, day, look.language)
            for (id in ids) {
                manager.updateAppWidget(id, views(context, verse, look, manager.getAppWidgetOptions(id)))
            }
            drawnFor = day
        }

        private fun views(context: Context, verse: DailyVerse, look: WidgetLook, options: Bundle): RemoteViews {
            if (Build.VERSION.SDK_INT >= 31) {
                @Suppress("DEPRECATION")
                val sizes = options.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
                    ?.filter { it.width > 0 && it.height > 0 }?.distinct()?.take(4)
                if (!sizes.isNullOrEmpty()) {
                    return RemoteViews(
                        sizes.associateWith { VerseCard.views(context, verse, look, it.width, it.height) }
                    )
                }
            }
            fun dp(key: String, standIn: Int) = (options.getInt(key).takeIf { it > 0 } ?: standIn).toFloat()
            val minW = dp(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 320)
            val maxW = dp(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 320)
            val minH = dp(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 180)
            val maxH = dp(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 180)
            // Upright a widget is narrow and tall, sideways wide and low.
            val upright = VerseCard.views(context, verse, look, minW, maxH)
            if (minW == maxW && minH == maxH) return upright
            return RemoteViews(VerseCard.views(context, verse, look, maxW, minH), upright)
        }

        private fun newDay(context: Context): PendingIntent = PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, DailyVerseWidget::class.java).setAction(NEW_DAY),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        /// The next change, just after midnight where the phone is. An inexact
        /// alarm that never wakes a sleeping phone: then the verse changes as
        /// the screen comes on. The phone also refreshes the widget a few
        /// times a day by itself (daily_verse_widget.xml).
        private fun planNewDay(context: Context) {
            val at = LocalDate.now().plusDays(1).atStartOfDay(ZoneId.systemDefault())
                .toInstant().toEpochMilli() + 2_000
            context.getSystemService(AlarmManager::class.java)
                .setWindow(AlarmManager.RTC, at, 10 * 60_000L, newDay(context))
        }

        /// Whether this phone's home screen takes a widget offered by an app.
        fun canAdd(context: Context): Boolean =
            Build.VERSION.SDK_INT >= 26 &&
                AppWidgetManager.getInstance(context).isRequestPinAppWidgetSupported

        /// Opens the phone's own "Add to home screen" box, with today's verse
        /// as its preview.
        fun offer(context: Context, look: WidgetLook?) {
            if (!canAdd(context)) return
            val app = context.applicationContext
            val extras = Bundle()
            try {
                val now = look ?: WidgetLook.saved(app)
                extras.putParcelable(
                    AppWidgetManager.EXTRA_APPWIDGET_PREVIEW,
                    VerseCard.views(app, DailyVerses.on(app, LocalDate.now(), now.language), now, 320f, 180f),
                )
            } catch (e: Exception) {
                Log.w(TAG, "no preview", e)
            }
            AppWidgetManager.getInstance(app)
                .requestPinAppWidget(ComponentName(app, DailyVerseWidget::class.java), extras, null)
        }
    }
}
