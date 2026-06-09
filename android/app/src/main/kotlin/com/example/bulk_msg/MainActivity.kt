package com.example.bulk_msg

import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
  private val channelName = "bulk_msg/whatsapp"

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "sendWithAttachment" -> {
            try {
              val phone = call.argument<String>("phone") ?: ""
              val text = call.argument<String>("text") ?: ""
              val filePath = call.argument<String>("filePath") ?: ""

              if (phone.isBlank() || filePath.isBlank()) {
                result.error("INVALID_ARGS", "phone/filePath required", null)
                return@setMethodCallHandler
              }

              val ok = sendWhatsAppWithAttachment(phone, text, filePath)
              result.success(ok)
            } catch (e: Exception) {
              result.error("ERROR", e.message, null)
            }
          }
          else -> result.notImplemented()
        }
      }
  }

  private fun sendWhatsAppWithAttachment(phoneDigits: String, text: String, filePath: String): Boolean {
    val file = File(filePath)
    if (!file.exists()) return false

    val uri: Uri = FileProvider.getUriForFile(
      this,
      applicationContext.packageName + ".fileprovider",
      file
    )

    val intent = Intent(Intent.ACTION_SEND).apply {
      putExtra(Intent.EXTRA_STREAM, uri)
      addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
      addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

      // Best-effort mime type
      type = contentResolver.getType(uri) ?: "*/*"

      // Attach text too (WhatsApp may put it as caption for images)
      if (text.isNotBlank()) {
        putExtra(Intent.EXTRA_TEXT, text)
      }

      // Direct chat (undocumented but widely used). Works only with WhatsApp installed.
      // jid format: <countrycode+number>@s.whatsapp.net
      putExtra("jid", "$phoneDigits@s.whatsapp.net")

      setPackage("com.whatsapp")
    }

    return try {
      startActivity(intent)
      true
    } catch (_: Exception) {
      false
    }
  }
}
