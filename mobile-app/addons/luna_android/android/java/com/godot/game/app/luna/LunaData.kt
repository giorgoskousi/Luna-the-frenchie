package com.godot.game.app.luna

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import org.json.JSONObject
import java.io.File
import java.util.Calendar

/** What the widgets and notifications need from the app's save file (scripts/local_store.gd). */
class LunaData private constructor(private val root: JSONObject) {
    /** A reminder at one of its times, in milliseconds. */
    data class Due(val id: Int, val title: String, val note: String, val at: Long)

    val english = root.optJSONObject("settings")?.optString("language") == "en"
    val city: String = root.optJSONObject("settings")?.optString("weather_city").orEmpty().ifEmpty { "Athens" }

    fun pick(el: String, en: String) = if (english) en else el

    /** Whether the app has already rung for it today. */
    fun rang(id: Int, at: Long): Boolean =
        root.optJSONObject("notified")?.optString(id.toString()) == day(at)

    /** Every time a reminder falls within from < time <= to, earliest first. */
    fun occurrences(from: Long, to: Long): List<Due> {
        val found = mutableListOf<Due>()
        val saved = root.optJSONArray("reminders")
        for (i in 0 until (saved?.length() ?: 0)) {
            val item = saved!!.optJSONObject(i) ?: continue
            add(
                found, from, to, item.optInt("id"), item.optString("title"), item.optString("note"),
                item.optString("day"), item.optInt("hour"), item.optInt("minute"), item.optBoolean("yearly"),
            )
        }
        // Everybody has Luna's birthday; it is not in the file.
        add(found, from, to, 0, pick("Γενέθλια της Luna 🎂", "Luna's birthday 🎂"), "", "2023-08-14", 10, 0, true)
        return found.sortedBy { it.at }
    }

    /** Today's next reminder, or the last one if all have passed. */
    fun today(): Due? {
        val now = System.currentTimeMillis()
        val all = occurrences(midnight(0) - 1, midnight(1) - 1)
        return all.firstOrNull { it.at >= now } ?: all.lastOrNull()
    }

    private fun add(
        list: MutableList<Due>, from: Long, to: Long, id: Int, title: String, note: String,
        day: String, hour: Int, minute: Int, yearly: Boolean,
    ) {
        val parts = day.split("-").mapNotNull { it.toIntOrNull() }
        if (parts.size != 3) return
        val (year, month, number) = parts
        val years = if (yearly) maxOf(year, yearOf(from))..yearOf(to) else year..year
        for (each in years) {
            val at = Calendar.getInstance().apply {
                clear()
                set(each, month - 1, 1, hour, minute)
                // 29 February becomes the 28th in other years.
                set(Calendar.DAY_OF_MONTH, minOf(number, getActualMaximum(Calendar.DAY_OF_MONTH)))
            }.timeInMillis
            if (at > from && at <= to) list.add(Due(id, title, note, at))
        }
    }

    companion object {
        fun load(context: Context): LunaData {
            val root = try {
                JSONObject(File(context.filesDir, "save_data.json").readText())
            } catch (_: Exception) {
                JSONObject() // not saved yet, or unreadable
            }
            return LunaData(root)
        }

        /** The start of today (0), tomorrow (1) and so on. */
        fun midnight(days: Int): Long = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            add(Calendar.DAY_OF_MONTH, days)
        }.timeInMillis

        fun time(at: Long): String = Calendar.getInstance().run {
            timeInMillis = at
            "%02d:%02d".format(get(Calendar.HOUR_OF_DAY), get(Calendar.MINUTE))
        }

        fun openApp(context: Context): PendingIntent {
            val intent = context.packageManager.getLaunchIntentForPackage(context.packageName) ?: Intent()
            return PendingIntent.getActivity(
                context, 0, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        }

        private fun yearOf(at: Long) = Calendar.getInstance().run {
            timeInMillis = at
            get(Calendar.YEAR)
        }

        private fun day(at: Long) = Calendar.getInstance().run {
            timeInMillis = at
            "%04d-%02d-%02d".format(get(Calendar.YEAR), get(Calendar.MONTH) + 1, get(Calendar.DAY_OF_MONTH))
        }
    }
}
