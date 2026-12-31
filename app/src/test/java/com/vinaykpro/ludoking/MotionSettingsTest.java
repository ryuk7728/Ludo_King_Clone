package com.vinaykpro.ludoking;

import org.junit.Test;
import static org.junit.Assert.*;

public class MotionSettingsTest {
    @Test public void speedsAreIndependentAndClamped() {
        for (int percent = 50; percent <= 200; percent++) {
            MotionSettings m = new MotionSettings(percent, 100, true);
            assertEquals(percent, m.tokenPercent);
            assertEquals(Math.round(18000f / percent), m.stepMillis());
            assertEquals(Math.round(36000f / percent), m.yardMillis());
            assertEquals(900, m.ringMillis());
            assertTrue(m.slide);
            MotionSettings ring = new MotionSettings(100, percent, false);
            assertEquals(percent, ring.ringPercent);
            assertEquals(Math.round(90000f / percent), ring.ringMillis());
            assertEquals(180, ring.stepMillis());
            assertFalse(ring.slide);
        }
        MotionSettings invalid = new MotionSettings(0, 1000, false);
        assertEquals(360, invalid.stepMillis());
        assertEquals(450, invalid.ringMillis());
    }
}
