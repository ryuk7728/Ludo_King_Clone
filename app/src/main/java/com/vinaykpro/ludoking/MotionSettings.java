package com.vinaykpro.ludoking;

final class MotionSettings {
    static final int DEFAULT = 100;
    final int tokenPercent;
    final int ringPercent;
    final boolean slide;

    MotionSettings(int token, int ring, boolean slide) {
        tokenPercent = speed(token);
        ringPercent = speed(ring);
        this.slide = slide;
    }

    private static int speed(int percent) {
        return Math.min(200, Math.max(50, percent));
    }

    int tokenMillis(int normalMillis) {
        return Math.round(normalMillis * 100f / tokenPercent);
    }

    int stepMillis() {
        return tokenMillis(250);
    }

    int yardMillis() {
        return tokenMillis(250);
    }

    // Scale the complete path once, including the final glide from the start to the yard.
    int captureMillis(int squares) {
        return tokenMillis(34 * squares + 530);
    }

    int reverseTrackMillis(int squares) {
        return tokenMillis(34 * squares);
    }

    int ringMillis() {
        return Math.round(1000 * 100f / ringPercent);
    }
}
