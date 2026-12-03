package com.markosyan.zx_camera

/** An error with a code that Dart knows. */
internal class CameraError(val error: ErrorMessage, message: String? = null) : Exception(message) {
    /** As Dart receives it. */
    fun asPigeon(): FlutterError {
        val name = when (error) {
            ErrorMessage.PERMISSION_DENIED -> "permissionDenied"
            ErrorMessage.NOT_FOUND -> "notFound"
            ErrorMessage.DISCONNECTED -> "disconnected"
            ErrorMessage.UNSUPPORTED -> "unsupported"
            ErrorMessage.FAILED -> "failed"
        }
        return FlutterError(name, message, null)
    }

    companion object {
        fun of(error: Throwable): CameraError =
            error as? CameraError ?: CameraError(ErrorMessage.FAILED, error.toString())
    }
}
