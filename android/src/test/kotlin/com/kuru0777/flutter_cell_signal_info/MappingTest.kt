package com.kuru0777.flutter_cell_signal_info

import android.view.Surface
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sin
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

internal class MappingTest {
    @Test
    fun unavailableValuesBecomeNull() {
        assertNull(Int.MAX_VALUE.orNull())
        assertEquals(0, 0.orNull())
        assertNull(lteSinr(Int.MAX_VALUE))
        assertNull(legacyMcc(Int.MAX_VALUE))
    }

    @Test
    fun sinrIsReadInWholeOrTenthsOfADecibel() {
        assertEquals(13.0, lteSinr(13))
        assertEquals(-20.0, lteSinr(-20))
        assertEquals(12.4, lteSinr(124))
        assertNull(lteSinr(9999))
    }

    @Test
    fun networkCodesKeepTheirLeadingZero() {
        assertEquals("286", legacyMcc(286))
        assertEquals("01", legacyMnc(1))
        assertEquals("410", legacyMnc(410))
    }

    @Test
    fun securityComesFromTheCapabilities() {
        assertEquals("WPA2", securityOf("[WPA2-PSK-CCMP][RSN-PSK-CCMP][ESS]"))
        assertEquals("WPA3", securityOf("[RSN-SAE-CCMP][ESS]"))
        assertEquals("WPA2 Enterprise", securityOf("[RSN-EAP-CCMP][ESS]"))
        assertEquals("Open", securityOf("[ESS]"))
        assertNull(securityOf(""))
    }

    @Test
    fun headingFollowsAFlatPhone() {
        for (degrees in 0 until 360 step 15) {
            assertHeading(degrees, flat(degrees), Surface.ROTATION_0)
        }
    }

    @Test
    fun headingOfAnUprightPhoneIsWhereItsBackPoints() {
        // x to the east, top edge to the sky, screen to the south: the back faces north.
        val upright = floatArrayOf(
            1f, 0f, 0f,
            0f, 0f, -1f,
            0f, 1f, 0f,
        )
        assertHeading(0, upright, Surface.ROTATION_0)
    }

    @Test
    fun headingFollowsTheScreenWhenItRotates() {
        // Top edge to the west; turned that way, the screen's own top is at the north.
        assertHeading(0, flat(270), Surface.ROTATION_90)
        assertHeading(0, flat(90), Surface.ROTATION_270)
        assertHeading(0, flat(180), Surface.ROTATION_180)
    }

    private fun assertHeading(expected: Int, rotation: FloatArray, display: Int) {
        val actual = headingDegrees(rotation, display)
        val apart = abs((actual - expected + 540) % 360 - 180)
        assertTrue(apart < 0.01, "expected $expected but was $actual")
    }

    /** The matrix of a phone on a table with its top edge at [degrees] from north. */
    private fun flat(degrees: Int): FloatArray {
        val angle = Math.toRadians(degrees.toDouble())
        val s = sin(angle).toFloat()
        val c = cos(angle).toFloat()
        return floatArrayOf(
            c, s, 0f,
            -s, c, 0f,
            0f, 0f, 1f,
        )
    }
}
