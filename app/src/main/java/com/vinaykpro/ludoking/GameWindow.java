package com.vinaykpro.ludoking;

import android.app.Activity;
import android.view.View;
import android.view.Window;

import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;

final class GameWindow {
    private GameWindow() {}

    static void configure(Activity activity, View content, boolean supportsKeyboard,
            Runnable layoutContent) {
        WindowCompat.setDecorFitsSystemWindows(activity.getWindow(), false);
        ViewCompat.setOnApplyWindowInsetsListener(content, (view, insets) -> {
            Insets safe = insets.getInsetsIgnoringVisibility(
                    WindowInsetsCompat.Type.systemBars() | WindowInsetsCompat.Type.displayCutout());
            int bottom = supportsKeyboard
                    ? Math.max(safe.bottom, insets.getInsets(WindowInsetsCompat.Type.ime()).bottom)
                    : safe.bottom;
            view.setPadding(safe.left, safe.top, safe.right, bottom);
            layoutContent.run();
            return insets;
        });
        content.addOnLayoutChangeListener((view, l, t, r, b, oldL, oldT, oldR, oldB) ->
                layoutContent.run());
        ViewCompat.requestApplyInsets(content);
        hideSystemBars(activity.getWindow());
    }

    static void hideSystemBars(Window window) {
        WindowInsetsControllerCompat controller =
                WindowCompat.getInsetsController(window, window.getDecorView());
        controller.setSystemBarsBehavior(
                WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        controller.hide(WindowInsetsCompat.Type.systemBars());
    }
}
