package com.vinaykpro.ludoking;

import org.junit.Test;

import static org.junit.Assert.assertEquals;

public class BoardLayoutTest {
    @Test
    public void sidePaddingShrinksTheSquareEquallyOnBothEdges() {
        assertEquals(377, BoardLayout.boardSize(393, 840, 8, 260, 265));
        assertEquals(321, BoardLayout.boardSize(393, 840, 36, 260, 265));
        assertEquals(260, BoardLayout.boardSize(320, 840, 36, 260, 265));
    }

    @Test
    public void shortWindowLeavesRoomForTheDicePanelsAndMenu() {
        assertEquals(303, BoardLayout.boardSize(393, 568, 8, 260, 265));
        assertEquals(98, BoardLayout.topMargin(568, 333, 98, 137, 0));
        assertEquals(98, BoardLayout.topMargin(568, 333, 98, 137, 100));
    }

    @Test
    public void verticalRangeKeepsControlsWithinTheSafeArea() {
        assertEquals(98, BoardLayout.topMargin(840, 407, 98, 137, 0));
        assertEquals(216, BoardLayout.topMargin(840, 407, 98, 137, 50));
        assertEquals(296, BoardLayout.topMargin(840, 407, 98, 137, 100));
    }
}
