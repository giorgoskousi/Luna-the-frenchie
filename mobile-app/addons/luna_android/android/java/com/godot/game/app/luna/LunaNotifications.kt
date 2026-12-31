package com.godot.game.app.luna

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import com.godot.game.app.R

/**
 * Posts the reminders that have come due and sets one alarm for whatever comes next:
 * a reminder, or midnight, when the widgets need the new day.
 */
object LunaNotifications {
    private const val CHANNEL = "luna_reminders"
    private const val DAY = 86_400_000L

    @Synchronized
    fun run(context: Context) {
        val data = LunaData.load(context)
        val now = System.currentTimeMillis()
        val prefs = context.getSharedPreferences("luna_notifications", Context.MODE_PRIVATE)
        // Nothing older than a day, so that a phone left off does not flood.
        val done = prefs.getLong("done_until", now).coerceIn(now - DAY, now)
        for (due in data.occurrences(done, now)) {
            if (!data.rang(due.id, due.at)) post(context, data, due)
        }
        prefs.edit().putLong("done_until", now).apply()

        val tomorrow = LunaData.midnight(1)
        val next = data.occurrences(now, tomorrow).firstOrNull()?.at ?: tomorrow
        schedule(context, next)
    }

    private fun schedule(context: Context, at: Long) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val intent = PendingIntent.getBroadcast(
            context, 0, Intent(context, LunaAlarmReceiver::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        if (Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()) {
            alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        } else {
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent) // may be minutes late
        }
    }

    private fun post(context: Context, data: LunaData, due: LunaData.Due) {
        val manager = context.getSystemService(NotificationManager::class.java)
        if (!manager.areNotificationsEnabled()) return
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            val name = data.pick("Υπενθυμίσεις", "Reminders")
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, name, NotificationManager.IMPORTANCE_HIGH),
            )
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setPriority(Notification.PRIORITY_HIGH).setDefaults(Notification.DEFAULT_ALL)
        }
        val text = LunaData.time(due.at) + if (due.note.isEmpty()) {
            data.pick(" · Γαβ! Ήρθε η ώρα.", " · Woof! It's time.")
        } else {
            " · ${due.note}"
        }
        builder.setSmallIcon(R.drawable.luna_ic_paw)
            .setContentTitle(due.title)
            .setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(text))
            .setWhen(due.at)
            .setShowWhen(true)
            .setAutoCancel(true)
            .setContentIntent(LunaData.openApp(context))
        manager.notify(due.id, builder.build())
    }
}
