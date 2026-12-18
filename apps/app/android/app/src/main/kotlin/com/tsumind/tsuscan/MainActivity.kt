package com.tsumind.tsuscan

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.DocumentsContract
import android.provider.Settings
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

// local_auth (sinh trắc học) cần FragmentActivity.
class MainActivity : FlutterFragmentActivity() {
    // Sao lưu `.tsubak` (P8): hộp "Lưu thành"/"Mở" của hệ thống (SAF) - không cần quyền bộ nhớ. Lõi Rust chỉ ghi/đọc
    // đường dẫn thật trong thư mục tạm của app; kênh này chép luồng giữa tệp tạm và tài liệu người dùng chọn.
    private val io = Executors.newSingleThreadExecutor()
    private var pendingCreate: MethodChannel.Result? = null
    private var pendingOpen: Pair<MethodChannel.Result, String>? = null
    private val update by lazy { UpdateBridge(this) }
    private val guard by lazy { GuardBridge(this) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Đã mở ⇒ lần cập nhật hiện tại không cần tự mở lại nữa (APP_INTEGRITY.md 2.7 bước 4, `Relaunch`).
        Relaunch.markHandled(this)
    }

    // MÓC THỬ (chỉ worktree thử, không commit): có tệp thu-update.apk ở thư mục ngoài của app ⇒ gọi đúng luồng cài một chạm.
    override fun onResume() {
        super.onResume()
        val src = java.io.File(getExternalFilesDir(null), "thu-update.apk")
        if (!src.isFile) return
        val dir = java.io.File(cacheDir, "update").apply { mkdirs() }
        val dst = java.io.File(dir, "thu.apk")
        src.copyTo(dst, overwrite = true)
        src.delete()
        update.handle(
            MethodCall("install", mapOf("path" to dst.path)),
            object : MethodChannel.Result {
                override fun success(result: Any?) { android.util.Log.i("TsuScanUpdate", "thu: success $result") }
                override fun error(code: String, msg: String?, details: Any?) { android.util.Log.i("TsuScanUpdate", "thu: error $code") }
                override fun notImplemented() {}
            },
        )
    }

    private val createDocument =
        registerForActivityResult(ActivityResultContracts.CreateDocument("application/octet-stream")) { uri ->
            pendingCreate?.success(uri?.toString())
            pendingCreate = null
        }

