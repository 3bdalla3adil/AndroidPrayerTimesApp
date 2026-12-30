package com.salawat_quran.salawat_quran

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.media.AudioAttributes
import android.net.Uri

internal object SalawatReminderScheduler {
    private const val PREFS = "salawat_reminder"
    private const val CHANNEL_ID = "salawat_reminder_v3"
    private const val REQUEST_CODE = 7419
    private const val NOTIFICATION_ID = 7419

    fun enable(context: Context, minutes: Int) {
        require(minutes in 60..1440) { "Interval must be between 60 minutes and 24 hours." }
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putBoolean("enabled", true).putInt("interval_minutes", minutes).apply()
        createChannel(context)
        schedule(context, minutes)
    }

    fun disable(context: Context) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putBoolean("enabled", false).apply()
        (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(pendingIntent(context))
        (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(NOTIFICATION_ID)
    }

    fun restore(context: Context) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (prefs.getBoolean("enabled", false)) schedule(context, prefs.getInt("interval_minutes", 60))
    }

    private fun schedule(context: Context, minutes: Int) {
        val interval = minutes.toLong() * 60_000L
        (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).setInexactRepeating(
            AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + interval, interval, pendingIntent(context)
        )
    }

    private fun pendingIntent(context: Context): PendingIntent =
        PendingIntent.getBroadcast(context, REQUEST_CODE, Intent(context, SalawatReminderReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    private fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        manager.createNotificationChannel(NotificationChannel(
            CHANNEL_ID, "الصلاة على النبي ﷺ", NotificationManager.IMPORTANCE_DEFAULT
        ).apply {
            description = "Periodic Salawat reminders with the selected Salawat recording"
            setSound(
                Uri.parse("android.resource://${context.packageName}/${R.raw.salawat_notification}"),
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            enableVibration(true)
        })
    }

    @Suppress("DEPRECATION")
    fun show(context: Context) {
        createChannel(context)
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(context, CHANNEL_ID)
            else Notification.Builder(context).setDefaults(Notification.DEFAULT_SOUND)
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val content = launch?.let { PendingIntent.getActivity(context, 7420, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE) }
        builder.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("الصلاة على النبي ﷺ")
            .setContentText("اللهم صل وسلم على نبينا محمد")
            .setAutoCancel(true).setCategory(Notification.CATEGORY_REMINDER)
            .setSound(Uri.parse("android.resource://${context.packageName}/${R.raw.salawat_notification}"))
        if (content != null) builder.setContentIntent(content)
        manager.notify(NOTIFICATION_ID, builder.build())
    }
}

class SalawatReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) = SalawatReminderScheduler.show(context)
}

class SalawatReminderBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action == Intent.ACTION_BOOT_COMPLETED || intent?.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            SalawatReminderScheduler.restore(context)
        }
    }
}
