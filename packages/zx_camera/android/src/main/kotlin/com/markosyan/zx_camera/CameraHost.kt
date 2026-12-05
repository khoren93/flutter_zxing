package com.markosyan.zx_camera

import android.content.Context
import android.hardware.camera2.CameraManager
import android.os.Handler
import android.os.Looper
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.lifecycle.awaitInstance
import io.flutter.view.TextureRegistry
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/** Answers the calls of Dart. On the main thread. */
internal class CameraHost(
    private val context: Context,
    private val textures: TextureRegistry,
    private val events: CameraEvents,
) : ZxCameraHostApi {
    val permission = Permission(context)

    private val devices = Devices(context)
    private val scope = CoroutineScope(Dispatchers.Main)
    private val cameras = mutableMapOf<Long, Camera>()
    private var watcher: CameraManager.AvailabilityCallback? = null

    /** The engine is gone. */
    fun detach() {
        watchDevices(false)
        closeAll()
        permission.cancel()
        scope.cancel()
    }

    override suspend fun reset() = closeAll()

    private fun closeAll() {
        val all = cameras.values.toList()
        cameras.clear()
        all.forEach { it.close() }
    }

    override suspend fun devices(): List<DeviceMessage> = pigeon { describe(provider()) }

    private fun describe(provider: ProcessCameraProvider): List<DeviceMessage> {
        val counts = mutableMapOf<FacingMessage, Int>()
        return devices.all(provider).map {
            val name = when (it.facing) {
                FacingMessage.BACK -> "Back camera"
                FacingMessage.FRONT -> "Front camera"
                FacingMessage.EXTERNAL -> "External camera"
            }
            val count = (counts[it.facing] ?: 0) + 1
            counts[it.facing] = count
            it.message(if (count == 1) name else "$name $count")
        }
    }

    override fun watchDevices(watch: Boolean) {
        val manager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
        watcher?.let(manager::unregisterAvailabilityCallback)
        watcher = null
        if (!watch) return
        // Also told when a camera is opened or closed.
        var known: List<DeviceMessage>? = null
        val callback = object : CameraManager.AvailabilityCallback() {
            private val self get() = this

            override fun onCameraAvailable(cameraId: String) = look()

            override fun onCameraUnavailable(cameraId: String) = look()

            fun look() {
                scope.launch {
                    val now = try {
                        describe(provider())
                    } catch (_: Exception) {
                        return@launch
                    }
                    if (watcher !== self) return@launch
                    if (known != null && known != now) events.devicesChanged(now)
                    known = now
                }
            }
        }
        watcher = callback
        manager.registerAvailabilityCallback(callback, Handler(Looper.getMainLooper()))
    }

    override fun checkPermission(): PermissionMessage = permission.check()

    override suspend fun requestPermission(): PermissionMessage = pigeon { permission.request() }

    override suspend fun openSettings() = pigeon { permission.openSettings() }

    override suspend fun open(camera: Long, message: OpenMessage): OpenedMessage = pigeon {
        if (!permission.isGranted) throw CameraError(ErrorMessage.PERMISSION_DENIED)
        val provider = provider()
        val device = devices.choose(provider, message.facing, message.device)
        val opened = Camera(context, camera, message, device, provider, textures, events) {
            cameras.remove(camera)?.close()
        }
        cameras[camera] = opened
        opened.opened
    }

    override suspend fun start(camera: Long, controls: ControlsMessage) =
        with(camera) { start(controls) }

    override suspend fun stop(camera: Long) = with(camera) { stop() }

    override suspend fun close(camera: Long) {
        cameras.remove(camera)?.close()
    }

    override fun setFrames(camera: Long, wanted: Boolean) {
        cameras[camera]?.setFrames(wanted)
    }

    override suspend fun setZoom(camera: Long, zoom: Double) = with(camera) { setZoom(zoom) }

    override suspend fun setTorch(camera: Long, on: Boolean) = with(camera) { setTorch(on) }

    override suspend fun setExposureOffset(camera: Long, offset: Double) =
        with(camera) { setExposureOffset(offset) }

    override suspend fun focusAt(camera: Long, point: PointMessage) =
        with(camera) { focusAt(point) }

    override suspend fun resetFocus(camera: Long) = with(camera) { resetFocus() }

    private suspend fun provider() = ProcessCameraProvider.awaitInstance(context)

    private suspend fun with(number: Long, call: suspend Camera.() -> Unit) = pigeon {
        val camera = cameras[number]
            ?: throw CameraError(ErrorMessage.FAILED, "The camera is not open.")
        camera.call()
    }

    private suspend fun <T> pigeon(call: suspend () -> T): T = try {
        call()
    } catch (error: CancellationException) {
        throw error
    } catch (error: Throwable) {
        throw CameraError.of(error).asPigeon()
    }
}
