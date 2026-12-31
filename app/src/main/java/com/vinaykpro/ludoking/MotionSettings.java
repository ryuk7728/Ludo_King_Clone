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
        return tokenMillis(180);
    }

    int yardMillis() {
        return tokenMillis(360);
    }

    int ringMillis() {
        return Math.round(900 * 100f / ringPercent);
    }
}
