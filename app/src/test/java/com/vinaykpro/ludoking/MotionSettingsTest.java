package com.vinaykpro.ludoking;

import org.junit.Test;
import static org.junit.Assert.*;

public class MotionSettingsTest {
    @Test public void speedsAreIndependentAndClamped() {
        for (int percent = 50; percent <= 200; percent++) {
            MotionSettings m = new MotionSettings(percent, 100, true);
            assertEquals(percent, m.tokenPercent);
            assertEquals(Math.round(25000f / percent), m.stepMillis());
            assertEquals(Math.round(25000f / percent), m.yardMillis());
            assertEquals(1000, m.ringMillis());
            assertTrue(m.slide);
            MotionSettings ring = new MotionSettings(100, percent, false);
            assertEquals(percent, ring.ringPercent);
            assertEquals(Math.round(100000f / percent), ring.ringMillis());
            assertEquals(250, ring.stepMillis());
            assertFalse(ring.slide);
        }
        MotionSettings invalid = new MotionSettings(0, 1000, false);
        assertEquals(500, invalid.stepMillis());
        assertEquals(500, invalid.ringMillis());
    }

    @Test public void captureTimeFollowsDistanceAndTheUserSpeed() {
        MotionSettings m = new MotionSettings(100, 100, false);
        int[] squares = {6, 17, 19, 33, 35};
        int[] reference = {730, 1130, 1200, 1630, 1730};
        for (int i = 0; i < squares.length; i++)
            assertEquals(reference[i], m.captureMillis(squares[i]), 34);
        for (int i = 0; i < 52; i++) {
            assertEquals(530 + 34 * i, m.captureMillis(i));
            assertEquals(m.captureMillis(i) * 2,
                    new MotionSettings(50, 200, true).captureMillis(i));
        }
    }
}
