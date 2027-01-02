package com.vinaykpro.ludoking;

import org.junit.Test;
import static org.junit.Assert.*;

public class TokenPoseTest {
    @Test public void selectedPinsKeepTheirFullRingAndLowerHeadInFront() {
        assertEquals(.475f, TokenPose.RING_DIAMETER * .44f, .001f);
        for (int row = 0; row < 14; row++) {
            assertTrue(TokenPose.depth(row, false, true, 15)
                    < TokenPose.depth(row + 1, true, true, 0));
        }
    }

    @Test public void expandedStackHeadsResolveToTheirOwnSlots() {
        TokenPose center = new TokenPose(0, 0, 1);
        for (int count = 2; count <= 4; count++) {
            for (int i = 0; i < count; i++) {
                TokenPose pin = center.selected(center, count, count, i, 1);
                assertEquals(1f, pin.scale, 0);
                for (int j = 0; j < count; j++) {
                    TokenPose other = center.selected(center, count, count, j, 1);
                    if (i == j) continue;
                    for (boolean disc : new boolean[]{false, true}) {
                        float y = disc ? 0 : -.66f;
                        assertTrue(TokenPose.touchScore(0, y, disc)
                                < TokenPose.touchScore(pin.x - other.x, y, disc));
                    }
                }
            }
        }
    }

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
            TokenPose slot = b.place(26, count - 1, count, 100);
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
                    TokenPose pose = center.place(26, i, count, cell);
                    sum += pose.x - center.x;
                    assertTrue(Math.abs(pose.x - center.x) < cell / 2);
                    assertTrue(Math.abs(pose.y - center.y) < cell / 2);
                }
                assertEquals(0, sum, 0.001f);
            }
        }
    }

    @Test public void typicalStacksFormOneLineAcrossTheirLane() {
        TokenPose center = new TokenPose(0, 0, 1);
        for (int square : new int[]{0, 26, 21, 47, 13, 39, 8, 34}) {
            boolean horizontal = square == 0 || square == 26 || square == 21 || square == 47;
            for (int count = 2; count <= 4; count++) {
                float last = -1;
                for (int i = 0; i < count; i++) {
                    TokenPose p = center.place(square, i, count, 1);
                    assertEquals(0, horizontal ? p.y : p.x, 0);
                    assertEquals(count == 2 ? .67f : 1.44f / count, p.scale, .001f);
                    float position = horizontal ? p.x : p.y;
                    assertTrue(position > last);
                    last = position;
                }
            }
        }
    }
}
