package com.vinaykpro.ludoking;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.os.SystemClock;
import android.view.MotionEvent;
import android.view.View;

import androidx.lifecycle.Lifecycle;
import androidx.test.core.app.ActivityScenario;
import androidx.test.core.app.ApplicationProvider;
import androidx.test.ext.junit.runners.AndroidJUnit4;
import androidx.test.platform.app.InstrumentationRegistry;
import androidx.test.runner.lifecycle.ActivityLifecycleCallback;
import androidx.test.runner.lifecycle.ActivityLifecycleMonitorRegistry;
import androidx.test.runner.lifecycle.Stage;

import com.google.android.material.slider.Slider;

import org.junit.After;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;

import java.util.Random;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertTrue;
import static org.junit.Assert.fail;

@RunWith(AndroidJUnit4.class)
public class AndroidPortTest {
    // The legacy repeating View animation ignores the animator scale on emulators.
    // Keep the board interactive while ActivityScenario waits for an idle main loop.
    private final ActivityLifecycleCallback quietBlink = (activity, stage) -> {
        if (stage != Stage.RESUMED || !(activity instanceof MainActivity)) return;
        View blink = ((MainActivity) activity).redHomeBlink;
        blink.getViewTreeObserver().addOnPreDrawListener(() -> {
            if (blink.getAnimation() != null) blink.clearAnimation();
            return true;
        });
    };

    @After
    public void removeObserver() {
        ActivityLifecycleMonitorRegistry.getInstance().removeLifecycleCallback(quietBlink);
    }

    @Before
    public void useAQuietGuestProfile() {
        ActivityLifecycleMonitorRegistry.getInstance().addLifecycleCallback(quietBlink);
        Context app = ApplicationProvider.getApplicationContext();
        assertTrue(app.getSharedPreferences("LudoModUser", Context.MODE_PRIVATE).edit()
                .putBoolean("logged", true).putString("username", "Test Guest")
                .remove("motion.token").remove("motion.ring").remove("motion.slide")
                .remove(MainActivity.DICE_REACH_PREF)
                .remove(MainActivity.BOARD_PADDING_PREF).remove(MainActivity.BOARD_POSITION_PREF)
                .putBoolean("sound", false).putBoolean("music", false).commit());
    }

