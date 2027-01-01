package com.vinaykpro.ludoking;

import android.graphics.Canvas;
import android.graphics.ColorFilter;
import android.graphics.Paint;
import android.graphics.PixelFormat;
import android.graphics.Rect;
import android.graphics.drawable.Drawable;

/** Draw at the view's resolution so the gaps remain clear on small boards. */
final class SelectionRing extends Drawable {
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private int alpha = 255;

    SelectionRing() {
        paint.setStyle(Paint.Style.STROKE);
        paint.setStrokeCap(Paint.Cap.ROUND);
    }

    @Override public void draw(Canvas canvas) {
        Rect bounds = getBounds();
        float side = Math.min(bounds.width(), bounds.height());
        float r = side * 0.44f;
        float x = bounds.exactCenterX(), y = bounds.exactCenterY();
        // A continuous dark backing keeps the gaps visible over a white track or bright yard.
        paint.setColor(0xff23141a);
        paint.setAlpha(Math.round(alpha * .72f));
        paint.setStrokeWidth(side * .115f);
        canvas.drawCircle(x, y, r, paint);
        for (int pass = 0; pass < 2; pass++) {
            paint.setColor(pass == 0 ? 0xff000000 : 0xffffffff);
            paint.setAlpha(pass == 0 ? Math.round(alpha * 0.42f) : alpha);
            paint.setStrokeWidth(side * (pass == 0 ? 0.134f : 0.09f));
            for (int angle = 0; angle < 7; angle++) {
                canvas.drawArc(x - r, y - r, x + r, y + r, angle * (360f / 7), 19, false, paint);
            }
        }
    }

    @Override public void setAlpha(int value) { alpha = value; invalidateSelf(); }
    @Override public void setColorFilter(ColorFilter filter) { paint.setColorFilter(filter); invalidateSelf(); }
    @Override public int getOpacity() { return PixelFormat.TRANSLUCENT; }
}
