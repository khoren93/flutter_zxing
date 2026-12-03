package com.markosyan.zx_camera

import android.content.Context
import android.hardware.display.DisplayManager
import android.os.Handler
import android.os.Looper
import android.view.Display

/** How the screen is turned: android.view.Surface.ROTATION_. On the main thread. */
internal class ScreenRotation(
    context: Context,
    private val onChange: (Int) -> Unit,
) : DisplayManager.DisplayListener {
    private val manager = context.getSystemService(Context.DISPLAY_SERVICE) as DisplayManager

    var value = now()
        private set

    init {
        manager.registerDisplayListener(this, Handler(Looper.getMainLooper()))
    }

    fun end() = manager.unregisterDisplayListener(this)

    private fun now() = manager.getDisplay(Display.DEFAULT_DISPLAY)?.rotation ?: 0

    override fun onDisplayChanged(displayId: Int) {
        val rotation = now()
        if (rotation != value) {
            value = rotation
            onChange(rotation)
        }
    }

    override fun onDisplayAdded(displayId: Int) = Unit

    override fun onDisplayRemoved(displayId: Int) = Unit
}
