package com.godot.game.app.luna

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews
import com.godot.game.app.R
import org.json.JSONObject

/** Luna, the weather saved by LunaWeatherWorker, and today's reminder if there is one. */
class LunaWeatherWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        manager.updateAppWidget(ids, views(context))
        LunaWeatherWorker.ensure(context)
    }

    override fun onDisabled(context: Context) = LunaWeatherWorker.cancel(context)

    companion object {
        private const val TOO_OLD = 3 * 3_600_000L
        private val ICONS = mapOf(
            "clear" to "☀️", "cloudy" to "☁️", "fog" to "🌫️", "rain" to "🌧️", "snow" to "❄️", "storm" to "⛈️",
        )

        fun ids(context: Context): IntArray = AppWidgetManager.getInstance(context)
            .getAppWidgetIds(ComponentName(context, LunaWeatherWidgetProvider::class.java))

        fun refresh(context: Context) {
            val ids = ids(context)
            if (ids.isNotEmpty()) AppWidgetManager.getInstance(context).updateAppWidget(ids, views(context))
        }

        private fun views(context: Context): RemoteViews {
            val data = LunaData.load(context)
            val prefs = context.getSharedPreferences(LunaWeatherWorker.PREFS, Context.MODE_PRIVATE)
            val saved = prefs.getString("reply", null)
            val at = prefs.getLong("at", 0)
            val fresh = saved != null && prefs.getString("city", null) == data.city &&
                System.currentTimeMillis() - at < TOO_OLD
            var temperature = "--°"
            var place = data.pick("Περιμένω τον καιρό...", "Waiting for the weather...")
            var sky = ""
            if (fresh) {
                try {
                    val reply = JSONObject(saved!!)
                    val language = if (data.english) "en" else "el"
                    val icon = ICONS[reply.getString("condition")] ?: "☁️"
                    temperature = "$icon ${Math.round(reply.getDouble("temperature"))}°C"
                    place = reply.getJSONObject("city").getString(language)
                    sky = reply.getJSONObject("description").getString(language) + " · " + LunaData.time(at)
                } catch (_: Exception) {
                    // a reply in an unexpected shape shows as waiting
                }
            }
            val due = data.today()
            val line = if (due != null) {
                "🔔 ${LunaData.time(due.at)} ${due.title}"
            } else {
                data.pick("Γαβ! Πάμε βόλτα;", "Woof! Walkies?")
            }
            return RemoteViews(context.packageName, R.layout.luna_widget_weather).apply {
                setTextViewText(R.id.luna_temperature, temperature)
                setTextViewText(R.id.luna_place, place)
                setTextViewText(R.id.luna_sky, sky)
                setTextViewText(R.id.luna_line, line)
                setOnClickPendingIntent(R.id.luna_root, LunaData.openApp(context))
            }
        }
    }
}
