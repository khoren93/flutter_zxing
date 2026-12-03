package com.markosyan.zx_camera

import kotlin.math.abs

/** Brings the times of frames to the clock of the core, which stops while the device sleeps. */
internal class FrameClock(private val isRealtime: Boolean) {
    /** Some cameras keep to a clock of their own: the time of arrival is better. */
    private var isBelievable = true

    /** All in nanoseconds. [now] is on the clock of the core, [realtime] on the one that goes on. */
    fun time(timestamp: Long, now: Long, realtime: Long): Long {
        val time = if (isRealtime) timestamp - (realtime - now) else timestamp
        if (abs(now - time) > BELIEVABLE) isBelievable = false
        return if (isBelievable) time else now
    }

    private companion object {
        const val BELIEVABLE = 2_000_000_000L
    }
}
