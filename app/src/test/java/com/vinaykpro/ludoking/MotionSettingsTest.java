package com.vinaykpro.ludoking;

import org.junit.Test;
import static org.junit.Assert.*;

public class MotionSettingsTest {
    @Test public void speedsAreIndependentAndClamped() {
        for (int percent = 50; percent <= 200; percent++) {
            MotionSettings m = new MotionSettings(percent, 100, true);
            assertEquals(percent, m.tokenPercent);
            assertEquals(Math.round(20000f / percent), m.tokenMillis(200));
            assertEquals(Math.round(40000f / percent), m.tokenMillis(400));
            assertEquals(900, m.ringMillis());
            assertTrue(m.slide);
            MotionSettings ring = new MotionSettings(100, percent, false);
            assertEquals(percent, ring.ringPercent);
            assertEquals(Math.round(90000f / percent), ring.ringMillis());
            assertEquals(200, ring.tokenMillis(200));
            assertFalse(ring.slide);
        }
        MotionSettings invalid = new MotionSettings(0, 1000, false);
        assertEquals(400, invalid.tokenMillis(200));
        assertEquals(450, invalid.ringMillis());
    }
}
