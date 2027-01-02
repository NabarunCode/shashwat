package `in`.shashwat.gita

import android.content.Context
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
/// stays on while the whole-screen picture shows (D120).
/// AudioServiceActivity lets Listen keep playing, with notification controls.
class MainActivity : AudioServiceActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The volume keys change the media volume, even before Listen starts.
        volumeControlStream = AudioManager.STREAM_MUSIC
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
                    else -> result.notImplemented()
                }
            }
    }
}
