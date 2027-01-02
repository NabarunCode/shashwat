package `in`.shashwat.gita

import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Bundle
import android.view.WindowManager
import com.ryanheise.audioservice.AudioServiceActivity
import com.ryanheise.audioservice.keepPlayer
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// Small phone jobs for Listen (D31, D42, D97), without extra libraries:
/// the media volume (for the "your volume is low" note) and whether the
/// connection is Wi-Fi or another unmetered network ("Download all audio"),
/// whether a paused player keeps Android's protection, and whether the screen
/// stays on while the whole-screen picture shows (D123).
/// AudioServiceActivity lets Listen keep playing, with notification controls.
/// Also the home screen widget (D122): which verse a tap on it asked for, and
/// the "Add" row in Settings.
class MainActivity : AudioServiceActivity() {
    companion object {
        const val OPEN_VERSE = "in.shashwat.gita.OPEN_VERSE"
        const val VERSE = "verse"

        /// The verse of the last tap on the widget, until the app takes it.
        private var tapped: String? = null
    }

    private fun readTap(intent: Intent?) {
        if (intent?.action == OPEN_VERSE) tapped = intent.getStringExtra(VERSE)
    }

    /// The app asks for the tap when it comes to the front, just after this.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        readTap(intent)
    }

    /// The language and theme the app shows now; null is "as the phone".
    private fun look(args: Any?): WidgetLook {
        val a = args as Map<*, *>
        return WidgetLook.of(a["language"] as String?, a["theme"] as String?)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The volume keys change the media volume, even before Listen starts.
        volumeControlStream = AudioManager.STREAM_MUSIC
        // Not when Android rebuilds the screen or reopens it from Recents:
        // that is an old tap.
        val old = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState == null && !old) readTap(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "in.shashwat.gita/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "mediaVolume" -> {
                        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                        val now = am.getStreamVolume(AudioManager.STREAM_MUSIC)
                        result.success(if (max > 0) now.toDouble() / max else 1.0)
                    }
                    "unmetered" -> {
                        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
                        val caps = cm.getNetworkCapabilities(cm.activeNetwork)
                        result.success(
                            caps != null &&
                                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)
                        )
                    }
                    "keepProtected" -> {
                        keepPlayer(call.arguments as Boolean)
                        result.success(null)
                    }
                    "keepScreenOn" -> {
                        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                        if (call.arguments as Boolean) window.addFlags(flag)
                        else window.clearFlags(flag)
                        result.success(null)
                    }
                    "widgetFront" -> {
                        val verse = tapped
                        tapped = null
                        val count = DailyVerseWidget.ids(this).size
                        if (count > 0) DailyVerseWidget.refreshIfNewDay(this)
                        result.success(
                            mapOf(
                                "verse" to verse,
                                "canAdd" to DailyVerseWidget.canAdd(this),
                                "count" to count,
                            )
                        )
                    }
                    "widgetRefresh" -> {
                        DailyVerseWidget.refresh(this, look(call.arguments))
                        result.success(null)
                    }
                    "widgetAdd" -> {
                        DailyVerseWidget.offer(this, look(call.arguments))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
