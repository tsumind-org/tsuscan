package com.tsumind.tsuscan

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log

/**
 * Tự mở lại app sau khi cập nhật một chạm (APP_INTEGRITY.md 2.7 bước 4). Cài xong, hệ điều hành dừng tiến trình cũ; tiến trình mới
 * được đánh thức bởi kết quả phiên cài (`InstallResultActivity`/`InstallResultReceiver`) hoặc `MY_PACKAGE_REPLACED` rồi gọi
 * [openIfSelfUpdated]. Nhiều đường gọi cùng lúc là chủ ý: Android 10+ có thể chặn mở activity từ nền ở một đường; đường nào mở được
 * `MainActivity` thì [markHandled] chặn các lần sau cho đúng lần cập nhật đó.
 */
object Relaunch {
    private const val TAG = "TsuScanUpdate"
    private const val PREFS = "tsuscan_update"
    private const val KEY_HANDLED = "handled_update_time"

    fun openIfSelfUpdated(context: Context, source: String) {
        val app = context.applicationContext
        val (installer, lastUpdate) = installState(app) ?: return
        val handled = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getLong(KEY_HANDLED, 0)
        if (!UpdateRules.shouldRelaunch(installer, app.packageName, lastUpdate, System.currentTimeMillis(), handled)) return
        val launch = Intent(app, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        try {
            app.startActivity(launch)
            Log.i(TAG, "mở lại sau cập nhật: $source")
        } catch (e: Exception) {
            Log.w(TAG, "không mở lại được ($source): ${e.javaClass.simpleName}")
        }
    }

    /** Gọi khi `MainActivity` tạo xong: lần cập nhật hiện tại coi như đã mở lại (kể cả khi người dùng tự bấm biểu tượng). */
    fun markHandled(context: Context) {
        val app = context.applicationContext
        val (_, lastUpdate) = installState(app) ?: return
        val prefs = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (prefs.getLong(KEY_HANDLED, 0) != lastUpdate) prefs.edit().putLong(KEY_HANDLED, lastUpdate).apply()
    }

    private fun installState(app: Context): Pair<String?, Long>? = try {
        val pm = app.packageManager
        val info = if (Build.VERSION.SDK_INT >= 33) {
            pm.getPackageInfo(app.packageName, PackageManager.PackageInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageInfo(app.packageName, 0)
        }
        val installer = if (Build.VERSION.SDK_INT >= 30) {
            pm.getInstallSourceInfo(app.packageName).installingPackageName
        } else {
            @Suppress("DEPRECATION")
            pm.getInstallerPackageName(app.packageName)
        }
        installer to info.lastUpdateTime
    } catch (e: Exception) {
        null
    }
}
