package nl.notmi.taremo

import android.app.Activity
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    /// The file dialog that is open (FileExchange in Dart), if any.
    private var pendingFile: MethodChannel.Result? = null
    private var pendingBytes: ByteArray? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The system's "save as" and "open" dialogs (FileExchange in Dart). The
        // Storage Access Framework needs no storage permission.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nl.notmi.taremo/files")
            .setMethodCallHandler { call, result ->
                if (pendingFile != null) {
                    result.error("busy", "A file dialog is already open", null)
                    return@setMethodCallHandler
                }
                when (call.method) {
                    "save" -> {
                        pendingFile = result
                        pendingBytes = call.argument<ByteArray>("bytes")
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
                            .addCategory(Intent.CATEGORY_OPENABLE)
                            .setType("application/json")
                            .putExtra(Intent.EXTRA_TITLE, call.argument<String>("fileName"))
                        startActivityForResult(intent, REQUEST_SAVE)
                    }
                    "open" -> {
                        pendingFile = result
                        // Any type: a JSON file sent by mail or chat often has
                        // a generic type.
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
                            .addCategory(Intent.CATEGORY_OPENABLE)
                            .setType("*/*")
                        startActivityForResult(intent, REQUEST_OPEN)
                    }
                    else -> result.notImplemented()
                }
            }

        // System settings and permission state (SystemSettings in Dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nl.notmi.taremo/system")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openAppSettings" -> {
                        open(
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.fromParts("package", packageName, null),
                            ),
                        )
                        result.success(null)
                    }
                    // Android 14+: whether alarms may show full screen over the lock
                    // screen. null below Android 14, where it is always allowed.
                    "canUseFullScreenIntent" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            val manager = getSystemService(NotificationManager::class.java)
                            result.success(manager.canUseFullScreenIntent())
                        } else {
                            result.success(null)
                        }
                    }
                    // Whether battery optimisation is off for this app, so the system
                    // does not delay its background work.
                    "isIgnoringBatteryOptimizations" -> {
                        val power = getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(power.isIgnoringBatteryOptimizations(packageName))
                    }
                    // The system list of battery optimisation per app. Opening the list
                    // needs no permission, unlike asking to be exempted directly.
                    "openBatterySettings" -> {
                        open(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("The Flutter embedding still delivers results here.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_SAVE && requestCode != REQUEST_OPEN) return
        val result = pendingFile ?: return
        val bytes = pendingBytes
        pendingFile = null
        pendingBytes = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(if (requestCode == REQUEST_SAVE) false else null)
            return
        }
        try {
            if (requestCode == REQUEST_SAVE) {
                contentResolver.openOutputStream(uri, "wt")!!.use { it.write(bytes ?: ByteArray(0)) }
                result.success(true)
            } else {
                // One byte more than Dart accepts, so it can refuse a file
                // that is too large instead of reading all of it.
                val content = contentResolver.openInputStream(uri)!!.use { input ->
                    input.readNBytesCompat(MAX_OPEN_BYTES + 1)
                }
                result.success(content)
            }
        } catch (e: Exception) {
            result.error("io", e.message, null)
        }
    }

    private fun java.io.InputStream.readNBytesCompat(limit: Int): ByteArray {
        val out = java.io.ByteArrayOutputStream()
        val buffer = ByteArray(8192)
        while (out.size() < limit) {
            val read = read(buffer, 0, minOf(buffer.size, limit - out.size()))
            if (read < 0) break
            out.write(buffer, 0, read)
        }
        return out.toByteArray()
    }

    private companion object {
        const val REQUEST_SAVE = 4701
        const val REQUEST_OPEN = 4702

        /// Matches maxBackupBytes in lib/application/backup/backup_format.dart.
        const val MAX_OPEN_BYTES = 1024 * 1024
    }

    private fun open(intent: Intent) {
        startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }
}
