package com.vinaykpro.ludoking;

final class MatchRules {
    private MatchRules() {}

    static boolean canMove(boolean onBoard, int steps, int roll) {
        if (roll < 1 || roll > 6) {
            return false;
        }
        return onBoard ? steps + roll <= 56 : roll == 6;
    }

    static boolean isSafeSquare(int square) {
        return square >= 0 && square < 52 && (square % 13 == 0 || square % 13 == 8);
    }

    static boolean canCapture(int square, String mover, String opponent, boolean teamUp) {
        return square >= 0 && square < 52 && !mover.equals(opponent) && !isSafeSquare(square)
                && (!teamUp || !teammate(mover).equals(opponent));
    }

    static String teammate(String color) {
        switch (color) {
            case "red": return "yellow";
            case "yellow": return "red";
            case "blue": return "green";
            case "green": return "blue";
            default: throw new IllegalArgumentException("Unknown player color: " + color);
        }
    }
}
