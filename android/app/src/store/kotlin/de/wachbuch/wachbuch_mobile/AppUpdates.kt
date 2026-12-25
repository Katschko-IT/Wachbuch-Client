package de.wachbuch.wachbuch_mobile

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger

/** Varianten „internal“ und „production“ (Google Play): kein Selbst-Update, kein Installationsrecht. */
object AppUpdates {
    @Suppress("UNUSED_PARAMETER")
    fun register(context: Context, messenger: BinaryMessenger) = Unit
}
