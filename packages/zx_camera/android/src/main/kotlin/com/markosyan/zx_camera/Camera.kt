package com.markosyan.zx_camera

import android.content.Context
import android.hardware.camera2.CameraManager
import android.os.Handler
import android.os.Looper
import android.hardware.camera2.CaptureRequest
import android.util.Range
import android.util.Size
import androidx.annotation.OptIn
import androidx.camera.camera2.interop.Camera2CameraControl
import androidx.camera.camera2.interop.Camera2Interop
import androidx.camera.camera2.interop.CaptureRequestOptions
import androidx.camera.camera2.interop.ExperimentalCamera2Interop
import androidx.camera.core.CameraControl
import androidx.camera.core.CameraState
import androidx.camera.core.ExtendableBuilder
import androidx.camera.core.FocusMeteringAction
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.Preview
import androidx.camera.core.SurfaceOrientedMeteringPointFactory
import androidx.camera.core.TorchState
import androidx.camera.core.UseCase
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.concurrent.futures.await
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.LifecycleRegistry
import androidx.lifecycle.Observer
import com.google.common.util.concurrent.ListenableFuture
import io.flutter.view.TextureRegistry
import java.util.concurrent.TimeUnit
import kotlin.math.roundToInt
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.TimeoutCancellationException
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeout
import kotlinx.coroutines.withTimeoutOrNull

