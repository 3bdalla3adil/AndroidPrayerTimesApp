package com.salawat_quran.salawat_quran

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.salawat_quran/salawat_reminders")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "enable" -> {
                            val minutes = call.argument<Int>("intervalMinutes") ?: 60
                            SalawatReminderScheduler.enable(this, minutes)
                            result.success(true)
                        }
                        "disable" -> {
                            SalawatReminderScheduler.disable(this)
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("salawat_reminder_error", error.localizedMessage, null)
                }
            }
    }
}
