package com.vinaykpro.ludoking;

/** Translation of a pin with its pivot at the foot, and scale relative to the layout. */
final class TokenPose {
    final float x, y, scale;
    static final float RING_DIAMETER = .745f * 1.45f;

    // Only the playable siblings expand. Keep the other colors in their compact slots.
    TokenPose selected(TokenPose slot, int count, int active, int rank, float cell) {
        if (active == 1) return new TokenPose(slot.x, slot.y, scale);
        float spacing = active == 2 ? .40f : active == 3 ? .32f : .30f;
        return new TokenPose(x + (rank - (active - 1) * .5f) * spacing * cell,
                y - (count > 4 ? .20f * cell : 0), scale);
    }

    // Distances in cells relative to the pin pivot. Favor visible colored heads
    // when a lower pin obscures the foot of another.
    static float touchScore(float dx, float dy, boolean disc) {
        if (disc) return dx * dx + dy * dy;
        float head = dy + .66f, foot = dy + .04f;
        return dx * dx + Math.min(head * head, foot * foot + .08f);
    }

    static float depth(int row, boolean selected, boolean hasSelection, int index) {
        // The badge and slot offsets together stay below one screen row.
        float layer = hasSelection ? 100 + row + (selected ? 0 : .64f) : row + 1;
        return layer + index * .02f;
    }

    TokenPose(float x, float y, float scale) {
        this.x = x;
        this.y = y;
        this.scale = scale;
    }

    // Stack across the direction of travel, including on start and star cells.
    TokenPose place(int square, int index, int count, float cell) {
        if (count < 2) return this;
        boolean finished = square >= 52 && (square - 52) % 6 == 5;
        boolean horizontal = square < 52
                ? ((square + 2) % 26 < 7 || (square + 2) % 26 >= 20)
                : (square < 58 || (square >= 64 && square < 70));
        // A single compact line keeps all colored heads legible for common groups.
        // Very crowded safe cells wrap to avoid reducing each head to just a few pixels.
        int lines = finished ? 1 : (count + 3) / 4;
        int width = (count + lines - 1) / lines;
        int row = index / width;
        int inRow = Math.min(width, count - row * width);
        float factor = finished ? 1f / count : Math.min(.67f, 1.44f / width);
        float spacing = finished ? .98f / count : .55f * factor;
        float along = (index % width - (inRow - 1) * .5f) * spacing * cell;
        float across = (row - (lines - 1) * .5f) * cell * .95f / lines;
        return new TokenPose(x + (horizontal ? along : across),
                y + (horizontal ? across : along), scale * factor);
    }

    TokenPose linear(TokenPose end, float t) {
        return new TokenPose(x + (end.x - x) * t, y + (end.y - y) * t,
                scale + (end.scale - scale) * t);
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
