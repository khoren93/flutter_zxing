package com.markosyan.zx_camera

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

internal class ChoiceTest {
    private fun first(width: Int, height: Int, vararg sizes: Pair<Int, Int>) =
        ModeChoice.sorted(sizes.toList(), width, height) { it }.first()

    @Test
    fun theSameShapeGoesBeforeTheSize() {
        val sizes = arrayOf(1920 to 1440, 1280 to 720, 640 to 480)
        assertEquals(1280 to 720, first(1920, 1080, *sizes))
        assertEquals(640 to 480, first(800, 600, *sizes))
        // 1088 rows are 1080 of them in whole blocks.
        assertEquals(1920 to 1088, first(1920, 1080, 1280 to 720, 1920 to 1088))
        assertEquals(1600 to 1200, first(1280, 720, 640 to 480, 1600 to 1200))
    }

    @Test
    fun rates() {
        val ranges = listOf(Rates(15, 15), Rates(7, 30), Rates(30, 30), Rates(60, 60))
        assertEquals(Rates(30, 30), ModeChoice.rates(ranges, 30.0, 30.0, 60.0))
        assertEquals(Rates(7, 30), ModeChoice.rates(ranges, 10.0, 30.0, 60.0))
        assertEquals(Rates(60, 60), ModeChoice.rates(ranges, 60.0, 60.0, 60.0))
        assertEquals(Rates(30, 30), ModeChoice.rates(ranges, 60.0, 60.0, 29.97))
        assertNull(ModeChoice.rates(emptyList(), 30.0, 30.0, 30.0))
    }

    @Test
    fun modes() {
        val modes = ModeChoice.modes(
            listOf(Mode(640, 480, 120.0), Mode(1920, 1080, 30.0), Mode(8, 8, 0.0)),
            listOf(Rates(7, 30), Rates(60, 60)),
        )
        assertEquals(listOf(1920L, 640L, 8L), modes.map { it.width })
        assertEquals(listOf(30.0, 60.0, 60.0), modes.map { it.maxFrameRate })
        assertEquals(listOf(7.0, 7.0, 7.0), modes.map { it.minFrameRate })
    }

    @Test
    fun rotation() {
        assertEquals(listOf(90, 0, 270, 180), List(4) { Rotation.ofFrames(90, it * 90, false) })
        assertEquals(listOf(270, 0, 90, 180), List(4) { Rotation.ofFrames(270, it * 90, true) })
        assertEquals(listOf(0, 270, 180, 90), List(4) { Rotation.ofTexture(true, 90, it * 90, false) })
        assertEquals(90, Rotation.ofTexture(false, 90, 0, false))
    }

    @Test
    fun mirroring() {
        assertEquals(true, Rotation.mirrorsTexture(false, true, true))
        assertEquals(false, Rotation.mirrorsTexture(true, true, true))
        assertEquals(true, Rotation.mirrorsTexture(true, true, false))
        assertEquals(false, Rotation.mirrorsTexture(true, false, false))
    }

    @Test
    fun clocks() {
        val ms = 1_000_000L
        val monotonic = FrameClock(false)
        assertEquals(5000 * ms, monotonic.time(5000 * ms, 5020 * ms, 99_000 * ms))
        val realtime = FrameClock(true)
        assertEquals(5000 * ms, realtime.time(8000 * ms, 5020 * ms, 8020 * ms))
        // It starts when the camera does.
        val own = FrameClock(true)
        assertEquals(5020 * ms, own.time(10 * ms, 5020 * ms, 8020 * ms))
        assertEquals(5060 * ms, own.time(43 * ms, 5060 * ms, 8060 * ms))
    }
}
