package com.markosyan.zx_camera

import android.os.SystemClock
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import java.util.concurrent.Executors

/**
 * Passes the frames of a camera to the core. [onFirst], [onSize] and [onDisposed] are called on the
 * thread of frames, the rest of it on the main thread.
 */
internal class FrameOutput(
    private val session: Long,
    private val mirrored: Boolean,
    hasRealtimeClock: Boolean,
    private var width: Int,
    private var height: Int,
    private val onFirst: () -> Unit,
    private val onSize: (width: Int, height: Int) -> Unit,
    private val onDisposed: () -> Unit,
) : ImageAnalysis.Analyzer {
    val executor = Executors.newSingleThreadExecutor { Thread(it, "zx_camera frames") }

    @Volatile
    var rotation = 0

    /** Whether a task wants frames: only then they go to the core. */
    @Volatile
    var wanted = true

    @Volatile
    private var isOn = false

    /** Whether [onFirst] is to be called. */
    @Volatile
    var isExpected = false
        private set

    // Of the thread of frames.
    private val clock = FrameClock(hasRealtimeClock)
    private var isEnded = false

    fun start() {
        Core.start(session, MAX_FRAMES)
        isOn = true
    }

    fun stop() {
        isExpected = false
        isOn = false
        Core.stop(session)
    }

    /** Calls [onFirst] when a frame comes. */
    fun expect() {
        isExpected = true
    }

    fun unexpect() {
        isExpected = false
    }

    /** Whether the core wants no frames any more, for when it is not given any. */
    fun isDisposed() = Core.isDisposed(session)

    /** The last call. */
    fun end() {
        executor.execute {
            isEnded = true
            Core.end(session)
        }
        executor.shutdown()
    }

    override fun analyze(image: ImageProxy) {
        if (!isOn || isEnded) {
            image.close()
            return
        }
        if (image.width != width || image.height != height) {
            width = image.width
            height = image.height
            onSize(width, height)
        }
        if (wanted) {
            submit(image)
        } else {
            image.close()
        }
        if (isExpected) {
            isExpected = false
            onFirst()
        }
    }

    private fun submit(image: ImageProxy) {
        val (y, u, v) = image.planes
        val result = Core.submit(
            session, image, y.buffer, u.buffer, v.buffer, y.rowStride, u.rowStride, v.rowStride,
            y.pixelStride, u.pixelStride, v.pixelStride, width, height, rotation, mirrored,
            clock.time(
                image.imageInfo.timestamp, System.nanoTime(), SystemClock.elapsedRealtimeNanos(),
            ),
        )
        if (result == Core.DISPOSED) {
            isOn = false
            onDisposed()
        }
    }

    companion object {
        /** The buffers of the camera. */
        const val BUFFERS = 8

        /** The most buffers that the tasks of an app hold: the rest is for the camera. */
        private const val MAX_FRAMES = BUFFERS - 3
    }
}
