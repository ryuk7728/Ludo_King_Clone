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
        return Math.round(Math.min(200, Math.max(50, percent)) / 25f) * 25;
    }

    int tokenMillis(int normalMillis) {
        return Math.round(normalMillis * 100f / tokenPercent);
    }

    int ringMillis() {
        return Math.round(900 * 100f / ringPercent);
    }
}
