package com.vinaykpro.ludoking;

import org.junit.Test;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

public class MatchRulesTest {
    @Test
    public void leavingYardRequiresSix() {
        for (int roll = 1; roll <= 6; roll++) {
            assertEquals(roll == 6, MatchRules.canMove(false, 0, roll));
        }
    }

    @Test
    public void homeRequiresExactCount() {
        assertTrue(MatchRules.canMove(true, 50, 6));
        assertTrue(MatchRules.canMove(true, 55, 1));
        assertFalse(MatchRules.canMove(true, 55, 2));
        assertFalse(MatchRules.canMove(true, 56, 6));
    }

    @Test
    public void outOfRangeDiceValuesAreInvalid() {
        assertFalse(MatchRules.canMove(true, 0, 0));
        assertFalse(MatchRules.canMove(true, 0, 7));
    }

    @Test
    public void onlyTheEightMarkedTrackSquaresAreSafe() {
        int[] safeSquares = {0, 8, 13, 21, 26, 34, 39, 47};
        int index = 0;
        for (int square = -1; square <= 75; square++) {
            boolean safe = index < safeSquares.length && square == safeSquares[index];
            assertEquals("square " + square, safe, MatchRules.isSafeSquare(square));
            if (safe) {
                index++;
            }
        }
    }

    @Test
    public void captureProtectsSafeSquaresOwnPiecesAndTeammates() {
        assertTrue(MatchRules.canCapture(30, "blue", "red", true));
        assertFalse(MatchRules.canCapture(30, "blue", "blue", false));
        assertFalse(MatchRules.canCapture(30, "blue", "green", true));
        assertTrue(MatchRules.canCapture(30, "blue", "green", false));
        assertFalse(MatchRules.canCapture(34, "blue", "red", false));
        assertFalse(MatchRules.canCapture(58, "blue", "red", false));
    }
}
