package com.godot.game.app.luna

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews
import com.godot.game.app.R
import java.util.Calendar

/** Luna, a clock that the system keeps running, and today's reminder or a cheerful line. */
class LunaClockWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        manager.updateAppWidget(ids, views(context))
    }

    companion object {
        private val LINES = listOf(
            "Γαβ! Να έχεις μια υπέροχη μέρα!" to "Woof! Have a lovely day!",
            "Μια βόλτα θα ήταν ό,τι πρέπει!" to "A walk would be just the thing!",
            "Χάδια στην κοιλίτσα, παρακαλώ!" to "Belly rubs, please!",
            "Έφερες καμία μπάλα;" to "Did you bring a ball?",
            "Μην ξεχάσεις το νεράκι σου!" to "Don't forget to drink some water!",
            "Η ουρίτσα μου κουνιέται για σένα!" to "My little tail is wagging for you!",
            "Πρώτα το φαγητό, μετά η βόλτα!" to "Food first, then walkies!",
        )

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, LunaClockWidgetProvider::class.java))
            if (ids.isNotEmpty()) manager.updateAppWidget(ids, views(context))
        }

        private fun views(context: Context): RemoteViews {
            val data = LunaData.load(context)
            val due = data.today()
            val line = if (due != null) {
                "🔔 ${LunaData.time(due.at)} ${due.title}"
            } else {
                val (el, en) = LINES[Calendar.getInstance().get(Calendar.DAY_OF_YEAR) % LINES.size]
                data.pick(el, en)
            }
            return RemoteViews(context.packageName, R.layout.luna_widget_clock).apply {
                setTextViewText(R.id.luna_line, line)
                setOnClickPendingIntent(R.id.luna_root, LunaData.openApp(context))
            }
        }
    }
}
