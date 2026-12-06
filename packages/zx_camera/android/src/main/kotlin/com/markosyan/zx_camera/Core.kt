package com.markosyan.zx_camera

import java.nio.ByteBuffer

/** The functions of the core: src/zxc_android.c. A session is its address. */
internal object Core {
    /** Nobody wants frames of the session any more. */
    const val DISPOSED = 1

    /** The planes are not those of a frame. */
    const val REFUSED = 2

    init {
        // The library that Dart uses: there is one of it in a process.
        System.loadLibrary("zxc")
    }

    @JvmStatic
    external fun start(session: Long, maxFrames: Int)

    @JvmStatic
    external fun stop(session: Long)

    @JvmStatic
    external fun end(session: Long)

    /** Whether nobody wants frames of the session any more, as [submit] tells with [DISPOSED]. */
    @JvmStatic
    external fun isDisposed(session: Long): Boolean

    /** Closes [image] when nobody needs its planes any more, whatever it returns. */
    @JvmStatic
    external fun submit(
        session: Long,
        image: AutoCloseable,
        y: ByteBuffer,
        u: ByteBuffer,
        v: ByteBuffer,
        yRowStride: Int,
        uRowStride: Int,
        vRowStride: Int,
        yPixelStride: Int,
        uPixelStride: Int,
        vPixelStride: Int,
        width: Int,
        height: Int,
        rotation: Int,
        mirrored: Boolean,
        timeNs: Long,
    ): Int
}
