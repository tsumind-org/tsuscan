package com.tsumind.tsuscan

import android.app.Activity
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Kênh `com.tsumind.tsuscan/guard`: tự kiểm chứng thư ký (`APP_INTEGRITY.md` 2.3) - so với vân tay ghim lúc dựng
 * (`BuildConfig.SIGNING_CERT_SHA256`).
 */
class GuardBridge(private val activity: Activity) {
    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "official" -> {
                val own = packageInfo(activity.packageManager, activity.packageName, null)
                result.success(
                    GuardRules.official(
                        own?.let { signers(it) } ?: emptyList(),
                        GuardRules.parsePins(BuildConfig.SIGNING_CERT_SHA256),
                        BuildConfig.DEBUG,
                    ),
                )
            }
            else -> result.notImplemented()
        }
    }
}
