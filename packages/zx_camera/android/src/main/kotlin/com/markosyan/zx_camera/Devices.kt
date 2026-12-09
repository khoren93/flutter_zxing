package com.markosyan.zx_camera

import android.content.Context
import android.graphics.ImageFormat
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.os.Build
import androidx.annotation.OptIn
import androidx.camera.camera2.interop.Camera2CameraInfo
import androidx.camera.camera2.interop.ExperimentalCamera2Interop
import androidx.camera.core.CameraInfo
import androidx.camera.core.CameraSelector
import androidx.camera.core.CameraUnavailableException
import androidx.camera.core.FocusMeteringAction
import androidx.camera.core.SurfaceOrientedMeteringPointFactory
import androidx.camera.lifecycle.ProcessCameraProvider
import kotlin.math.abs
import kotlin.math.roundToInt

/** A camera of the device. */
@OptIn(ExperimentalCamera2Interop::class)
internal class Device(val info: CameraInfo, private val manager: CameraManager) {
    private val camera2 = Camera2CameraInfo.from(info)

    val id: String = camera2.cameraId

    val facing: FacingMessage = when (info.lensFacing) {
        CameraSelector.LENS_FACING_BACK -> FacingMessage.BACK
        CameraSelector.LENS_FACING_FRONT -> FacingMessage.FRONT
        else -> FacingMessage.EXTERNAL
    }

    val isFront: Boolean get() = facing == FacingMessage.FRONT

    /** How far its frames are turned against the device. */
    val sensorRotation: Int get() = info.sensorRotationDegrees

    /** Whether times of frames are on the clock that goes on while the device sleeps. */
    val hasRealtimeClock: Boolean =
        camera2.getCameraCharacteristic(CameraCharacteristics.SENSOR_INFO_TIMESTAMP_SOURCE) ==
            CameraCharacteristics.SENSOR_INFO_TIMESTAMP_SOURCE_REALTIME

    val sizes: List<Mode> by lazy {
        val map = camera2.getCameraCharacteristic(
            CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP,
        )
        val format = ImageFormat.YUV_420_888
        map?.getOutputSizes(format).orEmpty().distinct().map {
            val duration = map!!.getOutputMinFrameDuration(format, it)
            Mode(it.width, it.height, if (duration > 0) 1e9 / duration else 0.0)
        }
    }

    val rates: List<Rates> by lazy {
        info.supportedFrameRateRanges.map { Rates(it.lower, it.upper) }
    }

    fun message(name: String = name(id)): DeviceMessage {
        val zoom = info.zoomState.value
        val exposure = info.exposureState
        val step = exposure.exposureCompensationStep.toDouble()
        val hasExposure = exposure.isExposureCompensationSupported
        val minZoom = zoom?.minZoomRatio?.toDouble() ?: 1.0
        val maxZoom = zoom?.maxZoomRatio?.toDouble() ?: 1.0
        return DeviceMessage(
            id = id,
            name = name,
            facing = facing,
            modes = ModeChoice.modes(sizes, rates),
            minZoom = minOf(minZoom, 1.0),
            maxZoom = maxOf(maxZoom, 1.0),
            lensZooms = lensZooms(minZoom, maxZoom),
            hasTorch = info.hasFlashUnit(),
            canFocus = canFocus,
            // Focus without a cancel holds; exposure is held where the device can.
            canLockFocus = canFocus,
            minExposureOffset =
                if (hasExposure) exposure.exposureCompensationRange.lower * step else 0.0,
            maxExposureOffset =
                if (hasExposure) exposure.exposureCompensationRange.upper * step else 0.0,
        )
    }

    private val canFocus: Boolean
        get() {
            val point = SurfaceOrientedMeteringPointFactory(1f, 1f).createPoint(0.5f, 0.5f)
            return info.isFocusMeteringSupported(
                FocusMeteringAction.Builder(point, FocusMeteringAction.FLAG_AF).build(),
            )
        }

    /** The lenses that the system shows as one camera, by what they show. */
    private fun lensZooms(min: Double, max: Double): List<Double> {
        val main = tangent(id)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P || main == null) return listOf(1.0)
        val lenses = characteristics(id)?.physicalCameraIds.orEmpty()
            .mapNotNull { tangent(it) }
            .map { main / it }
            .filter { it >= min - 0.05 && it <= max }
            .map { maxOf((it * 10).roundToInt() / 10.0, min) }
            // The same lens, with another mode of its sensor.
            .filter { abs(it - 1) > 0.15 }
        return (lenses + 1.0).distinct().sorted()
    }

    /** Half of the width a camera shows, at a distance of 1. */
    private fun tangent(id: String): Double? {
        val c = characteristics(id) ?: return null
        val focal = c.get(CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS)?.firstOrNull()
        val size = c.get(CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE)
        if (focal == null || size == null || focal <= 0 || size.width <= 0) return null
        return size.width / (2.0 * focal)
    }

    private fun characteristics(id: String): CameraCharacteristics? = try {
        manager.getCameraCharacteristics(id)
    } catch (_: Exception) {
        // Some devices do not tell about a lens.
        null
    }

    private fun name(id: String) = "Camera $id"
}

/** The cameras of the device. */
internal class Devices(context: Context) {
    private val manager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager

    /** The system's default one first. */
    fun all(provider: ProcessCameraProvider): List<Device> {
        val devices = provider.availableCameraInfos.map { Device(it, manager) }
        val first = main(provider, CameraSelector.DEFAULT_BACK_CAMERA)
            ?: main(provider, CameraSelector.DEFAULT_FRONT_CAMERA)
        return devices.sortedBy { if (it.id == first) 0 else 1 }
    }

    /** The one that was asked for. */
    fun choose(provider: ProcessCameraProvider, facing: FacingMessage?, id: String?): Device {
        val devices = all(provider)
        if (id != null) {
            return devices.firstOrNull { it.id == id }
                ?: throw CameraError(ErrorMessage.NOT_FOUND, "There is no camera $id.")
        }
        val main = when (facing) {
            FacingMessage.BACK -> main(provider, CameraSelector.DEFAULT_BACK_CAMERA)
            FacingMessage.FRONT -> main(provider, CameraSelector.DEFAULT_FRONT_CAMERA)
            else -> null
        }
        return devices.firstOrNull { it.id == main }
            ?: devices.firstOrNull { it.facing == facing }
            ?: devices.firstOrNull()
            ?: throw CameraError(ErrorMessage.NOT_FOUND, "There is no camera.")
    }

    @OptIn(ExperimentalCamera2Interop::class)
    private fun main(provider: ProcessCameraProvider, selector: CameraSelector): String? = try {
        Camera2CameraInfo.from(provider.getCameraInfo(selector)).cameraId
    } catch (_: IllegalArgumentException) {
        null
    } catch (_: CameraUnavailableException) {
        null
    }
}
