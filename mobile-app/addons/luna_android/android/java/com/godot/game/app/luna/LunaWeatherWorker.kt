package com.godot.game.app.luna

import android.content.Context
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequest
import androidx.work.PeriodicWorkRequest
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.util.concurrent.TimeUnit

/** Asks our server for the weather every half hour, while the weather widget is on a screen. */
class LunaWeatherWorker(context: Context, parameters: WorkerParameters) : Worker(context, parameters) {
    override fun doWork(): Result {
        val city = LunaData.load(applicationContext).city
        val url = URL("https://naughtyluna.com/api/weather?city=" + URLEncoder.encode(city, "UTF-8"))
        return try {
            val connection = url.openConnection() as HttpURLConnection
            connection.connectTimeout = 15_000
            connection.readTimeout = 30_000 // a sleeping server takes a while to wake
            try {
                if (connection.responseCode != 200) return Result.success() // the next round tries again
                val reply = connection.inputStream.bufferedReader().use { it.readText() }
                applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                    .putString("reply", reply)
                    .putString("city", city)
                    .putLong("at", System.currentTimeMillis())
                    .apply()
            } finally {
                connection.disconnect()
            }
            LunaWeatherWidgetProvider.refresh(applicationContext)
            Result.success()
        } catch (_: Exception) {
            Result.success() // no network: keep what there is
        }
    }

    companion object {
        const val PREFS = "luna_weather"
        private const val PERIODIC = "luna_weather"
        private const val NOW = "luna_weather_now"
        private const val FRESH = 10 * 60_000L

        /** Keeps the half-hourly job going, and asks at once if what is saved is old. */
        fun ensure(context: Context) {
            if (LunaWeatherWidgetProvider.ids(context).isEmpty()) return
            val network = Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()
            val work = WorkManager.getInstance(context)
            work.enqueueUniquePeriodicWork(
                PERIODIC, ExistingPeriodicWorkPolicy.KEEP,
                PeriodicWorkRequest.Builder(LunaWeatherWorker::class.java, 30, TimeUnit.MINUTES)
                    .setConstraints(network).build(),
            )
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val old = System.currentTimeMillis() - prefs.getLong("at", 0) > FRESH
            if (old || prefs.getString("city", null) != LunaData.load(context).city) {
                work.enqueueUniqueWork(
                    NOW, ExistingWorkPolicy.KEEP,
                    OneTimeWorkRequest.Builder(LunaWeatherWorker::class.java).setConstraints(network).build(),
                )
            }
        }

        fun cancel(context: Context) {
            WorkManager.getInstance(context).cancelUniqueWork(PERIODIC)
        }
    }
}
