package com.vinaykpro.ludoking;

/** Translation of a pin with its pivot at the foot, and scale relative to the layout. */
final class TokenPose {
    final float x, y, scale;

    TokenPose(float x, float y, float scale) {
        this.x = x;
        this.y = y;
        this.scale = scale;
    }

    TokenPose slot(int index, int count, float cell) {
        if (count == 1) return this;
        int columns = (int) Math.ceil(Math.sqrt(count));
        int rows = (count + columns - 1) / columns;
        int row = index / columns;
        int inRow = Math.min(columns, count - row * columns);
        float spacing = 0.745f * cell / columns;
        return new TokenPose(x + (index % columns - (inRow - 1) / 2f) * spacing,
                y + (row - (rows - 1) / 2f) * spacing, scale / columns);
    }

    // Home triangles are widest across the lane. Keep completed pins in a single row.
    TokenPose place(int square, int index, int count, float cell) {
        if (square < 52 || (square - 52) % 6 != 5 || count < 2) return slot(index, count, cell);
        float offset = (index - (count - 1) / 2f) * cell * .98f / count;
        boolean horizontal = square == 57 || square == 69;
        return new TokenPose(horizontal ? x + offset : x, horizontal ? y : y + offset, scale / count);
    }

    TokenPose toward(TokenPose end, float progress, float cell, boolean jump) {
        if (progress <= 0) return this;
        if (progress >= 1) return end;
        double angle = Math.PI * progress;
        float t = (float) ((1 - Math.cos(angle)) / 2);
        float rise = jump ? (float) Math.sin(angle) : 0;
        float hop = rise;
        return new TokenPose(x + (end.x - x) * t, y + (end.y - y) * t - cell * 0.08f * hop,
                (scale + (end.scale - scale) * t) * (1 + 0.44f * hop));
    }
}
