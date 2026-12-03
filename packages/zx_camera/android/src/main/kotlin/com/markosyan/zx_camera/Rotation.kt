package com.markosyan.zx_camera

/** How to turn and mirror pictures. All angles are in degrees, clockwise. */
internal object Rotation {
    /**
     * How far frames have to be turned to be upright on a screen that is turned by
     * [screen]: android.view.Surface.ROTATION_ times 90.
     */
    fun ofFrames(sensor: Int, screen: Int, isFront: Boolean): Int =
        Math.floorMod(if (isFront) sensor + screen else sensor - screen, 360)

    /**
     * How far the picture of a texture has to be turned. One that [isUpright] already is so on the
     * screen of a device that is not turned; others are like frames.
     */
    fun ofTexture(isUpright: Boolean, sensor: Int, screen: Int, isFront: Boolean): Int =
        if (isUpright) Math.floorMod(-screen, 360) else ofFrames(sensor, screen, isFront)

    /** Whether to mirror the turned picture of a texture. Upright front ones already are. */
    fun mirrorsTexture(isUpright: Boolean, isFront: Boolean, mirrored: Boolean): Boolean =
        mirrored != (isUpright && isFront)
}
