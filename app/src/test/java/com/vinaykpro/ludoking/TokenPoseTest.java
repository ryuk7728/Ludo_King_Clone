package com.vinaykpro.ludoking;

import org.junit.Test;
import static org.junit.Assert.*;

public class TokenPoseTest {
    @Test public void stepsStartAndEndExactlyAtTheirSlots() {
        TokenPose a = new TokenPose(0, 0, 1);
        TokenPose b = new TokenPose(100, 0, 1);
        assertSame(a, a.toward(b, 0, 100, true));
        TokenPose peak = a.toward(b, 0.5f, 100, true);
        assertEquals(50, peak.x, 0.001f);
        assertEquals(-8, peak.y, 0.001f);
        assertEquals(1.44f, peak.scale, 0.001f);
        assertEquals(0, a.toward(b, 0.5f, 100, false).y, 0);
        for (int count = 1; count <= 16; count++) {
            TokenPose slot = b.slot(count - 1, count, 100);
            assertSame(slot, a.toward(slot, 1, 100, true));
            assertSame(slot, a.toward(slot, 1.1f, 100, false));
        }
    }

    @Test public void homePinsLineUpAcrossTheirOwnLane() {
        TokenPose center = new TokenPose(100, 200, 1);
        for (int square : new int[]{57, 63, 69, 75}) {
            for (int i = 0; i < 4; i++) {
                TokenPose pin = center.place(square, i, 4, 100);
                assertEquals(0.25f, pin.scale, 0);
                if (square == 57 || square == 69) assertEquals(200, pin.y, 0);
                else assertEquals(100, pin.x, 0);
                assertTrue(Math.abs(pin.x - 100) + Math.abs(pin.y - 200) < 38);
            }
        }
    }

    @Test public void stackRowsStayCenteredOnDifferentBoards() {
        for (float cell : new float[]{17.25f, 30, 72, 103.5f}) {
            TokenPose center = new TokenPose(6 * cell, 13 * cell, 1);
            for (int count = 1; count <= 16; count++) {
                float sum = 0;
                for (int i = 0; i < count; i++) {
                    TokenPose pose = center.slot(i, count, cell);
                    sum += pose.x - center.x;
                    assertTrue(Math.abs(pose.x - center.x) < cell / 2);
                    assertTrue(Math.abs(pose.y - center.y) < cell / 2);
                }
                assertEquals(0, sum, 0.001f);
            }
        }
    }
}
