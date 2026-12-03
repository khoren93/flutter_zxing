package com.markosyan.zx_camera

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/** Tells Dart what happens, in order. On the main thread. */
internal class CameraEvents(private val api: ZxCameraFlutterApi) {
    private val scope = CoroutineScope(Dispatchers.Main)

    fun devicesChanged(devices: List<DeviceMessage>) = send { devicesChanged(devices) }

    fun viewChanged(camera: Long, view: ViewMessage) = send { viewChanged(camera, view) }

    fun interrupted(camera: Long, interruption: InterruptionMessage?) =
        send { interrupted(camera, interruption) }

    fun torchChanged(camera: Long, on: Boolean) = send { torchChanged(camera, on) }

    fun failed(camera: Long, error: CameraError) =
        send { failed(camera, error.error, error.message) }

    /** At once. Errors mean that nobody listens, as after a hot restart. */
    private fun send(message: suspend ZxCameraFlutterApi.() -> Unit) {
        scope.launch(start = CoroutineStart.UNDISPATCHED) {
            try {
                api.message()
            } catch (_: FlutterError) {
            }
        }
    }
}
