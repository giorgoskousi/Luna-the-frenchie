package com.godot.game.app.luna

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** The alarm set by LunaNotifications. */
class LunaAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = LunaBridge.sync(context)
}

/** Alarms are lost at a restart or an update, and move with the clock: set them again. */
class LunaBootReceiver : BroadcastReceiver() {
    private val actions = setOf(
        Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED,
        Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED,
    )

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action in actions) LunaBridge.sync(context)
    }
}
