package com.vinaykpro.ludoking;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.os.SystemClock;
import android.view.View;

import androidx.lifecycle.Lifecycle;
import androidx.test.core.app.ActivityScenario;
import androidx.test.core.app.ApplicationProvider;
import androidx.test.ext.junit.runners.AndroidJUnit4;
import androidx.test.platform.app.InstrumentationRegistry;
import androidx.test.runner.lifecycle.ActivityLifecycleMonitorRegistry;
import androidx.test.runner.lifecycle.Stage;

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
    @Before
    public void useAQuietGuestProfile() {
        Context app = ApplicationProvider.getApplicationContext();
        assertTrue(app.getSharedPreferences("LudoModUser", Context.MODE_PRIVATE).edit()
                .putBoolean("logged", true).putString("username", "Test Guest")
                .putBoolean("sound", false).putBoolean("music", false).commit());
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
    public void completeQuickMatchShowsWinnerAndRestoresResults() {
        try (ActivityScenario<MainActivity> scenario = launchMatch(3, 2)) {
            for (int step = 0; step < 9; step++) {
                rollAndPickBluePiece(scenario, 6);
            }
            rollAndPickBluePiece(scenario, 2);
            waitFor(scenario, activity -> activity.congratulationslayout.getVisibility() == View.VISIBLE);
            scenario.recreate();
            scenario.onActivity(activity -> {
                assertEquals(View.VISIBLE, activity.congratulationslayout.getVisibility());
                assertEquals("First", activity.wlistname1.getText().toString());
                assertEquals(View.GONE, activity.mainDiceImageView.getVisibility());
                assertTrue(activity.bp.get(0).hasCompletedItsPurpose);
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
}
