package com.markosyan.zx_camera

import androidx.camera.core.Preview
import androidx.camera.core.SurfaceRequest
import io.flutter.view.TextureRegistry
import java.util.concurrent.Executor

/** The texture that the camera draws the preview on. On the main thread. */
internal class PreviewTexture(registry: TextureRegistry, private val main: Executor) :
    Preview.SurfaceProvider {
    private val producer = registry.createSurfaceProducer()
    private var request: SurfaceRequest? = null

    /** The surfaces that the camera uses. */
    private var used = 0
    private var isReleased = false
    private var hasProducer = true

    /** Its number. */
    val id: Long get() = producer.id()

    /** Whether the picture is turned and mirrored as the camera tells: see [Rotation]. */
    val isUpright: Boolean get() = producer.handlesCropAndRotation()

    init {
        producer.setCallback(
            object : TextureRegistry.SurfaceProducer.Callback {
                // The camera asks for one when it needs it.
                override fun onSurfaceAvailable() = Unit

                override fun onSurfaceCleanup() {
                    request?.invalidate()
                }
            },
        )
    }

    override fun onSurfaceRequested(request: SurfaceRequest) {
        if (isReleased) {
            request.willNotProvideSurface()
            return
        }
        this.request = request
        producer.setSize(request.resolution.width, request.resolution.height)
        val surface = producer.forcedNewSurface
        used++
        request.provideSurface(surface, main) {
            used--
            // The surface is the producer's when it was not used.
            if (it.resultCode != SurfaceRequest.Result.RESULT_SURFACE_ALREADY_PROVIDED) {
                surface.release()
            }
            if (isReleased && used == 0) releaseProducer()
        }
    }

    /**
     * When the camera does not draw on it any more, or [now]: the texture is of the engine, and
     * cannot be released when that has gone.
     */
    fun release(now: Boolean = false) {
        isReleased = true
        request = null
        if (used == 0 || now) releaseProducer()
    }

    private fun releaseProducer() {
        if (!hasProducer) return
        hasProducer = false
        producer.release()
    }
}