/** An open camera. On the main thread. Does not turn it on yet. */
internal class Camera(
    context: Context,
    private val number: Long,
    private val message: OpenMessage,
    private val device: Device,
    private val provider: ProcessCameraProvider,
    registry: TextureRegistry,
    private val events: CameraEvents,
    private val onDisposed: () -> Unit,
) : LifecycleOwner {
    override val lifecycle = LifecycleRegistry(this)

    private val main = ContextCompat.getMainExecutor(context)
    private val scope = CoroutineScope(Dispatchers.Main)
    private val mirrored = when (message.mirror) {
        MirrorMessage.FRONT -> device.isFront
        MirrorMessage.ALWAYS -> true
        MirrorMessage.NEVER -> false
    }
    private val screen = ScreenRotation(context, ::onScreen)
    private val texture: PreviewTexture?
    private val analysis: ImageAnalysis
    private val preview: Preview?
    private var camera: androidx.camera.core.Camera
    private val useCases: Array<UseCase>
    private val manager = context.getSystemService(CameraManager::class.java)

    /** Watches for the camera to be free, while another user of CameraX in the app has it. */
    private var watcher: CameraManager.AvailabilityCallback? = null
    private val frames: FrameOutput
    private var size: Size

    private var isOn = false
    private var isClosed = false
    private var interruption: InterruptionMessage? = null

    /** Whether the system has begun to open it since it was turned on. */
    private var hasOpened = false

    /** What Dart thinks the torch is. */
    private var torch = false

    /** Completes when there are frames, or when there is something in their way. */
    private var started: CompletableDeferred<Unit>? = null

    /** Whether the frames output has an analyzer. */
    private var isAnalyzing = false

    /** Looks whether Dart has gone, while there are no frames to tell. */
    private var disposalCheck: Job? = null

    private val control: CameraControl get() = camera.cameraControl

    private val stateObserver = Observer<CameraState>(::onState)
    private val torchObserver = Observer<Int> { checkTorch() }

    init {
        lifecycle.currentState = Lifecycle.State.CREATED
        var bound: List<UseCase> = emptyList()
        var surface: PreviewTexture? = null
        try {
            surface = if (message.preview) PreviewTexture(registry, main) else null
            val selector = selector()
            val rates = rates()
            analysis = ImageAnalysis.Builder()
                .setResolutionSelector(selector)
                // With the other strategy a frame waits for the one before to be closed.
                .setBackpressureStrategy(ImageAnalysis.STRATEGY_BLOCK_PRODUCER)
                .setImageQueueDepth(FrameOutput.BUFFERS)
                .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_YUV_420_888)
                .also { setRates(it, rates) }
                .build()
            preview = surface?.let { texture ->
                Preview.Builder()
                    .setResolutionSelector(selector)
                    .also { setRates(it, rates) }
                    .build()
                    .also { it.setSurfaceProvider(main, texture) }
            }
            bound = listOfNotNull(preview, analysis)
            useCases = bound.toTypedArray()
            camera = provider.bindToLifecycle(this, device.info.cameraSelector, *useCases)
            size = analysis.resolutionInfo?.resolution
                ?: throw CameraError(ErrorMessage.FAILED, "The camera has no frames.")
            frames = FrameOutput(
                session = message.session,
                mirrored = mirrored,
                hasRealtimeClock = device.hasRealtimeClock,
                width = size.width,
                height = size.height,
                onFirst = { main.execute(::onFrames) },
                onSize = { width, height -> main.execute { onSize(Size(width, height)) } },
                onDisposed = { main.execute(onDisposed) },
            )
        } catch (error: Exception) {
            provider.unbind(*bound.toTypedArray())
            lifecycle.currentState = Lifecycle.State.DESTROYED
            screen.end()
            surface?.release()
            throw if (error is IllegalArgumentException) {
                CameraError(ErrorMessage.UNSUPPORTED, error.message)
            } else {
                error
            }
        }
        texture = surface
        frames.rotation = rotation
        updateAnalyzer()
        camera.cameraInfo.cameraState.observeForever(stateObserver)
        camera.cameraInfo.torchState.observeForever(torchObserver)
    }

    /** The sizes in the order in which CameraX tries them. */
    private fun selector(): ResolutionSelector {
        val (width, height) = ModeChoice
            .sorted(
                device.sizes, message.width.toInt(), message.height.toInt(),
            ) { Pair(it.width, it.height) }
            .firstOrNull()
            ?: throw CameraError(ErrorMessage.UNSUPPORTED, "The camera has no frames.")
        return ResolutionSelector.Builder()
            .setResolutionFilter { sizes, _ ->
                ModeChoice.sorted(sizes, width, height) { Pair(it.width, it.height) }
            }
            .build()
    }

    private fun rates(): Rates? {
        val size = ModeChoice
            .sorted(
                device.sizes, message.width.toInt(), message.height.toInt(),
            ) { Pair(it.width, it.height) }
            .firstOrNull()
        val limit = size?.maxRate?.takeIf { it > 0 } ?: Double.MAX_VALUE
        return ModeChoice.rates(device.rates, message.minFrameRate, message.maxFrameRate, limit)
    }

    /** Otherwise the camera chooses for itself, and slows down where it is not bright. */
    @OptIn(ExperimentalCamera2Interop::class)
    private fun setRates(builder: ExtendableBuilder<*>, rates: Rates?) {
        if (rates != null) {
            Camera2Interop.Extender(builder).setCaptureRequestOption(
                CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE, Range(rates.min, rates.max),
            )
        }
    }

    /** What it was opened as. */
    val opened: OpenedMessage get() = OpenedMessage(device.message(), view)

    private val view: ViewMessage
        get() = ViewMessage(
            width = size.width.toLong(),
            height = size.height.toLong(),
            rotation = rotation.toLong(),
            mirrored = mirrored,
            texture = texture?.id,
            textureRotation = texture?.let {
                Rotation.ofTexture(
                    it.isUpright, device.sensorRotation, screen.value * 90, device.isFront,
                ).toLong()
            } ?: 0,
            textureMirrored =
                texture != null &&
                    Rotation.mirrorsTexture(texture.isUpright, device.isFront, mirrored),
        )

    private val rotation: Int
        get() = Rotation.ofFrames(device.sensorRotation, screen.value * 90, device.isFront)

    private fun onScreen(@Suppress("UNUSED_PARAMETER") rotation: Int) {
        if (isClosed) return
        frames.rotation = this.rotation
        events.viewChanged(number, view)
    }

    private fun onSize(size: Size) {
        if (isClosed) return
        this.size = size
        events.viewChanged(number, view)
    }

    // On and off.

    suspend fun start(controls: ControlsMessage) {
        val start = CompletableDeferred<Unit>()
        started = start
        isOn = true
        hasOpened = false
        interruption = null
        torch = false
        frames.start()
        expectFrames()
        if (!provider.isBound(analysis)) bindAgain()
        // Not shown at another zoom first, if the camera takes it this early.
        control.setZoomRatio(controls.zoom.toFloat())
        lifecycle.currentState = Lifecycle.State.RESUMED
        try {
            withTimeout(PATIENCE_MS) { start.await() }
            if (isOn && interruption == null) apply(controls)
        } catch (_: TimeoutCancellationException) {
            turnOff()
            throw CameraError(ErrorMessage.FAILED, "The camera delivers no frames.")
        } catch (error: CameraError) {
            turnOff()
            throw error
        } finally {
            if (started === start) started = null
        }
    }

    /** It runs without what it refuses. */
    private fun apply(controls: ControlsMessage) {
        val device = opened.device
        val done = { name: String, call: suspend () -> Unit ->
            scope.launch {
                try {
                    call()
                } catch (error: Exception) {
                    android.util.Log.d("zx_camera", "$name: $error")
                }
            }
        }
        if (device.minZoom < device.maxZoom) done("zoom") { setZoom(controls.zoom) }
        if (controls.torch) done("torch") { setTorch(true) }
        if (controls.exposureOffset != 0.0) {
            done("exposure") { setExposureOffset(controls.exposureOffset) }
        }
        controls.focus?.let { done("focus") { focusAt(it, controls.lockFocus) } }
        // A lock that ended while the camera was off.
        if (!controls.lockFocus && exposureLocked) {
            done("exposure lock") { lockExposure(false) }
        }
    }

    fun stop() {
        turnOff()
        started?.complete(Unit)
    }

    private fun turnOff() {
        unwatch()
        isOn = false
        interruption = null
        frames.stop()
        updateAnalyzer()
        lifecycle.currentState = Lifecycle.State.CREATED
    }

    fun setFrames(wanted: Boolean) {
        frames.wanted = wanted
        updateAnalyzer()
    }

    private fun expectFrames() {
        frames.expect()
        updateAnalyzer()
    }

    private fun unexpectFrames() {
        frames.unexpect()
        updateAnalyzer()
    }

    /**
     * The camera fills the frames output only while frames are wanted: by a task, or here, to know
     * that the camera runs. Without an analyzer CameraX takes the output out of its requests and
     * leaves the session as it is, so the preview goes on without a pause. Without a preview the
     * output is all there is: it stays.
     *
     * Frames tell when Dart has gone. While none come, that is looked for.
     */
    private fun updateAnalyzer() {
        val needed = !isClosed && (frames.wanted || frames.isExpected || preview == null)
        if (needed != isAnalyzing) {
            isAnalyzing = needed
            if (needed) analysis.setAnalyzer(frames.executor, frames) else analysis.clearAnalyzer()
        }
        if (isClosed || (needed && isOn && interruption == null)) {
            disposalCheck?.cancel()
            disposalCheck = null
        } else if (disposalCheck == null) {
            disposalCheck = scope.launch {
                while (!frames.isDisposed()) delay(DISPOSAL_CHECK_MS)
                onDisposed()
            }
        }
    }

    /** [isEngineGone]: nothing of the engine can be released later. */
    fun close(isEngineGone: Boolean = false) {
        if (isClosed) return
        isClosed = true
        stop()
        unwatch()
        camera.cameraInfo.cameraState.removeObserver(stateObserver)
        camera.cameraInfo.torchState.removeObserver(torchObserver)
        analysis.clearAnalyzer()
        isAnalyzing = false
        // Not all: the app may have opened another camera without this plugin.
        provider.unbind(*useCases)
        lifecycle.currentState = Lifecycle.State.DESTROYED
        frames.end()
        screen.end()
        texture?.release(now = isEngineGone)
        scope.cancel()
    }

    // What happens to it.

    private fun onFrames() {
        if (!isOn) return
        if (interruption != null) {
            unwatch()
            interruption = null
            torch = false
            events.interrupted(number, null)
        }
        started?.complete(Unit)
        updateAnalyzer()
    }

    private fun onState(state: CameraState) {
        if (!isOn) return
        if (state.type == CameraState.Type.OPENING || state.type == CameraState.Type.OPEN) {
            hasOpened = true
        }
        when (state.error?.code) {
            null -> when {
                // Something else of the app that uses CameraX took the camera.
                state.type == CameraState.Type.CLOSED && hasOpened ->
                    interrupt(InterruptionMessage.IN_USE)
                state.type == CameraState.Type.PENDING_OPEN -> awaitOpening()
                interruption != null && state.type == CameraState.Type.OPEN -> expectFrames()
            }
            CameraState.ERROR_CAMERA_IN_USE, CameraState.ERROR_MAX_CAMERAS_IN_USE ->
                interrupt(InterruptionMessage.IN_USE)
            // CameraX tries again by itself.
            CameraState.ERROR_OTHER_RECOVERABLE_ERROR ->
                if (interruption != null) unexpectFrames()
            CameraState.ERROR_CAMERA_DISABLED ->
                fail(CameraError(ErrorMessage.PERMISSION_DENIED, "The camera is disabled."))
            CameraState.ERROR_CAMERA_REMOVED ->
                fail(CameraError(ErrorMessage.DISCONNECTED, "The camera was removed."))
            CameraState.ERROR_STREAM_CONFIG ->
                fail(CameraError(ErrorMessage.UNSUPPORTED, "The camera refuses the streams."))
            else ->
                fail(CameraError(ErrorMessage.FAILED, "Camera error ${state.error?.code}."))
        }
    }

    /** It is the case for a moment while another camera of the app closes. */
    private fun awaitOpening() {
        scope.launch {
            delay(OPENING_DELAY_MS)
            val state = camera.cameraInfo.cameraState.value
            if (isOn && state?.type == CameraState.Type.PENDING_OPEN) {
                interrupt(InterruptionMessage.IN_USE)
            }
        }
    }

    private fun interrupt(interruption: InterruptionMessage) {
        // Frames that were on their way do not end it.
        unexpectFrames()
        if (this.interruption != interruption) {
            this.interruption = interruption
            events.interrupted(number, interruption)
            updateAnalyzer()
        }
        if (interruption == InterruptionMessage.IN_USE) watch()
        started?.complete(Unit)
    }

    /**
     * Another user of CameraX in the app, such as the camera plugin, may unbind all use cases, ours
     * too: they come back when the camera is free. CameraX itself gives it back in other cases.
     */
    private fun watch() {
        if (watcher != null) return
        val callback = object : CameraManager.AvailabilityCallback() {
            override fun onCameraAvailable(cameraId: String) {
                if (watcher !== this || cameraId != device.id) return
                if (isOn && !isClosed && !provider.isBound(analysis)) bindAgain()
            }
        }
        watcher = callback
        manager.registerAvailabilityCallback(callback, Handler(Looper.getMainLooper()))
    }

    private fun unwatch() {
        watcher?.let(manager::unregisterAvailabilityCallback)
        watcher = null
    }

    private fun bindAgain() {
        val before = camera
        try {
            camera = provider.bindToLifecycle(this, device.info.cameraSelector, *useCases)
        } catch (error: Exception) {
            fail(CameraError(ErrorMessage.FAILED, "The camera cannot be bound again: $error"))
            return
        }
        if (camera !== before) {
            before.cameraInfo.cameraState.removeObserver(stateObserver)
            before.cameraInfo.torchState.removeObserver(torchObserver)
            camera.cameraInfo.cameraState.observeForever(stateObserver)
            camera.cameraInfo.torchState.observeForever(torchObserver)
        }
        if (interruption != null) expectFrames()
    }

    /** Nothing comes of it any more until Dart closes it. */
    private fun fail(error: CameraError) {
        val start = started
        if (start != null && start.isActive) {
            start.completeExceptionally(error)
        } else {
            turnOff()
            events.failed(number, error)
        }
    }

    /** Not at once: it changes a little after it was told to. */
    private fun checkTorch() {
        scope.launch {
            delay(TORCH_DELAY_MS)
            val now = camera.cameraInfo.torchState.value == TorchState.ON
            if (isOn && interruption == null && started == null && now != torch) {
                torch = now
                events.torchChanged(number, now)
            }
        }
    }

    // Controls.

    suspend fun setZoom(zoom: Double) = settle(control.setZoomRatio(zoom.toFloat()))

    suspend fun setTorch(on: Boolean) {
        val before = torch
        torch = on
        try {
            settle(control.enableTorch(on))
        } catch (error: Exception) {
            torch = before
            throw error
        }
    }

    suspend fun setExposureOffset(offset: Double) {
        val exposure = camera.cameraInfo.exposureState
        val step = exposure.exposureCompensationStep.toDouble()
        if (!exposure.isExposureCompensationSupported || step <= 0) return
        val range = exposure.exposureCompensationRange
        val index = (offset / step).roundToInt().coerceIn(range.lower, range.upper)
        settle(control.setExposureCompensationIndex(index))
    }

    /**
     * For a few seconds; does not wait until it is sharp. With [lock], until the next call of this
     * or [resetFocus]: focus stays where it was found, and exposure where it was when it was.
     */
    suspend fun focusAt(point: PointMessage, lock: Boolean = false) {
        val turn = ++focusTurn
        // Exposure follows the new point first.
        lockExposure(false)
        val metering = SurfaceOrientedMeteringPointFactory(1f, 1f, analysis)
            .createPoint(point.x.toFloat(), point.y.toFloat())
        val action = FocusMeteringAction
            .Builder(metering, FocusMeteringAction.FLAG_AF or FocusMeteringAction.FLAG_AE)
            .apply {
                if (lock) {
                    disableAutoCancel()
                } else {
                    setAutoCancelDuration(FOCUS_SECONDS, TimeUnit.SECONDS)
                }
            }
            .build()
        val focusing = control.startFocusAndMetering(action)
        if (!lock) return
        try {
            withTimeoutOrNull(LOCK_WAIT_MS) { focusing.await() }
        } catch (_: CameraControl.OperationCanceledException) {
            // A newer call, or the camera went off.
            return
        }
        if (turn == focusTurn && isOn) lockExposure(true)
    }

    suspend fun resetFocus() {
        ++focusTurn
        lockExposure(false)
        settle(control.cancelFocusAndMetering())
    }

    /** Counts the calls about focus, so that an older one does not lock after a newer one. */
    private var focusTurn = 0

    private var exposureLocked = false

    @OptIn(ExperimentalCamera2Interop::class)
    private suspend fun lockExposure(lock: Boolean) {
        if (lock == exposureLocked) return
        exposureLocked = lock
        val options = CaptureRequestOptions.Builder()
            .setCaptureRequestOption(CaptureRequest.CONTROL_AE_LOCK, lock)
            .build()
        settle(Camera2CameraControl.from(control).setCaptureRequestOptions(options))
    }

    /**
     * Waits until the camera has accepted it, or a while: exposure completes only when the camera
     * has found it, which may be never. A newer value may have taken its place.
     */
    private suspend fun settle(future: ListenableFuture<*>) {
        try {
            withTimeoutOrNull(SETTLE_MS) { future.await() }
        } catch (error: CameraControl.OperationCanceledException) {
            if (isOn && interruption == null) {
                android.util.Log.d("zx_camera", "$error")
            }
        }
    }

    private companion object {
        /** How long to wait for the first frame. */
        const val PATIENCE_MS = 15_000L
        const val TORCH_DELAY_MS = 500L
        const val SETTLE_MS = 1_000L
        const val OPENING_DELAY_MS = 1_000L
        const val FOCUS_SECONDS = 5L

        /** How long a lock waits for focus before it holds exposure. */
        const val LOCK_WAIT_MS = 3_000L
        const val DISPOSAL_CHECK_MS = 1_000L
    }
}
