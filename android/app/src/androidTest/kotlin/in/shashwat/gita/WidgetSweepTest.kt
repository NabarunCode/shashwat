package `in`.shashwat.gita

import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.SystemClock
import android.util.Log
import android.view.View
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File

/// The home screen widget (D119) drawn as a home screen draws it, for every
/// daily verse in three languages and at several sizes: no verse may be cut
/// off without "…", and a single verse at the usual sizes must be whole.
/// Saves a few pictures. Run by tools/widget_test.sh on the test phones.
@RunWith(AndroidJUnit4::class)
class WidgetSweepTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext
    private val dp = context.resources.displayMetrics.density
    private val problems = mutableListOf<String>()
    private val shortened = mutableMapOf<String, Int>()
    private val smallest = mutableMapOf<String, Float>()
    private var drawn = 0
    private var ms = 0L

    private fun draw(v: DailyVerse, lang: String, theme: String, w: Int, h: Int, save: String? = null) {
        val from = SystemClock.elapsedRealtime()
        val views = VerseCard.views(context, v, WidgetLook.of(lang, theme), w.toFloat(), h.toFloat())
        ms += SystemClock.elapsedRealtime() - from
        drawn++
        InstrumentationRegistry.getInstrumentation().runOnMainSync {
            val root = views.apply(context, FrameLayout(context))
            val pw = (w * dp).toInt()
            val ph = (h * dp).toInt()
            root.measure(
                View.MeasureSpec.makeMeasureSpec(pw, View.MeasureSpec.EXACTLY),
                View.MeasureSpec.makeMeasureSpec(ph, View.MeasureSpec.EXACTLY),
            )
            root.layout(0, 0, pw, ph)
            val at = "$lang ${v.id} ${w}x$h"
            val meaning = root.findViewById<TextView>(R.id.widget_meaning)
            val title = root.findViewById<TextView>(R.id.widget_title)
            val picture = root.findViewById<ImageView>(R.id.widget_picture)
            val words = root.findViewById<View>(R.id.widget_words)
            val text = meaning.layout
            val cut = text.getEllipsisCount(text.lineCount - 1) > 0
            if (meaning.bottom > words.height) problems += "$at: words run out of the card"
            if (title.top < 0 || meaning.height < text.height) problems += "$at: a line is cut"
            if (title.layout.getEllipsisCount(0) > 0) problems += "$at: the title is shortened"
            if (picture.width < 40 * dp || picture.height < 40 * dp) problems += "$at: no picture"
            if (!cut && text.getLineEnd(text.lineCount - 1) < v.meaning.length) problems += "$at: words missing, no …"
            val size = "$lang ${w}x$h"
            if (cut) {
                shortened[size] = (shortened[size] ?: 0) + 1
                if (h >= 180 && w >= 320 && v.id !in groups) problems += "$at: shortened"
            }
            smallest[size] = minOf(smallest[size] ?: 99f, meaning.textSize / dp)
            if (save != null) {
                val out = Bitmap.createBitmap(pw, ph, Bitmap.Config.ARGB_8888)
                root.draw(Canvas(out).apply { drawColor(0xFF7A8794.toInt()) })
                val dir = File(context.filesDir, "widget").apply { mkdirs() }
                File(dir, "$save.png").outputStream().use { out.compress(Bitmap.CompressFormat.PNG, 100, it) }
            }
        }
    }

    @Test
    fun everyDailyVerseFits() {
        for (lang in listOf("en", "hi", "bn")) {
            val all = DailyVerses.all(context, lang)
            assertTrue("the whole list", all.size >= 150)
            for (v in all) for ((w, h) in listOf(328 to 190, 340 to 290)) draw(v, lang, "dark", w, h)
            val long = all.sortedByDescending { it.meaning.length }.take(15)
            for (v in long + all.minBy { it.meaning.length })
                for ((w, h) in listOf(230 to 110, 300 to 150, 410 to 400, 700 to 200)) draw(v, lang, "light", w, h)
            val usual = all.first { it.id == "2.47" }
            val single = long.first { it.id !in groups }
            draw(usual, lang, "light", 328, 190, "1-usual-light-$lang")
            draw(usual, lang, "dark", 328, 290, "2-tall-dark-$lang")
            draw(single, lang, "dark", 328, 190, "3-longest-dark-$lang")
            draw(long.first(), lang, "light", 328, 190, "4-group-light-$lang")
            draw(usual, lang, "dark", 230, 110, "5-smallest-dark-$lang")
        }
        Log.i("WIDGETSWEEP", "drawn $drawn, ${ms / drawn} ms each")
        Log.i("WIDGETSWEEP", "smallest words, dp: $smallest")
        Log.i("WIDGETSWEEP", "ending in …: $shortened")
        problems.take(60).forEach { Log.i("WIDGETSWEEP", "PROBLEM $it") }
        assertTrue("${problems.size} problems, first: ${problems.take(5)}", problems.isEmpty())
    }

    private companion object {
        /// Linked verses shown together; the smaller sizes may shorten them.
        val groups = setOf("2.62", "5.8", "12.13", "12.18", "16.1")
    }
}
