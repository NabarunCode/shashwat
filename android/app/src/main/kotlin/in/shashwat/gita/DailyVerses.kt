package `in`.shashwat.gita

import android.content.Context
import android.content.res.Resources
import org.json.JSONObject
import java.time.LocalDate
import java.time.temporal.ChronoUnit

/// The language and theme the widget is drawn in: what the reader chose in
/// the app, else the phone's.
class WidgetLook(val language: String, val theme: String) {
    companion object {
        private val languages = listOf("en", "hi", "bn")

        fun of(language: String?, theme: String?) =
            WidgetLook(language?.takeIf { it in languages } ?: phone(), theme ?: "phone")

        /// The app's own settings, as Flutter's shared_preferences saves them.
        fun saved(context: Context): WidgetLook {
            val p = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            return of(p.getString("flutter.language", null), p.getString("flutter.theme", null))
        }

        /// The first of the phone's languages the app has, else English (as
        /// phoneLanguage() in lib/reminder/reminder.dart).
        private fun phone(): String {
            val locales = Resources.getSystem().configuration.locales
            for (i in 0 until locales.size()) {
                if (locales[i].language in languages) return locales[i].language
            }
            return "en"
        }
    }
}

class DailyVerse(
    val id: String,
    /// "Daily verse · 2.47", in the reader's language.
    val title: String,
    val meaning: String,
    /// Asset path of the verse's picture, as in the app.
    val picture: String,
    /// Where its subject stands: -1 left edge, 0 middle, 1 right edge.
    val crop: Float,
)

/// The daily list, from a file made by test/home_widget_data_test.dart out of
/// the app's own list, so the widget and the app always agree (D75).
object DailyVerses {
    private fun data(context: Context) = JSONObject(
        context.assets.open("flutter_assets/assets/data/widget_daily.json")
            .use { it.readBytes().toString(Charsets.UTF_8) }
    )

    fun on(context: Context, day: LocalDate, language: String): DailyVerse {
        val data = data(context)
        val items = data.getJSONArray("items")
        val days = ChronoUnit.DAYS.between(LocalDate.parse(data.getString("start")), day)
        return read(data, Math.floorMod(days, items.length().toLong()).toInt(), language)
    }

    /// Every item, for the sweep on the test phones.
    fun all(context: Context, language: String): List<DailyVerse> {
        val data = data(context)
        return (0 until data.getJSONArray("items").length()).map { read(data, it, language) }
    }

    private fun read(data: JSONObject, index: Int, language: String): DailyVerse {
        val item = data.getJSONArray("items").getJSONObject(index)
        val words = item.getJSONArray(language)
        return DailyVerse(
            id = item.getString("id"),
            title = words.getString(0),
            meaning = words.getString(1),
            picture = item.getString("picture"),
            crop = item.optDouble("crop", 0.0).toFloat(),
        )
    }
}
