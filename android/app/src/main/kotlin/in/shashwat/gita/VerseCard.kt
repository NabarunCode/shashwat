package `in`.shashwat.gita

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.os.Build
import android.util.TypedValue
import android.view.LayoutInflater
import android.view.View.MeasureSpec
import android.widget.RemoteViews
import android.widget.TextView
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/// Draws the widget for one size (D122, Nabarun's pick B): the picture beside
/// the words; from [TALL] dp high, the picture on top and bigger words.
object VerseCard {
    const val TALL = 250f
    private const val SMALLEST = 13f

    /// A widget too narrow for both keeps the words.
    private fun side(w: Float, h: Float) = min(max(w * .36f, 84f), h * 1.5f)

    fun views(context: Context, verse: DailyVerse, look: WidgetLook, w: Float, h: Float): RemoteViews {
        val dp = context.resources.displayMetrics.density
        val tall = h >= TALL
        val layout = if (tall) R.layout.daily_verse_tall else R.layout.daily_verse_side
        val picW = if (tall) w else side(w, h)
        val picH = if (tall) min(w / 2, h * .56f) else h
        val views = RemoteViews(context.packageName, layout)
        views.setImageViewBitmap(R.id.widget_picture, picture(context, verse, picW * dp, picH * dp, dp, tall))
        views.setTextViewText(R.id.widget_meaning, verse.meaning)

        // The space left for the words, a few dp short of what the home
        // screen reports, in case it rounds.
        val fit = fit(
            context, layout, verse,
            ((if (tall) w else w - picW) * dp).toInt(),
            ((if (tall) h - picH else h) * dp).toInt() - (3 * dp).toInt(),
            if (tall) 22f else 18f,
        )
        views.setTextViewText(R.id.widget_title, fit.title)
        views.setTextViewTextSize(R.id.widget_title, TypedValue.COMPLEX_UNIT_PX, fit.titleSize)
        views.setTextViewTextSize(R.id.widget_meaning, TypedValue.COMPLEX_UNIT_PX, fit.size)
        views.setInt(R.id.widget_meaning, "setMaxLines", fit.lines)

        // "Phone" follows the phone's own light and dark by itself (the
        // layout's colours); a theme chosen in the app is set here.
        if (look.theme != "phone") {
            val dark = look.theme == "dark"
            views.setInt(
                android.R.id.background, "setBackgroundResource",
                if (dark) R.drawable.widget_ground_dark else R.drawable.widget_ground_light,
            )
            views.setTextColor(R.id.widget_title, if (dark) 0xFFF5A83A.toInt() else 0xFF9A5000.toInt())
            views.setTextColor(R.id.widget_meaning, if (dark) 0xFFFFFFFF.toInt() else 0xFF0A1F1E.toInt())
        }
        views.setOnClickPendingIntent(android.R.id.background, open(context, verse.id))
        return views
    }

    private fun open(context: Context, verse: String) = PendingIntent.getActivity(
        context,
        0,
        Intent(context, MainActivity::class.java)
            .setAction(MainActivity.OPEN_VERSE)
            .putExtra(MainActivity.VERSE, verse)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private class Fit(val title: String, val titleSize: Float, val size: Float, val lines: Int)

    /// The title, or only its verse number where "Daily verse" has no room
    /// beside it, a little smaller if linked verses' numbers need it; and the
    /// largest text size (px) at which the whole meaning fits, measured
    /// with the widget's own layout and the phone's own fonts and text size;
    /// and the lines there is room for. At the smallest size a meaning that
    /// is still too long ends in "…".
    private fun fit(
        context: Context, layout: Int, verse: DailyVerse, width: Int, height: Int, largest: Float,
    ): Fit {
        val words = LayoutInflater.from(context).inflate(layout, null)
            .findViewById<android.view.View>(R.id.widget_words)
        val title = words.findViewById<TextView>(R.id.widget_title)
        val meaning = words.findViewById<TextView>(R.id.widget_meaning)
        meaning.text = verse.meaning
        val metrics = context.resources.displayMetrics
        val smallest = SMALLEST * metrics.density
        var size = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, largest, metrics)
        val w = MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY)
        val any = MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED)
        title.text = verse.title
        // With the phone's largest text the title would outgrow the words.
        if (layout == R.layout.daily_verse_side)
            title.setTextSize(TypedValue.COMPLEX_UNIT_PX, min(title.textSize, 14 * metrics.density))
        words.measure(w, any)
        val room = title.measuredWidth - title.paddingLeft - title.paddingRight
        if (title.paint.measureText(verse.title) > room) title.text = verse.title.substringAfter("· ")
        while (title.paint.measureText("${title.text}") > room && title.textSize > 11 * metrics.density)
            title.setTextSize(TypedValue.COMPLEX_UNIT_PX, title.textSize - metrics.density / 2)
        while (true) {
            meaning.setTextSize(TypedValue.COMPLEX_UNIT_PX, size)
            words.measure(w, any)
            if (words.measuredHeight <= height) return Fit("${title.text}", title.textSize, size, meaning.lineCount)
            if (size <= smallest) break
            size = max(smallest, size - metrics.density / 2)
        }
        val lines = meaning.lineCount
        val line = meaning.measuredHeight.toFloat() / lines
        val over = words.measuredHeight - height
        return Fit("${title.text}", title.textSize, size, max(1, lines - Math.ceil((over / line).toDouble()).toInt()))
    }

    /// The verse's picture, cropped like the app's: around its subject. On
    /// top it fades out at the bottom into whatever ground is behind it.
    private fun picture(
        context: Context, verse: DailyVerse, w: Float, h: Float, dp: Float, tall: Boolean,
    ): Bitmap {
        val source = context.assets.open("flutter_assets/${verse.picture}")
            .use { BitmapFactory.decodeStream(it) }
        // Never larger than the picture itself.
        val k = min(1f, min(source.width / w, source.height / h))
        val outW = (w * k).roundToInt().coerceAtLeast(1)
        val outH = (h * k).roundToInt().coerceAtLeast(1)
        val cover = max(outW.toFloat() / source.width, outH.toFloat() / source.height)
        val cw = min(source.width.toFloat(), outW / cover)
        val ch = min(source.height.toFloat(), outH / cover)
        val x = (source.width - cw) * (verse.crop + 1) / 2
        val y = (source.height - ch) / 2
        val out = Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        // Before Android 12 the home screen does not round widgets itself.
        if (Build.VERSION.SDK_INT < 31) {
            val r = 16 * dp * k
            val corners = if (tall) floatArrayOf(r, r, r, r, 0f, 0f, 0f, 0f)
            else floatArrayOf(r, r, 0f, 0f, 0f, 0f, r, r)
            canvas.clipPath(Path().apply {
                addRoundRect(RectF(0f, 0f, outW.toFloat(), outH.toFloat()), corners, Path.Direction.CW)
            })
        }
        canvas.drawBitmap(
            source,
            Rect(x.toInt(), y.toInt(), (x + cw).toInt(), (y + ch).toInt()),
            Rect(0, 0, outW, outH),
            Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG),
        )
        source.recycle()
        if (tall) {
            canvas.drawRect(0f, 0f, outW.toFloat(), outH.toFloat(), Paint().apply {
                shader = LinearGradient(
                    0f, outH * .55f, 0f, outH.toFloat(), 0, 0xFF000000.toInt(), Shader.TileMode.CLAMP,
                )
                xfermode = PorterDuffXfermode(PorterDuff.Mode.DST_OUT)
            })
        }
        return out
    }
}
