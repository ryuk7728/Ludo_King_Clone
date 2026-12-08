package com.vinaykpro.ludoking;

final class BoardLayout {
    static final int MIN_PADDING_DP = 4;
    static final int DEFAULT_PADDING_DP = 8;
    static final int MAX_PADDING_DP = 36;
    static final int CENTER = 50;
    static final int MAX_POSITION = 100;

    private BoardLayout() {}

    static int sidePadding(int paddingDp) {
        return Math.max(MIN_PADDING_DP, Math.min(MAX_PADDING_DP, paddingDp));
    }

    static int verticalPosition(int position) {
        return Math.max(0, Math.min(MAX_POSITION, position));
    }

    static int boardSize(int width, int height, int sidePadding, int minimumControlsWidth,
            int verticalClearance) {
        int maximumPadding = Math.max(0, (width - minimumControlsWidth) / 2);
        int paddedWidth = width - 2 * Math.min(sidePadding, maximumPadding);
        return Math.max(1, Math.min(paddedWidth, height - verticalClearance));
    }

    static int topMargin(int height, int frameHeight, int topClearance, int bottomClearance,
            int position) {
        int space = Math.max(0, height - frameHeight);
        int highest = Math.min(topClearance, space);
        int lowest = Math.max(highest, space - bottomClearance);
        int center = Math.max(highest, Math.min(lowest, space / 2));
        if (position <= CENTER) {
            return highest + Math.round((center - highest) * (float) position / CENTER);
        }
        return center + Math.round((lowest - center) * (float) (position - CENTER)
                / (MAX_POSITION - CENTER));
    }
}
