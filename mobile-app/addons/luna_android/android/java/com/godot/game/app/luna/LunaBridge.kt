package com.godot.game.app.luna

import android.content.Context

/** The one entry point, also for the app itself (scripts/android_bridge.gd). */
object LunaBridge {
    @JvmStatic
    fun sync(context: Context) {
        val app = context.applicationContext
        LunaNotifications.run(app)
        LunaClockWidgetProvider.refresh(app)
        LunaWeatherWidgetProvider.refresh(app)
        LunaWeatherWorker.ensure(app)
    }
}