    private val openDocument =
        registerForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
            val (result, dest) = pendingOpen ?: return@registerForActivityResult
            pendingOpen = null
            if (uri == null) {
                result.success(false)
            } else {
                background(result) {
                    copy(uri, File(dest))
                    true
                }
            }
        }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Kênh hệ thống tối thiểu: chỉ mở trang thông tin app của CHÍNH app này (bật lại quyền camera đã bị từ chối
        // hẳn). Không cần quyền nào, không nhận tham số từ Dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.tsumind.tsuscan/system")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openAppSettings" -> {
                        val intent = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.fromParts("package", packageName, null),
                        )
                        try {
                            startActivity(intent)
                            result.success(true)
                        } catch (_: ActivityNotFoundException) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // Cập nhật một chạm (ADR-0016): mỗi flavor có `UpdateBridge` riêng - `github` cài APK bằng PackageInstaller,
        // `play` dùng In-App Updates.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.tsumind.tsuscan/update")
            .setMethodCallHandler { call, result -> update.handle(call, result) }
        // Tự kiểm bản chính thức (APP_INTEGRITY.md 2.3).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.tsumind.tsuscan/guard")
            .setMethodCallHandler { call, result -> guard.handle(call, result) }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.tsumind.tsuscan/backup")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "createDocument" -> {
                        val name = call.argument<String>("name")
                        if (name == null || pendingCreate != null || pendingOpen != null) {
                            result.error("busy", "đang mở hộp chọn tệp khác", null)
                        } else {
                            pendingCreate = result
                            launchOrFail(result) { createDocument.launch(name) }
                        }
                    }
                    "openDocument" -> {
                        val dest = call.argument<String>("path")
                        if (dest == null || !inCache(File(dest)) || pendingCreate != null || pendingOpen != null) {
                            result.error("invalid", "đích không hợp lệ hoặc đang mở hộp chọn tệp khác", null)
                        } else {
                            pendingOpen = result to dest
                            // Đuôi `.tsubak` không có kiểu MIME đăng ký ⇒ không lọc được theo đuôi; lõi kiểm nội dung.
                            launchOrFail(result) { openDocument.launch(arrayOf("*/*")) }
                        }
                    }
                    "copyToUri" -> {
                        val src = call.argument<String>("path")?.let(::File)
                        val uri = call.argument<String>("uri")?.let(Uri::parse)
                        if (src == null || uri == null || !inCache(src)) {
                            result.error("invalid", "tham số không hợp lệ", null)
                        } else {
                            background(result) {
                                val out = contentResolver.openOutputStream(uri, "wt") ?: throw IOException("không mở được đích")
                                out.use { o -> src.inputStream().use { it.copyTo(o) } }
                                null
                            }
                        }
                    }
                    "deleteUri" -> {
                        val uri = call.argument<String>("uri")?.let(Uri::parse)
                        if (uri == null) {
                            result.error("invalid", "tham số không hợp lệ", null)
                        } else {
                            background(result) {
                                try {
                                    DocumentsContract.deleteDocument(contentResolver, uri)
                                } catch (_: Exception) {
                                    // Nhà cung cấp không cho xóa: để lại tệp rỗng, không coi là lỗi.
                                }
                                null
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // Chỉ cho màn "cho phép cài ứng dụng" của UpdateBridge; hộp chọn tệp dùng ActivityResultContracts (mã >= 0x10000).
    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        update.onActivityResult(requestCode, resultCode)
    }

    override fun onDestroy() {
        io.shutdown()
        super.onDestroy()
    }

    /// Chỉ cho chép vào/ra thư mục bộ nhớ đệm của CHÍNH app.
    private fun inCache(f: File): Boolean = f.canonicalPath.startsWith(cacheDir.canonicalPath + File.separator)

    private fun copy(uri: Uri, dest: File) {
        try {
            copyOnce(uri, dest)
        } catch (e: Exception) {
            // Không để sót bản sao dở (tới MAX_IMPORT_BYTES) trong bộ nhớ đệm khi vượt trần/lỗi đọc.
            if (inCache(dest)) dest.delete()
            throw e
        }
    }

    private fun copyOnce(uri: Uri, dest: File) {
        val input = contentResolver.openInputStream(uri) ?: throw IOException("không mở được tệp")
        input.use { i ->
            dest.outputStream().use { o ->
                val buf = ByteArray(64 * 1024)
                var total = 0L
                while (true) {
                    val n = i.read(buf)
                    if (n < 0) break
                    total += n
                    if (total > MAX_IMPORT_BYTES) {
                        throw TooLarge()
                    }
                    o.write(buf, 0, n)
                }
            }
        }
    }

    private fun launchOrFail(result: MethodChannel.Result, launch: () -> Unit) {
        try {
            launch()
        } catch (_: ActivityNotFoundException) {
            pendingCreate = null
            pendingOpen = null
            result.error("noPicker", "máy không có trình chọn tệp", null)
        }
    }

    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        io.execute {
            val outcome = runCatching(work)
            runOnUiThread {
                outcome.fold(
                    onSuccess = { result.success(it) },
                    onFailure = {
                        if (it is TooLarge) {
                            result.error("tooLarge", "tệp vượt trần", null)
                        } else {
                            result.error("io", "lỗi đọc/ghi tệp", null)
                        }
                    },
                )
            }
        }
    }

    private class TooLarge : IOException()

    private companion object {
        /// Trần bản sao khi nhập: ≥ cỡ tệp `.tsubak` lớn nhất lõi xuất được (2 GiB bản rõ + mã hóa, khung zip, bản kê)
        /// ⇒ tệp xuất trên máy nào cũng nhập được ở đây; lõi tự kiểm trần chi tiết theo từng mục.
        const val MAX_IMPORT_BYTES = 3L shl 30
    }
}
