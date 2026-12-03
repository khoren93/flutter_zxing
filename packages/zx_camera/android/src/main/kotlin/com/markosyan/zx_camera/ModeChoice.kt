package com.markosyan.zx_camera

import kotlin.math.abs
import kotlin.math.ln

/** A frame size and how many frames a second, as a camera offers it. */
internal data class Mode(val width: Int, val height: Int, val maxRate: Double)

/** A range of frames per second. */
internal data class Rates(val min: Int, val max: Int)

/** What to use of what a camera offers. */
internal object ModeChoice {
    /** The sizes, the closest to what was asked for first: in shape, then in size. */
    fun <T> sorted(
        sizes: List<T>,
        width: Int,
        height: Int,
        sizeOf: (T) -> Pair<Int, Int>,
    ): List<T> {
        fun distance(size: T): Pair<Int, Double> {
            val (w, h) = sizeOf(size)
            val dx = ln(w.toDouble() / width)
            val dy = ln(h.toDouble() / height)
            return Pair(if (abs(dx - dy) < 0.02) 0 else 1, abs(dx) + abs(dy))
        }
        return sizes.sortedWith(
            compareBy<T>({ distance(it).first }, { distance(it).second })
                .thenByDescending { sizeOf(it).first.toLong() * sizeOf(it).second },
        )
    }

    /**
     * The closest range, of those that do not go beyond [limit], what the size allows. The most
     * frames per second matter more than the fewest. Null if there are none.
     */
    fun rates(ranges: Collection<Rates>, min: Double, max: Double, limit: Double): Rates? {
        // 29.97 is 30.
        val possible = ranges.filter { it.max <= limit + 0.5 }.ifEmpty { ranges }
        return possible.minByOrNull { abs(it.max - max) * 1000 + abs(it.min - min) }
    }

    /** One for each size, the largest first. */
    fun modes(sizes: List<Mode>, ranges: Collection<Rates>): List<ModeMessage> {
        val fastest = ranges.maxOfOrNull { it.max }?.toDouble()
        val slowest = ranges.minOfOrNull { it.min }?.toDouble()
        return sizes.sortedByDescending { it.width.toLong() * it.height }.map {
            val rate = if (it.maxRate > 0) it.maxRate else fastest ?: 30.0
            val max = minOf(rate, fastest ?: rate)
            ModeMessage(
                width = it.width.toLong(),
                height = it.height.toLong(),
                minFrameRate = minOf(slowest ?: max, max),
                maxFrameRate = max,
            )
        }
    }
}
