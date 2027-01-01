package com.vinaykpro.ludoking;

import android.animation.ValueAnimator;
import android.graphics.Canvas;
import android.graphics.ColorFilter;
import android.graphics.Paint;
import android.graphics.PixelFormat;
import android.graphics.drawable.Drawable;
import android.view.View;
import android.view.animation.LinearInterpolator;

final class BoardEffects {
    private BoardEffects() {}

    static final class Foot extends Drawable {
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);

        @Override public void draw(Canvas canvas) {
            float x = getBounds().exactCenterX(), y = getBounds().exactCenterY();
            float side = Math.min(getBounds().width(), getBounds().height());
            paint.setStyle(Paint.Style.STROKE);
            paint.setStrokeWidth(side * .17f);
            paint.setColor(0x30000000);
            canvas.drawCircle(x, y, side * .344f, paint);
            paint.setStrokeWidth(side * .11f);
            paint.setColor(0xda651327);
            canvas.drawCircle(x, y, side * .344f, paint);
        }

        @Override public int getOpacity() { return PixelFormat.TRANSLUCENT; }
        @Override public void setAlpha(int alpha) { }
        @Override public void setColorFilter(ColorFilter filter) { paint.setColorFilter(filter); }
    }

    // One short, non-interactive overlay. Nothing is added to the board's layout.
    static final class Burst extends Drawable {
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final ValueAnimator clock = ValueAnimator.ofFloat(0, 1);
        private final View board;
        private final float x, y;

        Burst(View board, float x, float y) {
            this.board = board;
            this.x = x;
            this.y = y;
            setBounds(0, 0, board.getWidth(), board.getHeight());
            clock.setDuration(950);
            clock.setInterpolator(new LinearInterpolator());
            clock.addUpdateListener(a -> {
                invalidateSelf();
                if (a.getAnimatedFraction() >= 1) board.getOverlay().remove(this);
            });
        }

        void start() {
            board.getOverlay().add(this);
            clock.start();
        }

        void stop() {
            clock.cancel();
            board.getOverlay().remove(this);
        }

        @Override public void draw(Canvas canvas) {
            float t = clock.getAnimatedFraction();
            float side = getBounds().width();
            for (int i = 0; i < 28; i++) {
                double angle = i * 2.4;
                for (int j = 0; j < 8; j++) {
                    float u = t - j * .011f;
                    if (u <= 0) continue;
                    float r = (1 - (1 - u) * (1 - u)) * side * (.38f + i % 5 * .065f);
                    float px = x + r * (float) Math.cos(angle);
                    float py = y + r * (float) Math.sin(angle) + side * .19f * u * u;
                    paint.setColor(i % 4 == 0 ? 0xffffec98 : 0xffffffff);
                    paint.setAlpha((int) (255 * (1 - t * t) * (1 - j / 8f)));
                    canvas.drawCircle(px, py, side * (j == 0 ? .007f : .0035f), paint);
                }
            }
        }
        @Override public int getOpacity() { return PixelFormat.TRANSLUCENT; }
        @Override public void setAlpha(int alpha) { }
        @Override public void setColorFilter(ColorFilter filter) { paint.setColorFilter(filter); }
    }
}