    private void captureWindow(Activity game, String name) throws Exception {
        android.app.Instrumentation runner = InstrumentationRegistry.getInstrumentation();
        android.view.Window window = name.equals("diceSetting")
                ? ((MainActivity) game).boardLayoutDialog.getWindow() : game.getWindow();
        View decor = window.getDecorView();
        android.graphics.Bitmap pixels = android.graphics.Bitmap.createBitmap(
                decor.getWidth(), decor.getHeight(), android.graphics.Bitmap.Config.ARGB_8888);
        java.util.concurrent.CountDownLatch done = new java.util.concurrent.CountDownLatch(1);
        AtomicInteger status = new AtomicInteger(-1);
        runner.runOnMainSync(() -> android.view.PixelCopy.request(window, pixels, result -> {
            status.set(result);
            done.countDown();
        }, new android.os.Handler(android.os.Looper.getMainLooper())));
        assertTrue(done.await(15, java.util.concurrent.TimeUnit.SECONDS));
        assertEquals(android.view.PixelCopy.SUCCESS, status.get());
        java.io.File dir = game.getExternalFilesDir(null);
        try (java.io.FileOutputStream out = new java.io.FileOutputStream(new java.io.File(dir, name + ".png"))) {
            pixels.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, out);
        } finally {
            pixels.recycle();
        }
    }

    private <A extends Activity> A resumed(Class<A> type) {
        AtomicReference<A> result = new AtomicReference<>();
        long end = SystemClock.uptimeMillis() + 30000;
        do {
            InstrumentationRegistry.getInstrumentation().runOnMainSync(() -> {
                for (Activity activity : ActivityLifecycleMonitorRegistry.getInstance()
                        .getActivitiesInStage(Stage.RESUMED)) {
                    if (type.isInstance(activity) && !activity.isFinishing())
                        result.set(type.cast(activity));
                }
            });
            if (result.get() == null) SystemClock.sleep(50);
        } while (result.get() == null && SystemClock.uptimeMillis() < end);
        assertNotNull("Did not reach " + type.getSimpleName(), result.get());
        return result.get();
    }

    // device.sh kills the app between phases. Do not pass state through the test process.
    @Test
    public void saveAndResumeAfterProcessDeath() throws Exception {
        String phase = InstrumentationRegistry.getArguments().getString("checkpoint");
        org.junit.Assume.assumeNotNull(phase);
        Context app = ApplicationProvider.getApplicationContext();
        SavedMatch slot = new SavedMatch(app);
        android.app.Instrumentation runner = InstrumentationRegistry.getInstrumentation();
        if ("save".equals(phase)) {
            assertFalse(slot.exists());
            ActivityScenario<MainActivity> game = launchMatch(1, 2);
            waitFor(game, a -> a.d.canRoll());
            roll(game, 6);
            waitFor(game, a -> a.bp.get(0).isClickable);
            game.onActivity(a -> a.ingamemenubtn.performClick());
            SystemClock.sleep(1500);
            captureWindow(resumed(MainActivity.class), "save-menu");
            game.onActivity(a -> {
                assertTrue(a.findViewById(R.id.save_game).isShown());
                a.findViewById(R.id.save_game).performClick();
            });
            resumed(HomeActivity.class);
            assertTrue(slot.exists());
            return;
        }
        assertTrue(slot.exists());
        ActivityScenario<HomeActivity> lobby = ActivityScenario.launch(HomeActivity.class);
        SystemClock.sleep(2200);
        captureWindow(resumed(HomeActivity.class), "resume-lobby");
        lobby.onActivity(a -> {
            assertTrue(a.findViewById(R.id.resume_game).isShown());
            a.findViewById(R.id.resume_game).performClick();
        });
        MainActivity game = resumed(MainActivity.class);
        SystemClock.sleep(2300);
        captureWindow(game, "resume-" + phase);
        runner.runOnMainSync(() -> {
            assertEquals("blue", game.currentPlayerColor);
            assertEquals("First", game.currentPlayerName);
            if ("choice".equals(phase)) {
                assertEquals(6, game.currentPlayerDice);
                assertFalse(game.d.canRoll());
                assertTrue(game.bp.get(2).isClickable);
                game.bp.get(2).piece.performClick();
                // Save during the move. It must settle exactly once, including the bonus turn.
                game.ingamemenubtn.performClick();
                game.findViewById(R.id.save_game).performClick();
            } else {
                assertEquals(26, game.bp.get(2).currBlock);
                assertEquals(-1, game.bp.get(0).currBlock);
                assertEquals(-1, game.currentPlayerDice);
                assertTrue(game.isDiceMovableExtraChance);
                assertTrue(game.d.canRoll());
                slot.clearIfCurrent(game.getIntent());
                assertFalse(slot.exists());
            }
        });
        if ("choice".equals(phase)) resumed(HomeActivity.class);
    }

    @Test
    public void savedModeAndTokensSurviveAndOnlyOwnerCanClear() throws Exception {
        Context app = ApplicationProvider.getApplicationContext();
        SavedMatch slot = new SavedMatch(app);
        for (int mode : new int[]{1, 2, 3, 4}) {
            int count = mode == 1 ? 3 : 4;
            try (ActivityScenario<MainActivity> game = launchMatch(mode, count)) {
                waitFor(game, a -> a.d.canRoll());
                game.onActivity(a -> {
                    try {
                        slot.save(a.getIntent(), a.snapshot());
                    } catch (Exception error) { throw new AssertionError(error); }
                });
            }
            Intent resume = slot.resume(app);
            assertEquals(mode, resume.getIntExtra("type", -1));
            assertEquals(count, resume.getIntExtra("nop", -1));
            assertEquals(mode == 4, resume.getBooleanExtra("player2bot", false));
            slot.clearIfCurrent(new Intent());
            assertTrue(slot.exists());
            try (ActivityScenario<MainActivity> restored = ActivityScenario.launch(resume)) {
                waitFor(restored, a -> a.d.canRoll());
                restored.onActivity(a -> {
                    assertEquals(count, a.players.size());
                    assertEquals(a.gametype == 3, a.gp.get(1).isAlive);
                });
            }
            slot.clearIfCurrent(resume);
            assertFalse(slot.exists());
        }
    }

    @Test
    public void homeMenuStartsAClassicMatch() {
        AtomicReference<MainActivity> match = new AtomicReference<>();
        try (ActivityScenario<HomeActivity> scenario = ActivityScenario.launch(HomeActivity.class)) {
            scenario.onActivity(home -> {
                home.passnplay.performClick();
                home.pnpnext.performClick();
                home.pnpclassicplaybtn.performClick();
            });
            long deadline = SystemClock.uptimeMillis() + 30_000;
            do {
                InstrumentationRegistry.getInstrumentation().runOnMainSync(() -> {
                    for (Activity activity : ActivityLifecycleMonitorRegistry.getInstance()
                            .getActivitiesInStage(Stage.RESUMED)) {
                        if (activity instanceof MainActivity && activity.findViewById(
                                R.id.relativeLayout).isShown()) {
                            match.set((MainActivity) activity);
                        }
                    }
                });
                if (match.get() == null) {
                    SystemClock.sleep(30);
                }
            } while (match.get() == null && SystemClock.uptimeMillis() < deadline);
            assertNotNull("Classic match board did not open", match.get());
        } finally {
            if (match.get() != null) {
                InstrumentationRegistry.getInstrumentation().runOnMainSync(match.get()::finish);
            }
        }
    }

    @Test
    public void launcherAndBackConfirmationWork() {
        Context app = ApplicationProvider.getApplicationContext();
        Intent launcher = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
                .setPackage(app.getPackageName());
        assertEquals(1, app.getPackageManager().queryIntentActivities(launcher, 0).size());
        Intent launch = app.getPackageManager().getLaunchIntentForPackage(app.getPackageName());
        assertNotNull(launch);
        try (ActivityScenario<HomeActivity> scenario = ActivityScenario.launch(launch)) {
            scenario.onActivity(home -> {
                assertEquals(View.VISIBLE, home.passnplay.getVisibility());
                home.getOnBackPressedDispatcher().onBackPressed();
                assertEquals(View.VISIBLE, home.exitAppLayout.getVisibility());
                home.getOnBackPressedDispatcher().onBackPressed();
            });
            waitFor(scenario, home -> home.exitAppLayout.getVisibility() == View.GONE);
        }
    }

    @Test
    public void classicQuickTeamAndComputerBoardsStart() {
        verifyBoard(1, 2, 0);
        verifyBoard(1, 3, 0);
        verifyBoard(1, 4, 0);
        verifyBoard(2, 4, 0);
        verifyBoard(3, 2, 2);
        verifyBoard(4, 2, 0);
        verifyBoard(4, 4, 0);
    }

    @Test
    public void pendingChoiceAndMovingPieceSurviveRecreation() {
        try (ActivityScenario<MainActivity> scenario = launchMatch(1, 2)) {
            waitFor(scenario, activity -> activity.d.canRoll());
            roll(scenario, 6);
            waitFor(scenario, activity -> activity.currentPlayerDice == 6 && !activity.d.isRolling);
            scenario.recreate();
            scenario.onActivity(activity -> {
                assertEquals("blue", activity.currentPlayerColor);
                assertEquals(6, activity.currentPlayerDice);
                for (MainActivity.Piece token : activity.bp) {
                    assertTrue(token.readyToPick.getDrawable() instanceof SelectionRing);
                    assertTrue(token.pieceStandIcon.getDrawable() instanceof BoardEffects.Foot);
                    assertEquals(View.VISIBLE, token.readyToPick.getVisibility());
                }
                for (MainActivity.Piece token : activity.gp) {
                    assertEquals(View.INVISIBLE, token.readyToPick.getVisibility());
                }
                assertTrue(activity.bp.get(0).piece.performClick());
            });
            waitFor(scenario, activity -> activity.d.canRoll());
            roll(scenario, 3);
            waitFor(scenario, activity -> activity.bp.get(0).currBlock >= 27);
            scenario.recreate();
            scenario.onActivity(activity -> {
                assertEquals(29, activity.bp.get(0).currBlock);
                assertEquals(3, activity.bp.get(0).numberOfSteps);
                assertEquals("green", activity.currentPlayerColor);
            });
        }
    }

    @Test
    public void sharedSquareKeepsBothHeadsVisibleUntilDeparture() throws Exception {
        try (ActivityScenario<MainActivity> scenario = launchMatch(1, 4)) {
            waitFor(scenario, activity -> activity.d.canRoll());
            scenario.onActivity(activity -> {
                putOnSquare(activity.bp.get(0), 26, 0);
                putOnSquare(activity.gp.get(0), 26, 26);
            });
            scenario.recreate();
            waitFor(scenario, activity -> activity.d.canRoll());
            roll(scenario, 6);
            waitFor(scenario, activity -> activity.bp.get(0).isClickable);
            scenario.onActivity(activity -> {
                MainActivity.Piece blue = activity.bp.get(0);
                MainActivity.Piece green = activity.gp.get(0);
                assertEquals(activity.bp.get(1).piece.getScaleX(), blue.piece.getScaleX(), .001f);
                assertEquals(blue.piece.getScaleX() * .67f, green.piece.getScaleX(), .001f);
                assertTrue(blue.piece.getElevation() < green.piece.getElevation());
                assertEquals(View.VISIBLE, blue.readyToPick.getVisibility());
                assertEquals(View.INVISIBLE, green.readyToPick.getVisibility());
            });
            // Let the compositor present the selection after the last rolling frame.
            InstrumentationRegistry.getInstrumentation().waitForIdleSync();
            SystemClock.sleep(450);
            captureBoard("four");
            scenario.onActivity(activity -> activity.bp.get(0).piece.performClick());
            waitFor(scenario, activity -> activity.isDiceMovableExtraChance);
            scenario.onActivity(activity -> {
                assertEquals(32, activity.bp.get(0).currBlock);
                assertEquals(26, activity.gp.get(0).currBlock);
                assertEquals(activity.bp.get(0).piece.getScaleX(), activity.gp.get(0).piece.getScaleX(), .001f);
            });
        }
    }

    @Test
    public void adjacentChoicesAndSharedStartStayTappable() throws Exception {
        for (boolean stacked : new boolean[]{false, true}) {
            try (ActivityScenario<MainActivity> scenario = launchMatch(1, 2)) {
                waitFor(scenario, a -> a.d.canRoll());
                scenario.onActivity(a -> {
                    a.switchPlayers();
                    assertEquals("green", a.currentPlayerColor);
                    putOnSquare(a.bp.get(0), 26, 0);
                    putOnSquare(a.bp.get(1), 26, 0);
                    int[] squares = {1, 0, stacked ? 0 : 6, 7};
                    for (int i = 0; i < squares.length; i++) putOnSquare(a.gp.get(i), squares[i], squares[i]);
                    a.placePieces();
                });
                if (stacked) {
                    SystemClock.sleep(350);
                    captureBoard("pair");
                }
                roll(scenario, 2);
                waitFor(scenario, a -> a.gp.get(3).isClickable);
                SystemClock.sleep(350);
                captureWindow(resumed(MainActivity.class), stacked ? "pairSelected" : "neighbors");
                scenario.onActivity(a -> {
                    MainActivity.Piece lower = a.gp.get(0), upper = a.gp.get(1);
                    assertTrue(lower.piece.getElevation() > upper.piece.getElevation());
                    assertEquals(View.VISIBLE, lower.readyToPick.getVisibility());
                    assertEquals(View.VISIBLE, upper.readyToPick.getVisibility());
                    assertEquals(View.VISIBLE, a.gp.get(2).readyToPick.getVisibility());
                    float ring = lower.readyToPick.getWidth() * lower.readyToPick.getScaleX() * lower.piece.getScaleX();
                    assertEquals(1.08025f * a.blockSize, ring, 1.0f);
                    assertEquals(lower.piece.getScaleX(), upper.piece.getScaleX(), .001f);
                    tapToken(a, upper.piece);
                });
                waitFor(scenario, a -> a.d.canRoll() && a.currentPlayerColor.equals("blue"));
                scenario.onActivity(a -> {
                    assertEquals(2, a.gp.get(1).currBlock);
                    assertEquals(1, a.gp.get(0).currBlock);
                    assertEquals(stacked ? 0 : 6, a.gp.get(2).currBlock);
                });
            }
        }
    }

    private void captureBoard(String name) throws java.io.IOException {
        android.app.Instrumentation runner = InstrumentationRegistry.getInstrumentation();
        android.graphics.Bitmap screen = runner.getUiAutomation().takeScreenshot();
        if (screen == null) return;
        java.io.File dir = runner.getTargetContext().getExternalFilesDir(null);
        try (java.io.FileOutputStream out = new java.io.FileOutputStream(new java.io.File(dir, name + ".png"))) {
            screen.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, out);
        } finally {
            screen.recycle();
        }
    }

    @Test
    public void captureSendsOpponentToYardAndGrantsExtraRoll() {
        try (ActivityScenario<MainActivity> scenario = launchMatch(1, 2)) {
            waitFor(scenario, activity -> activity.d.canRoll());
            scenario.onActivity(activity -> {
                putOnSquare(activity.bp.get(0), 29, 3);
                putOnSquare(activity.gp.get(0), 30, 30);
            });
            roll(scenario, 1);
            waitFor(scenario, activity -> activity.isDiceMovableExtraChance);
            scenario.onActivity(activity -> {
                assertEquals(30, activity.bp.get(0).currBlock);
                assertFalse(activity.gp.get(0).isAlive);
                assertEquals(-1, activity.gp.get(0).currBlock);
                assertEquals("blue", activity.currentPlayerColor);
            });
        }
    }

    @Test
    public void safeSquareProtectsOpponentAndEndsTurn() {
        try (ActivityScenario<MainActivity> scenario = launchMatch(1, 2)) {
            waitFor(scenario, activity -> activity.d.canRoll());
            scenario.onActivity(activity -> {
                putOnSquare(activity.bp.get(0), 33, 7);
                putOnSquare(activity.gp.get(0), 34, 34);
            });
            roll(scenario, 1);
            waitFor(scenario, activity -> activity.currentPlayerColor.equals("green"));
            scenario.onActivity(activity -> {
                assertEquals(34, activity.bp.get(0).currBlock);
                assertTrue(activity.gp.get(0).isAlive);
                assertEquals(34, activity.gp.get(0).currBlock);
                assertFalse(activity.isDiceMovableExtraChance);
            });
        }
    }

    @Test
    public void computerWaitsInBackgroundAndRollsOnceAfterResume() {
        AtomicInteger rolls = new AtomicInteger();
        try (ActivityScenario<MainActivity> scenario = launchMatch(4, 2)) {
            waitFor(scenario, activity -> activity.d.canRoll());
            scenario.onActivity(activity -> {
                activity.diceRandom = new Random() {
                    @Override
                    public int nextInt(int bound) {
                        rolls.incrementAndGet();
                        return 0;
                    }
                };
                activity.mainDiceImageView.performClick();
            });
            scenario.moveToState(Lifecycle.State.CREATED);
            SystemClock.sleep(350);
            assertEquals(1, rolls.get());
            scenario.moveToState(Lifecycle.State.RESUMED);
            waitFor(scenario, activity -> activity.currentPlayerColor.equals("blue")
                    && activity.d.canRoll());
            assertEquals(2, rolls.get());
        }
    }

    @Test
    public void computerChoosesACaptureOverAnotherLegalMove() {
        AtomicInteger rolls = new AtomicInteger();
        try (ActivityScenario<MainActivity> scenario = launchMatch(4, 2)) {
            waitFor(scenario, activity -> activity.d.canRoll());
            scenario.onActivity(activity -> {
                putOnSquare(activity.bp.get(0), 27, 1);
                putOnSquare(activity.gp.get(0), 28, 28);
                putOnSquare(activity.gp.get(1), 31, 31);
                activity.diceRandom = new Random() {
                    @Override
                    public int nextInt(int bound) {
                        return rolls.getAndIncrement() == 0 ? 1 : 0;
                    }
                };
                activity.mainDiceImageView.performClick();
            });
            waitFor(scenario, activity -> !activity.bp.get(0).isAlive);
            scenario.onActivity(activity -> assertTrue(activity.gp.get(0).currBlock >= 29));
        }
    }

    @Test
    public void completeQuickMatchShowsWinnerAndRestoresResults() throws Exception {
        Context app = ApplicationProvider.getApplicationContext();
        SavedMatch slot = new SavedMatch(app);
        try (ActivityScenario<MainActivity> original = launchMatch(3, 2)) {
            waitFor(original, a -> a.d.canRoll());
            original.onActivity(a -> {
                try {
                    slot.save(a.getIntent(), a.snapshot());
                } catch (Exception error) { throw new AssertionError(error); }
            });
        }
        try (ActivityScenario<MainActivity> scenario = ActivityScenario.launch(slot.resume(app))) {
            assertTrue(slot.exists());
            for (int step = 0; step < 9; step++) {
                rollAndPickBluePiece(scenario, 6);
            }
            rollAndPickBluePiece(scenario, 2);
            waitFor(scenario, activity -> activity.congratulationslayout.getVisibility() == View.VISIBLE);
            assertFalse(slot.exists());
            scenario.recreate();
            scenario.onActivity(activity -> {
                assertEquals(View.VISIBLE, activity.congratulationslayout.getVisibility());
                assertEquals("First", activity.wlistname1.getText().toString());
                assertEquals(View.GONE, activity.mainDiceImageView.getVisibility());
                assertTrue(activity.bp.get(0).hasCompletedItsPurpose);
                assertEquals(View.VISIBLE, activity.crownIndex1.getVisibility());
                assertEquals(View.VISIBLE, activity.findViewById(R.id.bleftdicebg).getVisibility());
            });
        }
    }

    @Test
    public void oneTokenOutStartsEachPlayerWithATokenOnItsStartSquare() {
        Context app = ApplicationProvider.getApplicationContext();
        Intent match = new Intent(app, MainActivity.class)
                .putExtra("nop", 2).putExtra("type", 1).putExtra("color", "blue")
                .putExtra("normalPiece", true).putExtra("oneTokenOut", true)
                .putExtra("player2name", "Second").putExtra("player3name", "First");
        try (ActivityScenario<MainActivity> scenario = ActivityScenario.launch(match)) {
            waitFor(scenario, activity -> activity.d.canRoll());
            scenario.onActivity(activity -> {
                for (MainActivity.Piece piece : activity.bp) {
                    assertEquals(piece == activity.bp.get(0), piece.isAlive);
                }
                assertTrue(activity.gp.get(0).isAlive);
                assertFalse(activity.gp.get(1).isAlive);
            });
            scenario.recreate();
            scenario.onActivity(activity -> {
                assertTrue(activity.bp.get(0).isAlive);
                assertTrue(activity.gp.get(0).isAlive);
            });
        }
    }

    @Test
    public void boardLayoutMovesTheWholeMatchAndPreservesTokenTaps() {
        Context app = ApplicationProvider.getApplicationContext();
        Intent match = new Intent(app, MainActivity.class)
                .putExtra("nop", 2).putExtra("type", 1).putExtra("color", "blue")
                .putExtra("normalPiece", true).putExtra("oneTokenOut", true)
                .putExtra("player2name", "Second").putExtra("player3name", "First");
        AtomicInteger firstSize = new AtomicInteger();
        AtomicInteger firstTop = new AtomicInteger();
        AtomicInteger diceGap = new AtomicInteger();
        AtomicInteger labelOffset = new AtomicInteger();
        AtomicInteger adjustedSize = new AtomicInteger();

        try (ActivityScenario<MainActivity> scenario = ActivityScenario.launch(match)) {
            waitFor(scenario, activity -> activity.d.canRoll() && activity.ludoBoard.getWidth() > 0);
            scenario.onActivity(activity -> {
                View frame = activity.findViewById(R.id.relativeLayout);
                firstTop.set(frame.getTop());
                firstSize.set(activity.ludoBoard.getWidth());
                diceGap.set(frame.getPaddingTop() + frame.getTop() - activity.findViewById(R.id.trightdicebg).getBottom());
                labelOffset.set(activity.playername2.getTop() - frame.getTop());

                openBoardLayout(activity);
                activity.boardLayoutDialog.<Slider>findViewById(R.id.board_vertical_position).setValue(15);
                activity.boardLayoutDialog.<Slider>findViewById(R.id.board_side_padding).setValue(28);
            });
            waitFor(scenario, activity -> activity.ludoBoard.getWidth() < firstSize.get());
            scenario.onActivity(activity -> {
                View frame = activity.findViewById(R.id.relativeLayout);
                adjustedSize.set(activity.ludoBoard.getWidth());
                assertTrue("The board should move higher", frame.getTop() < firstTop.get());
                assertEquals(adjustedSize.get(), activity.ludoBoard.getHeight());
                View tray = activity.findViewById(R.id.trightdicebg);
                int gap = frame.getPaddingTop() + frame.getTop() - tray.getBottom();
                assertTrue(gap > 0 && gap <= diceGap.get());
                assertEquals(5f * tray.getHeight() / 62f, gap, 1f);
                assertEquals(115f * tray.getHeight() / 62f, tray.getWidth(), 1.5f);
                assertEquals(labelOffset.get(), activity.playername2.getTop() - frame.getTop());
                int left = frame.getLeft() - activity.completeBackground.getPaddingLeft();
                int right = activity.completeBackground.getWidth()
                        - activity.completeBackground.getPaddingRight() - frame.getRight();
                assertTrue(left > 0 && Math.abs(left - right) <= 1);
                assertEquals(15, activity.sharedPreferences.getInt(MainActivity.BOARD_POSITION_PREF, -1));
                assertEquals(28, activity.sharedPreferences.getInt(MainActivity.BOARD_PADDING_PREF, -1));
                activity.boardLayoutDialog.dismiss();
            });
            waitFor(scenario, activity -> activity.d.canRoll());
            roll(scenario, 6);
            waitFor(scenario, activity -> activity.bp.get(0).isClickable);
            scenario.onActivity(activity -> {
                MainActivity.Piece piece = activity.bp.get(0);
                assertEquals(piece.startPosition, piece.currBlock);
                // Blue starts in column 6, row 13 with its foot on the center of the cell.
                float cell = adjustedSize.get() / 15f;
                assertEquals(6.5f * cell, piece.piece.getTranslationX() + piece.piece.getPivotX(), 0.5f);
                assertEquals(13.5f * cell, piece.piece.getTranslationY() + piece.piece.getPivotY(), 0.5f);
                tapToken(activity, piece.piece);
            });
            waitFor(scenario, activity -> activity.bp.get(0).numberOfSteps == 6 && activity.d.canRoll());
        }
    }

    @Test
    public void boardLayoutLoadsSavedSettingsInANewMatchAndCanReset() {
        Context app = ApplicationProvider.getApplicationContext();
        assertTrue(app.getSharedPreferences("LudoModUser", Context.MODE_PRIVATE).edit()
                .putInt(MainActivity.BOARD_POSITION_PREF, 15)
                .putInt(MainActivity.BOARD_PADDING_PREF, 28).commit());
        AtomicInteger savedSize = new AtomicInteger();
        AtomicInteger savedTop = new AtomicInteger();

        try (ActivityScenario<MainActivity> scenario = launchMatch(1, 2)) {
            waitFor(scenario, activity -> activity.d.canRoll() && activity.ludoBoard.getWidth() > 0);
            scenario.onActivity(activity -> {
                View frame = activity.findViewById(R.id.relativeLayout);
                savedSize.set(activity.ludoBoard.getWidth());
                savedTop.set(frame.getTop());
                openBoardLayout(activity);
                assertEquals(15f, activity.boardLayoutDialog.<Slider>findViewById(R.id.board_vertical_position)
                        .getValue(), 0f);
                assertEquals(28f, activity.boardLayoutDialog.<Slider>findViewById(R.id.board_side_padding)
                        .getValue(), 0f);
                activity.boardLayoutDialog.getButton(androidx.appcompat.app.AlertDialog.BUTTON_NEUTRAL)
                        .performClick();
            });
            waitFor(scenario, activity -> activity.ludoBoard.getWidth() > savedSize.get());
            scenario.onActivity(activity -> {
                assertTrue(activity.findViewById(R.id.relativeLayout).getTop() > savedTop.get());
                assertEquals(BoardLayout.CENTER, activity.sharedPreferences.getInt(MainActivity.BOARD_POSITION_PREF, -1));
                assertEquals(BoardLayout.DEFAULT_PADDING_DP,
                        activity.sharedPreferences.getInt(MainActivity.BOARD_PADDING_PREF, -1));
            });
        }
    }

    @Test
    public void motionSettingsPersistAndReset() {
        try (ActivityScenario<MainActivity> scenario = launchMatch(1, 2)) {
            waitFor(scenario, activity -> activity.d.canRoll());
            scenario.onActivity(activity -> {
                openBoardLayout(activity);
                activity.boardLayoutDialog.<Slider>findViewById(R.id.token_speed).setValue(62);
                activity.boardLayoutDialog.findViewById(R.id.token_plus).performClick();
                activity.boardLayoutDialog.<Slider>findViewById(R.id.ring_speed).setValue(75);
                activity.boardLayoutDialog.findViewById(R.id.ring_minus).performClick();
                activity.boardLayoutDialog.findViewById(R.id.token_slide).performClick();
                activity.boardLayoutDialog.dismiss();
            });
            scenario.recreate();
            scenario.onActivity(activity -> {
                assertTrue(activity.motion.slide);
                assertEquals(397, activity.motion.stepMillis());
                assertEquals(1351, activity.motion.ringMillis());
            });
            rollAndPickBluePiece(scenario, 6);
            waitFor(scenario, activity -> activity.d.canRoll());
            scenario.onActivity(activity -> {
                openBoardLayout(activity);
                assertEquals(63f, activity.boardLayoutDialog.<Slider>findViewById(R.id.token_speed).getValue(), 0f);
                assertEquals(74f, activity.boardLayoutDialog.<Slider>findViewById(R.id.ring_speed).getValue(), 0f);
                activity.boardLayoutDialog.getButton(androidx.appcompat.app.AlertDialog.BUTTON_NEUTRAL)
                        .performClick();
                assertEquals(250, activity.motion.stepMillis());
                assertEquals(1000, activity.motion.ringMillis());
                assertFalse(activity.motion.slide);
            });
        }
    }

    private void openBoardLayout(MainActivity activity) {
        assertTrue(activity.ingamemenubtn.performClick());
        assertTrue(activity.findViewById(R.id.board_layout_menu_item).performClick());
        assertNotNull(activity.boardLayoutDialog);
    }

    @Test
    public void trayEdgeRollsOnceOnlyForTheActivePlayer() {
        try (ActivityScenario<MainActivity> scenario = launchMatch(1, 2)) {
            waitFor(scenario, activity -> activity.d.canRoll());
            AtomicInteger rolls = new AtomicInteger();
            scenario.onActivity(activity -> {
                activity.diceRandom = new Random() {
                    @Override
                    public int nextInt(int bound) {
                        rolls.incrementAndGet();
                        return 5;
                    }
                };
                activity.findViewById(R.id.trightdicebg).performClick();
                assertEquals(0, rolls.get());
                View tray = activity.findViewById(R.id.bleftdicebg);
                tapAt(activity, tray, 0.04f);
                tapAt(activity, tray, 0.06f);
            });
            waitFor(scenario, activity -> activity.currentPlayerDice == 6 && !activity.d.isRolling);
            scenario.onActivity(activity -> {
                activity.findViewById(R.id.bleftdicebg).performClick();
                assertEquals(1, rolls.get());
            });
        }
    }

    @Test
    public void fingerSideRollsOnAllFourSidesAndSettingPersists() throws Exception {
        try (ActivityScenario<MainActivity> scenario = launchMatch(1, 4)) {
            waitFor(scenario, a -> a.d.canRoll());
            scenario.onActivity(a -> {
                assertEquals(20, a.diceReach);
                openBoardLayout(a);
                a.boardLayoutDialog.<Slider>findViewById(R.id.dice_reach).setValue(44);
            });
            SystemClock.sleep(650);
            captureWindow(resumed(MainActivity.class), "diceSetting");
            scenario.onActivity(a -> a.boardLayoutDialog.dismiss());
            waitFor(scenario, a -> a.d.canRoll());
            scenario.recreate();
            waitFor(scenario, a -> a.d.canRoll());
            AtomicInteger rolls = new AtomicInteger();
            for (int turn = 1; turn <= 4; turn++) {
                final int expected = turn;
                scenario.onActivity(a -> {
                    assertEquals(44, a.diceReach);
                    a.diceRandom = new Random() {
                        @Override public int nextInt(int bound) { rolls.incrementAndGet(); return 0; }
                    };
                    int seat = a.currentPlayerPosition - 1;
                    int[] trays = {R.id.tleftdicebg, R.id.trightdicebg, R.id.bleftdicebg, R.id.brightdicebg};
                    int[] origin = new int[2];
                    float dp = a.getResources().getDisplayMetrics().density;
                    View tray = a.findViewById(trays[seat]);
                    tray.getLocationInWindow(origin);
                    float x = origin[0] + tray.getWidth() / 2f;
                    float y = origin[1] + tray.getHeight() / 2f;
                    float sign = seat < 2 ? -1 : 1;
                    assertFalse(a.inDiceTarget(x, y - sign * 45 * dp));
                    assertFalse(a.inDiceTarget(x, y + sign * 85 * dp));
                    assertTrue(a.inDiceTarget(x, y + sign * 68 * dp));
                    dispatchTap(a, x, y - sign * 45 * dp);
                    dispatchTap(a, x, y + sign * 85 * dp);
                    tapAt(a, a.findViewById(trays[(seat + 1) % 4]), 0.5f);
                    assertEquals(expected - 1, rolls.get());
                    tapPoint(a, x, y + sign * 68 * dp);
                    assertEquals(expected, rolls.get());
                });
                waitFor(scenario, a -> a.d.canRoll());
            }
            scenario.onActivity(a -> {
                openBoardLayout(a);
                a.boardLayoutDialog.getButton(androidx.appcompat.app.AlertDialog.BUTTON_NEUTRAL).performClick();
                assertEquals(20, a.diceReach);
                a.boardLayoutDialog.dismiss();
            });
        }
    }

    @Test
    public void tapFirstBlueInSixPinStack() throws Exception {
        try (ActivityScenario<MainActivity> scenario = launchMatch(1, 4)) {
            waitFor(scenario, a -> a.d.canRoll());
            scenario.onActivity(a -> {
                for (int i = 0; i < 4; i++) {
                    int block = Math.max(0, i - 1);
                    putOnSquare(a.bp.get(i), block, 26 + block);
                    putOnSquare(a.rp.get(i), 0, 13);
                }
                a.placePieces();
            });
            roll(scenario, 2);
            waitFor(scenario, a -> a.bp.get(3).isClickable);
            SystemClock.sleep(400);
            captureWindow(resumed(MainActivity.class), "crowd");
            scenario.onActivity(a -> {
                for (MainActivity.Piece p : a.bp) assertEquals(View.VISIBLE, p.readyToPick.getVisibility());
                tapToken(a, a.bp.get(0).piece);
            });
            waitFor(scenario, a -> a.d.canRoll());
            scenario.onActivity(a -> {
                assertEquals(2, a.bp.get(0).currBlock);
                assertEquals(0, a.bp.get(1).currBlock);
            });
            captureWindow(resumed(MainActivity.class), "crowdAfter");
        }
    }

    @Test
    public void oppositePinAndFrontRowCanAlsoBePicked() throws Exception {
        for (int index : new int[]{1, 2}) {
            try (ActivityScenario<MainActivity> scenario = launchMatch(1, 4)) {
                waitFor(scenario, a -> a.d.canRoll());
                scenario.onActivity(a -> {
                    putOnSquare(a.bp.get(0), 0, 26);
                    putOnSquare(a.bp.get(1), 0, 26);
                    putOnSquare(a.bp.get(2), 1, 27);
                    a.placePieces();
                });
                roll(scenario, 2);
                waitFor(scenario, a -> a.bp.get(2).isClickable);
                scenario.onActivity(a -> tapToken(a, a.bp.get(index).piece));
                waitFor(scenario, a -> a.d.canRoll());
                scenario.onActivity(a -> {
                    assertEquals(0, a.bp.get(0).currBlock);
                    assertEquals(index == 1 ? 2 : 0, a.bp.get(1).currBlock);
                    assertEquals(index == 2 ? 3 : 1, a.bp.get(2).currBlock);
                });
            }
        }
    }

    private void tapToken(MainActivity activity, View token) {
        tapAt(activity, token, 0.5f);
    }

    private void tapAt(MainActivity activity, View token, float fraction) {
        int[] location = new int[2];
        token.getLocationInWindow(location);
        float x = location[0] + token.getWidth() * token.getScaleX() * fraction;
        float y = location[1] + token.getHeight() * token.getScaleY() / 2f;
        tapPoint(activity, x, y);
    }

    private void tapPoint(MainActivity activity, float x, float y) {
        assertTrue(dispatchTap(activity, x, y));
    }

    // A miss on blank space may legitimately be unhandled. Always send both events.
    private boolean dispatchTap(MainActivity activity, float x, float y) {
        long time = SystemClock.uptimeMillis();
        MotionEvent down = MotionEvent.obtain(time, time, MotionEvent.ACTION_DOWN, x, y, 0);
        MotionEvent up = MotionEvent.obtain(time, time, MotionEvent.ACTION_UP, x, y, 0);
        try {
            boolean pressed = activity.dispatchTouchEvent(down);
            boolean released = activity.dispatchTouchEvent(up);
            return pressed && released;
        } finally {
            down.recycle();
            up.recycle();
        }
    }

    private void verifyBoard(int mode, int count, int activePieces) {
        try (ActivityScenario<MainActivity> scenario = launchMatch(mode, count)) {
            waitFor(scenario, activity -> activity.d.canRoll() && activity.ludoBoard.getWidth() > 0);
            scenario.onActivity(activity -> {
                assertEquals(count, activity.players.size());
                assertEquals(mode, activity.gametype);
                assertEquals(activity.ludoBoard.getWidth(), activity.ludoBoard.getHeight());
                assertTrue(activity.ludoBoard.getWidth() <= activity.completeBackground.getWidth()
                        - activity.completeBackground.getPaddingLeft()
                        - activity.completeBackground.getPaddingRight());
                int alive = 0;
                for (MainActivity.Piece piece : activity.bp) {
                    if (piece.isAlive) {
                        alive++;
                    }
                }
                assertEquals(activePieces, alive);
            });
        }
    }

    private ActivityScenario<MainActivity> launchMatch(int mode, int playerCount) {
        Context app = ApplicationProvider.getApplicationContext();
        Intent match = new Intent(app, MainActivity.class)
                .putExtra("nop", playerCount).putExtra("type", mode).putExtra("color", "blue")
                .putExtra("normalPiece", true)
                .putExtra("player1name", playerCount == 2 ? "Unused" : "First")
                .putExtra("player2name", "Second").putExtra("player3name",
                        playerCount == 2 ? "First" : "Third")
                .putExtra("player4name", "Fourth").putExtra("player2bot", mode == 4)
                .putExtra("player3bot", mode == 4 && playerCount == 4)
                .putExtra("player4bot", mode == 4 && playerCount == 4);
        return ActivityScenario.launch(match);
    }

    private void roll(ActivityScenario<MainActivity> scenario, int value) {
        scenario.onActivity(activity -> {
            activity.diceRandom = new Random() {
                @Override
                public int nextInt(int bound) {
                    return value - 1;
                }
            };
            assertTrue(activity.mainDiceImageView.performClick());
        });
    }

    private void rollAndPickBluePiece(ActivityScenario<MainActivity> scenario, int roll) {
        waitFor(scenario, activity -> activity.d.canRoll());
        roll(scenario, roll);
        waitFor(scenario, activity -> activity.currentPlayerDice == roll);
        scenario.onActivity(activity -> assertTrue(activity.bp.get(0).piece.performClick()));
    }

    private void putOnSquare(MainActivity.Piece piece, int square, int steps) {
        piece.isAlive = true;
        piece.currBlock = square;
        piece.numberOfSteps = steps;
    }

    private interface Condition<T extends Activity> {
        boolean check(T activity);
    }

    private <T extends Activity> void waitFor(ActivityScenario<T> scenario, Condition<T> condition) {
        AtomicBoolean found = new AtomicBoolean();
        long deadline = SystemClock.uptimeMillis() + 30_000;
        do {
            scenario.onActivity(activity -> found.set(condition.check(activity)));
            if (found.get()) {
                return;
            }
            SystemClock.sleep(30);
        } while (SystemClock.uptimeMillis() < deadline);
        fail("Timed out waiting for the match");
    }

    @Test
    public void liveReturnsAndStacks() throws Exception {
        org.junit.Assume.assumeTrue("Record on the animation-enabled pass",
                "true".equals(InstrumentationRegistry.getArguments().getString("motion")));
        assertTrue(android.animation.ValueAnimator.areAnimatorsEnabled());
        StringBuilder samples = new StringBuilder("ms,distance,alive,canRoll,x,y,angle,blueX,blueY,greenScale\n");
        AtomicInteger distance = new AtomicInteger();
        AtomicBoolean lockedInTransit = new AtomicBoolean();
        AtomicBoolean earlyRoll = new AtomicBoolean();
        try (ActivityScenario<MainActivity> scenario = launchMatch(1, 4)) {
            waitFor(scenario, a -> a.d.canRoll());
            scenario.onActivity(a -> {
                MainActivity.Piece red = a.rp.get(0), blue = a.bp.get(0);
                a.ludoBoard.getViewTreeObserver().addOnPreDrawListener(() -> {
                    // ActivityScenario can wait until the main thread is idle. Observe the gate
                    // on the frames that actually draw a returning pin, before the final callback.
                    if (distance.get() > 0 && !red.isAlive &&
                            (Math.abs(red.piece.getTranslationX() - red.defX) > .5f ||
                             Math.abs(red.piece.getTranslationY() - red.defY) > .5f)) {
                        if (a.d.canRoll()) earlyRoll.set(true);
                        else lockedInTransit.set(true);
                    }
                    samples.append(SystemClock.uptimeMillis()).append(',').append(distance.get())
                            .append(',').append(red.isAlive).append(',').append(a.d.canRoll())
                            .append(',').append(red.piece.getTranslationX())
                            .append(',').append(red.piece.getTranslationY())
                            .append(',').append(blue.readyToPick.getRotation())
                            .append(',').append(blue.piece.getTranslationX())
                            .append(',').append(blue.piece.getTranslationY())
                            .append(',').append(a.gp.get(0).piece.getScaleX()).append('\n');
                    return true;
                });
            });
            for (int n : new int[]{6, 17, 19, 33, 35}) {
                scenario.onActivity(a -> {
                    lockedInTransit.set(false);
                    earlyRoll.set(false);
                    distance.set(n);
                    int hit = (a.rp.get(0).startPosition + n) % 52;
                    putOnSquare(a.rp.get(0), hit, n);
                    putOnSquare(a.bp.get(0), (hit + 51) % 52, (hit + 25) % 52);
                    a.placePieces();
                });
                SystemClock.sleep(350);
                roll(scenario, 1);
                waitFor(scenario, a -> !a.rp.get(0).isAlive);
                waitFor(scenario, a -> a.d.canRoll());
                assertTrue("No locked frames recorded for " + n, lockedInTransit.get());
                assertFalse("Dice enabled during return for " + n, earlyRoll.get());
                scenario.onActivity(a -> {
                    MainActivity.Piece red = a.rp.get(0);
                    assertEquals(red.defX, red.piece.getTranslationX(), .01f);
                    assertEquals(red.defY, red.piece.getTranslationY(), .01f);
                    assertTrue(a.isDiceMovableExtraChance);
                    assertEquals("blue", a.currentPlayerColor);
                });
                SystemClock.sleep(260);
            }
            AtomicReference<MainActivity> board = new AtomicReference<>();
            java.util.concurrent.CountDownLatch selected = new java.util.concurrent.CountDownLatch(1);
            scenario.onActivity(a -> {
                board.set(a);
                // A continuously animated ring need never leave the main queue idle.
                // Observe its first draw and inject the touch directly on the UI thread.
                a.ludoBoard.getViewTreeObserver().addOnPreDrawListener(() -> {
                    if (a.bp.get(0).isClickable) selected.countDown();
                    return true;
                });
                distance.set(0);
                putOnSquare(a.bp.get(0), 26, 0);
                putOnSquare(a.gp.get(0), 26, 26);
                putOnSquare(a.gp.get(1), 0, 0);
                putOnSquare(a.rp.get(1), 0, 13);
                putOnSquare(a.yp.get(1), 0, 39);
                putOnSquare(a.rp.get(2), 39, 0);
                putOnSquare(a.gp.get(2), 39, 39);
                putOnSquare(a.yp.get(2), 39, 26);
                putOnSquare(a.yp.get(3), 58, 51);
                putOnSquare(a.gp.get(3), 13, 13);
                a.placePieces();
                assertTrue(a.gp.get(3).piece.getElevation() > a.yp.get(3).piece.getElevation());
                assertFalse(a.gp.get(0).piece.isClickable());
            });
            SystemClock.sleep(400);
            captureBoard("stacks");
            roll(scenario, 6);
            assertTrue("Selection never drawn", selected.await(15, java.util.concurrent.TimeUnit.SECONDS));
            SystemClock.sleep(1300);
            captureBoard("selected");
            MainActivity match = board.get();
            InstrumentationRegistry.getInstrumentation().runOnMainSync(
                    () -> tapToken(match, match.bp.get(0).piece));
            waitFor(scenario, a -> a.bp.get(0).numberOfSteps == 6 && a.d.canRoll());
            SystemClock.sleep(350);
            captureBoard("landed");
        } finally {
            Context app = ApplicationProvider.getApplicationContext();
            try (java.io.FileWriter out = new java.io.FileWriter(
                    new java.io.File(app.getExternalFilesDir(null), "motion.csv"))) {
                out.write(samples.toString());
            }
        }
    }

    @Test
    public void pauseDuringCaptureSettlesBothPiecesOnce() {
        try (ActivityScenario<MainActivity> scenario = launchMatch(1, 2)) {
            waitFor(scenario, a -> a.d.canRoll());
            scenario.onActivity(a -> {
                putOnSquare(a.bp.get(0), 29, 3);
                putOnSquare(a.gp.get(0), 30, 30);
                a.placePieces();
            });
            roll(scenario, 1);
            waitFor(scenario, a -> !a.gp.get(0).isAlive);
            scenario.recreate();
            waitFor(scenario, a -> a.d.canRoll());
            scenario.onActivity(a -> {
                assertEquals("blue", a.currentPlayerColor);
                assertEquals(30, a.bp.get(0).currBlock);
                assertEquals(-1, a.gp.get(0).currBlock);
                assertTrue(a.isDiceMovableExtraChance);
            });
        }
    }
}
