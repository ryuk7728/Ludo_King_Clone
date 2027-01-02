package com.vinaykpro.ludoking;

import static android.view.View.GONE;

import androidx.activity.OnBackPressedCallback;
import androidx.annotation.NonNull;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.appcompat.content.res.AppCompatResources;
import androidx.constraintlayout.widget.ConstraintLayout;
import androidx.core.content.res.ResourcesCompat;

import android.animation.Animator;
import android.animation.AnimatorListenerAdapter;
import android.animation.AnimatorSet;
import android.animation.ObjectAnimator;
import android.animation.PropertyValuesHolder;
import android.animation.ValueAnimator;
import android.annotation.SuppressLint;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.PorterDuff;
import android.graphics.drawable.AnimationDrawable;
import android.graphics.drawable.Drawable;
import android.media.MediaPlayer;
import android.media.AudioAttributes;
import android.media.SoundPool;
import android.graphics.drawable.GradientDrawable;
import android.util.SparseIntArray;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.util.DisplayMetrics;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.view.Window;
import android.view.animation.AlphaAnimation;
import android.view.animation.Animation;
import android.view.animation.AnimationUtils;
import android.view.animation.AnticipateInterpolator;
import android.view.animation.LinearInterpolator;
import android.view.animation.OvershootInterpolator;
import android.widget.ImageView;
import android.widget.RelativeLayout;
import android.widget.TextView;

import com.bumptech.glide.Glide;
import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.slider.Slider;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Random;

public class MainActivity extends AppCompatActivity {
    static final String DICE_REACH_PREF = "board.diceReach";
    static final int DEFAULT_REACH = 20;
    int diceReach;
    private final int[] touchLocation = new int[2];
    private View touchTarget;
    private boolean trackingTap;
    private float downX, downY;

    static final String BOARD_PADDING_PREF = "board_side_padding_dp";
    static final String BOARD_POSITION_PREF = "board_vertical_position";

    DisplayMetrics displayMetrics;
    private int boardSize;
    private RelativeLayout boardFrame;
    private int boardSidePaddingDp;
    private int boardVerticalPosition;
    private static final String TOKEN_SPEED = "motion.token";
    private static final String RING_SPEED = "motion.ring";
    private static final String SLIDE = "motion.slide";
    MotionSettings motion = new MotionSettings(100, 100, false);
    AlertDialog boardLayoutDialog;
    private final BoardEffects.YardSpots yardSpots = new BoardEffects.YardSpots();
    ImageView ludoBoard,redHomeBlink,red1activecircle,red2activecircle,red3activecircle,red4activecircle;
    View step1,step2,step3,step4,step5,step6;
    ConstraintLayout completeBackground,redpiece1,redpiece2,redpiece3,redpiece4,greenpiece1,greenpiece2,greenpiece3,greenpiece4,bluepiece1,bluepiece2,bluepiece3,bluepiece4,yellowpiece1,yellowpiece2,yellowpiece3,yellowpiece4;


    TextView playername1,playername2,playername3,playername4;


    int gametype = 1;

    int nop;

    private static final int[] COLUMNS = {
            8, 8, 8, 8, 8, 9, 10, 11, 12, 13, 14, 14, 14,
            13, 12, 11, 10, 9, 8, 8, 8, 8, 8, 8, 7, 6,
            6, 6, 6, 6, 6, 5, 4, 3, 2, 1, 0, 0, 0,
            1, 2, 3, 4, 5, 6, 6, 6, 6, 6, 6, 7, 8,
            7, 7, 7, 7, 7, 7, 13, 12, 11, 10, 9, 8, 7, 7, 7, 7, 7, 7, 1, 2, 3, 4, 5, 6
    };
    private static final int[] ROWS = {
            1, 2, 3, 4, 5, 6, 6, 6, 6, 6, 6, 7, 8,
            8, 8, 8, 8, 8, 9, 10, 11, 12, 13, 14, 14, 14,
            13, 12, 11, 10, 9, 8, 8, 8, 8, 8, 8, 7, 6,
            6, 6, 6, 6, 6, 5, 4, 3, 2, 1, 0, 0, 0,
            1, 2, 3, 4, 5, 6, 7, 7, 7, 7, 7, 7, 13, 12, 11, 10, 9, 8, 7, 7, 7, 7, 7, 7
    };

    private final float[] x = new float[COLUMNS.length];
    private final float[] y = new float[ROWS.length];

    ImageView mainDiceImageView,hintArrow;

    int reddicevalue,greendicevalue,bluedicevalue,yellowdicevalue;

    float pos1[][],pos2[][],pos3[][],pos4[][];

    private float pinScale, pivotX, pivotY;

    Drawable redCircle,greenCircle,blueCircle,yellowCircle;

    List<Player> players;

    String currentPlayerColor = "";
    int currentPlayerPosition = 3;

    int currentPlayerDice = -1;

    int currentPlayerIndex = 0;

    String currentPlayerName;

    int currentPlayerSelectedIndex = 0;

    List<Piece> rp,gp,bp,yp;

    int[] wBlocks52,wBlocks58,wBlocks64,wBlocks70;

    boolean isDiceMovableExtraChance = false;
    Dice d;

    MediaPlayer congratulationSound;
    private SoundPool cues;
    private final SparseIntArray cueIds = new SparseIntArray();
    private final SparseIntArray streams = new SparseIntArray();
    private BoardEffects.Burst burst;
    int sizeOfBox;

    float blockSize;



    boolean normalPiece = true;

    private AnimatorSet[] animatorSets;

    ImageView crownIndex1,crownIndex2,crownIndex3,crownIndex4;

    int currentWinnerPosition = 1;

    // ingame menu button and items
    ConstraintLayout ingamemenuitemslayout;
    ImageView ingamemenubtn,menuremoveplayersbtn,menuexitbtn;

    // ingameexitgamelayout
    ConstraintLayout quitgamelayout;
    ImageView ingameyesbtn,ingamenobtn,ingamesoundbtn,ingamemusicbtn;

    // ingame rmp layout
    ConstraintLayout ingamermplayout,rmp1bg,rmp2bg,rmp3bg,rmp4bg;
    ImageView rmpp1piece,rmpp2piece,rmpp3piece,rmpp4piece,rmpp1removeicon,rmpp2removeicon,rmpp3removeicon,rmpp4removeicon,rmpbackbtn,rmpmenubtn;
    TextView rmpp1name, rmpp2name,rmpp3name,rmpp4name;

    // ingmae rmp sublayout confirmrmplayout
    ConstraintLayout confirmrmplayout;
    ImageView selectedrmppiece,confirmrmpyesbtn,confirmrmpnobtn;

    int selectedconfirmrmpplayerindex = -1;


    // players exit boxes
    ImageView p1exitbox,p2exitbox,p3exitbox,p4exitbox;
    String player1color,player2color,player3color,player4color;
    String player1name,player2name,player3name,player4name;


    // Congratulations screen
    ConstraintLayout congratulationslayout;
    ImageView congratsmenubtn,congratssoundbtn,congratssharebtn,congratsreplaybtn;

    ConstraintLayout winnerlistp1layout,winnerlistp2layout,winnerlistp3layout,winnerlistp4layout;
    ImageView wlistcrown1,wlistcrown2,wlistcrown3,wlistcrown4,wlistpiece1,wlistpiece2,wlistpiece3,wlistpiece4,wlistwinorlose1,wlistwinorlose2,wlistwinorlose3,wlistwinorlose4;
    TextView wlistname1,wlistname2,wlistname3,wlistname4;


    private final Handler globalHandler = new Handler(Looper.getMainLooper());
    private ObjectAnimator hintAnimation;
    private Player currentPlayer;
    private boolean foreground;
    private boolean matchStarted;
    private boolean oneTokenOut;
    private boolean gameOver;
    private boolean settlingTurn;
    private int lastDiceFace = 1;
    private final ArrayList<String> winnerColors = new ArrayList<>();
    private final ArrayList<String> removedColors = new ArrayList<>();
    private Runnable pendingTurn;
    private final Runnable turnTick = this::finishPendingTurn;
    private final Runnable botTurn = () -> {
        if (currentPlayer != null && currentPlayer.isBot) {
            d.roll();
        }
    };
    private final HashSet<MediaPlayer> effects = new HashSet<>();
    Random diceRandom = new Random();

    SharedPreferences sharedPreferences;

    boolean isSoundOn=true,isMusicOn=false;

    int botwins=0,botloses=0;

    ImageView gameStartImageView;

    class Piece
    {
        // managed by constructor
        String colour;
        ConstraintLayout piece;
        ImageView readyToPick;
        int startPosition;

        int numberOfSteps = 0;

        int endPosition;
        float defX;
        float defY;

        int diceValue;

        // managed at runtime
        boolean isAlive = false;
        boolean isClickable;
        boolean isBotPiece;
        boolean isReadyToEnterWinnerZone = false;
        int currBlock = -1;

        boolean hasCompletedItsPurpose = false;

        int currWinnerBlock = 0;

        int[] winnerBlocks;

        ImageView pieceIcon,pieceStandIcon;
        boolean isThisPlayerWon = false;


        private final ObjectAnimator rotateAnimator;
        private long deadline;
        private Runnable frame;

        Piece(String color,ConstraintLayout piece,ImageView readyToPick,ImageView pieceIcon,ImageView pieceStandIcon,int startPosition,float defX,float defY,boolean isBotPiece)
        {
            this.colour = color;
            this.piece = piece;
            this.readyToPick = readyToPick;
            this.pieceIcon = pieceIcon;
            this.pieceStandIcon = pieceStandIcon;
            this.startPosition = startPosition;
            this.defX = defX;
            this.defY = defY;
            this.isBotPiece = isBotPiece;
            this.piece.setTranslationX(defX);
            this.piece.setTranslationY(defY);
            this.readyToPick.setVisibility(View.INVISIBLE);
            this.piece.setVisibility(View.VISIBLE);
            this.endPosition = startPosition!=0?startPosition-2:50;
            if (!isBotPiece) {
                this.piece.setOnClickListener(view -> play());
            }
            if(!normalPiece) {
                pieceIcon.setImageDrawable(getStylishIconDrawableByColor(this.colour));
                pieceStandIcon.setVisibility(GONE);
                ConstraintLayout.LayoutParams params = (ConstraintLayout.LayoutParams) readyToPick.getLayoutParams();
                params.topMargin = 0;
                params.topToBottom = ConstraintLayout.LayoutParams.UNSET;
                params.topToTop = pieceIcon.getId();
                params.bottomToBottom = pieceIcon.getId();
                readyToPick.setLayoutParams(params);
            }
            // Inactive badges can draw over a playable pin without intercepting a tap.
            piece.setClickable(false);
            piece.setClipChildren(false);
            pieceStandIcon.setImageDrawable(new BoardEffects.Foot(color));
            readyToPick.setImageDrawable(new SelectionRing());
            rotateAnimator = ObjectAnimator.ofFloat(readyToPick,"rotation",360,0);
            rotateAnimator.setDuration(motion.ringMillis());
            rotateAnimator.setRepeatCount(ObjectAnimator.INFINITE);
            rotateAnimator.setRepeatMode(ObjectAnimator.RESTART);
            rotateAnimator.setInterpolator(new LinearInterpolator());
        }

        void play() {
            if (!isClickable || !currentPlayerColor.equals(colour)
                    || currentPlayerDice < 1 || gameOver) {
                return;
            }
            cancelFrame();
            piece.animate().cancel();
            deadline = SystemClock.uptimeMillis();
            int roll = currentPlayerDice;
            currentPlayerDice = -1;
            // Clearing the rings repacks the stack. Preserve the exact tapped pose for frame one.
            TokenPose tapped = new TokenPose(piece.getTranslationX(), piece.getTranslationY(), piece.getScaleX());
            for (Piece candidate : getPiecesByColor(colour)) {
                candidate.inactiveState();
            }
            applyPose(tapped);
            if (isAlive) {
                diceValue = roll;
                move(roll);
            } else {
                makeAlive();
            }
        }

        void putOnBoard() {
            isAlive = true;
            currBlock = startPosition;
            updateElevation();
        }

        void applyPose(TokenPose pose) {
            piece.setTranslationX(pose.x);
            piece.setTranslationY(pose.y);
            piece.setScaleX(pose.scale);
            piece.setScaleY(pose.scale);
        }

        void cancelFrame() {
            if (frame != null) {
                piece.removeCallbacks(frame);
                frame = null;
            }
        }

        // Use one clock for movement and turn resolution, including fast-forward on pause.
        void travel(TokenPose end, int duration, boolean jump, Runnable landed) {
            cancelFrame();
            piece.animate().cancel();
            TokenPose start = new TokenPose(piece.getTranslationX(), piece.getTranslationY(), piece.getScaleX());
            long began = deadline;
            deadline += duration;
            if (!settlingTurn && animationsEnabled()) {
                piece.setElevation(120);
                frame = new Runnable() {
                    @Override public void run() {
                        float t = (SystemClock.uptimeMillis() - began) / (float) duration;
                        applyPose(start.toward(end, t, blockSize, jump));
                        if (t < 1) piece.postOnAnimation(this);
                    }
                };
                frame.run();
            }
            scheduleTurn(() -> {
                cancelFrame();
                applyPose(end);
                updateElevation();
                landed.run();
            }, Math.max(0, deadline - SystemClock.uptimeMillis()));
        }

        void makeAlive() {
            putOnBoard();
            travel(landingPose(this), motion.yardMillis(), false, () -> {
                regroup(currBlock);
                isDiceMovableExtraChance = true;
                if (isBotPiece) {
                    scheduleBot();
                } else {
                    hintArrow.setVisibility(View.VISIBLE);
                }
            });
        }

        void returnToYard(Runnable landed) {
            int distance = (currBlock - startPosition + 52) % 52;
            isAlive = false;
            isClickable = false;
            isReadyToEnterWinnerZone = false;
            currBlock = -1;
            currWinnerBlock = 0;
            numberOfSteps = 0;
            playCue(R.raw.death);
            cancelFrame();
            piece.animate().cancel();
            TokenPose yard = new TokenPose(defX, defY, pinScale);
            int duration = motion.captureMillis(distance);
            int track = motion.reverseTrackMillis(distance);
            long began = SystemClock.uptimeMillis();
            if (settlingTurn || !animationsEnabled()) {
                applyPose(yard);
            } else {
                piece.setElevation(110);
                frame = new Runnable() {
                    @Override public void run() {
                        long elapsed = SystemClock.uptimeMillis() - began;
                        if (elapsed >= duration) return;
                        if (elapsed < track) {
                            // Use constant speed through corners instead of stopping at every cell.
                            float left = distance * (1f - elapsed / (float) track);
                            int index = (int) left;
                            TokenPose a = squarePose((startPosition + index) % 52);
                            TokenPose b = squarePose((startPosition + index + 1) % 52);
                            applyPose(a.linear(b, left - index));
                        } else {
                            float t = (elapsed - track) / (float) (duration - track);
                            applyPose(squarePose(startPosition).toward(yard, t, blockSize, false));
                        }
                        piece.postOnAnimation(this);
                    }
                };
                frame.run();
            }
            // The same completion settles the victim and releases the dice, even on pause.
            scheduleTurn(() -> {
                cancelFrame();
                applyPose(yard);
                piece.setElevation(0);
                landed.run();
            }, Math.max(0, began + duration - SystemClock.uptimeMillis()));
        }

        void updateElevation() {
            piece.setElevation(currBlock < 0 ? 0 : 1 + ROWS[currBlock]);
        }

        void activeState()
        {
            isClickable = true;
            piece.setClickable(!isBotPiece);
            if (isAlive) {
                checkAdjustments(currBlock);
            } else {
                piece.setElevation(100);
                readyToPick.setVisibility(View.VISIBLE);
            }
            rotateAnimator.setDuration(motion.ringMillis());
            if (animationsEnabled()) rotateAnimator.start();
        }

        void inactiveState()
        {
            isClickable = false;
            piece.setClickable(false);
            if (!isAlive) piece.setElevation(0);
            rotateAnimator.cancel();
            readyToPick.setVisibility(View.INVISIBLE);
            if (currBlock >= 0) checkAdjustments(currBlock);
        }

        void move(int n) {
            isClickable = false;
            playCue(R.raw.step);
            int previous = currBlock;
            if (isReadyToEnterWinnerZone) {
                currBlock = winnerBlocks[currWinnerBlock++];
            } else {
                currBlock = (currBlock + 1) % 52;
            }
            regroup(previous);

            if(currBlock==endPosition) { winnerBlocks = getWinnerBlocks(endPosition); isReadyToEnterWinnerZone = true; }

            TokenPose end = n == 1 ? landingPose(this) : squarePose(currBlock);
            travel(end, motion.stepMillis(), !motion.slide, () -> {
                if (!settlingTurn && animationsEnabled()) showStep(n, colour, x[currBlock], y[currBlock]);
                if (n > 1) {
                    numberOfSteps++;
                    move(n - 1);
                } else {
                    isThisPlayerWon = false;
                    updateElevation();

                    numberOfSteps++;

                    Piece victim = null;

                    if (MatchRules.isSafeSquare(currBlock)) {
                        playCue(R.raw.safe);
                    } else if (currWinnerBlock > 0) {
                        if (currWinnerBlock > 5) {
                            hasCompletedItsPurpose = true;
                            playCue(R.raw.panta);
                            celebrateHome(currBlock);
                            int finishedPieces = 0;
                            for (Piece candidate : getPiecesByColor(colour)) {
                                if (candidate.hasCompletedItsPurpose) {
                                    finishedPieces++;
                                }
                            }
                            if (finishedPieces >= (gametype == 3 ? 1 : 4)) {
                                isThisPlayerWon = true;
                                finishPlayer(this);
                                return;
                            }
                        }
                    } else {
                        victim = captureTarget(this, currBlock);
                    }

                    if (victim != null) victim.returnToYard(this::extraRoll);
                    regroup(currBlock);
                    if (victim != null) return;
                    if (diceValue == 6 || currWinnerBlock > 5) {
                        extraRoll();
                    } else {
                        switchPlayers();
                    }
                }
            });
        }



        private void extraRoll() {
            isDiceMovableExtraChance = true;
            if (isBotPiece) scheduleBot();
            else hintArrow.setVisibility(View.VISIBLE);
        }

        public boolean check(int diceValue) {
            boolean canMove = !hasCompletedItsPurpose && !isThisPlayerWon
                    && MatchRules.canMove(isAlive, numberOfSteps, diceValue);
            if (canMove) {
                activeState();
            } else {
                inactiveState();
            }
            return canMove;
        }
    }

    private void celebrateHome(int square) {
        if (!foreground || settlingTurn || !animationsEnabled()) return;
        if (burst != null) burst.stop();
        burst = new BoardEffects.Burst(boardFrame, x[square] + blockSize / 2,
                ludoBoard.getTop() + y[square] + blockSize / 2);
        burst.start();
    }

    private void finishPlayer(Piece piece) {
        Player winner = currentPlayer;
        winnerColors.add(winner.color);
        int index = players.indexOf(winner);
        players.remove(index);
        if (gametype == 2) {
            hidePlayerPieces(winner.color);
            hideThisPlayerDiceBg(winner.index + 1);
            if (winnerColors.contains(MatchRules.teammate(winner.color)) || players.size() == 1) {
                showTeamResults(winner.color);
                return;
            }
        } else {
            setCurrentPlayerAsWinnerAtCurrentPosition(winner.index, winner.color, winner.name);
            if (players.size() == 1) {
                Player loser = players.get(0);
                if (gametype == 4) {
                    recordComputerResult(loser.isBot);
                }
                showLastPlace(loser);
                if (gametype != 3) checkPantaAdjustments(winner.color, piece.currBlock);
                redHomeBlink.clearAnimation();
                redHomeBlink.setVisibility(GONE);
                // Leave the ranking and chime on the board before the results take over.
                gameOver = true;
                scheduleTurn(this::showGameOverScreen, 1750);
                return;
            }
        }
        menuremoveplayersbtn.setVisibility(GONE);
        currentPlayerIndex = index % players.size();
        switchPlayers();
        if (gametype != 3 && gametype != 2) {
            checkPantaAdjustments(winner.color, piece.currBlock);
        }
    }

    private void showTeamResults(String winner) {
        if (winner.equals("red") || winner.equals("yellow")) {
            setRedYellowTeamAsWinners();
        } else {
            setBlueGreenTeamAsWinners();
        }
        showGameOverScreen();
    }

    private void recordComputerResult(boolean won) {
        if (won) {
            botwins++;
        } else {
            botloses++;
        }
        sharedPreferences.edit().putInt("botwins", botwins).putInt("botloses", botloses).apply();
        ((TextView) findViewById(R.id.userwins)).setText(String.valueOf(botwins));
        ((TextView) findViewById(R.id.userloses)).setText(String.valueOf(botloses));
    }

    private void showLastPlace(Player loser) {

        Drawable icon = getPieceDrawableByColor(loser.color);
        if (nop == 2) {
            wlistcrown2.setVisibility(View.INVISIBLE);
            wlistname2.setText(loser.name);
            wlistpiece2.setImageDrawable(icon);
        } else if (nop == 3) {
            wlistcrown3.setVisibility(View.INVISIBLE);
            wlistname3.setText(loser.name);
            wlistpiece3.setImageDrawable(icon);
            winnerlistp4layout.setVisibility(GONE);
        } else {
            wlistcrown4.setVisibility(View.INVISIBLE);
            wlistname4.setText(loser.name);
            wlistpiece4.setImageDrawable(icon);
        }
    }

    private void setBlueGreenTeamAsWinners() {
        ((ImageView)findViewById(R.id.imageView132)).setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.team1header,null));

        ((ImageView)findViewById(R.id.imageView137)).setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.team2header,null));

        ((ImageView)findViewById(R.id.imageView133)).setImageDrawable(getPieceDrawableByColor("blue"));
        ((ImageView)findViewById(R.id.imageView135)).setImageDrawable(getPieceDrawableByColor("green"));
        ((ImageView)findViewById(R.id.imageView138)).setImageDrawable(getPieceDrawableByColor("red"));
        ((ImageView)findViewById(R.id.imageView140)).setImageDrawable(getPieceDrawableByColor("yellow"));

        ((TextView)findViewById(R.id.team1name1)).setText(player3name);
        ((TextView)findViewById(R.id.team1name2)).setText(player2name);
        ((TextView)findViewById(R.id.team2name1)).setText(player1name);
        ((TextView)findViewById(R.id.team2name2)).setText(player4name);
    }

    private void setRedYellowTeamAsWinners() {

        ((ImageView)findViewById(R.id.imageView132)).setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.team2header,null));

        ((ImageView)findViewById(R.id.imageView137)).setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.team1header,null));

        ((ImageView)findViewById(R.id.imageView133)).setImageDrawable(getPieceDrawableByColor("red"));
        ((ImageView)findViewById(R.id.imageView135)).setImageDrawable(getPieceDrawableByColor("yellow"));
        ((ImageView)findViewById(R.id.imageView138)).setImageDrawable(getPieceDrawableByColor("blue"));
        ((ImageView)findViewById(R.id.imageView140)).setImageDrawable(getPieceDrawableByColor("green"));

        ((TextView)findViewById(R.id.team1name1)).setText(player1name);
        ((TextView)findViewById(R.id.team1name2)).setText(player4name);
        ((TextView)findViewById(R.id.team2name1)).setText(player3name);
        ((TextView)findViewById(R.id.team2name2)).setText(player2name);
    }

    private void revealResults() {
        View banner = findViewById(R.id.imageView118);
        banner.setScaleX(0.88f);
        banner.setScaleY(0.88f);
        banner.setTranslationY(-dp(18));
        banner.setAlpha(0);
        banner.animate().scaleX(1).scaleY(1).translationY(0).alpha(1)
                .setInterpolator(new OvershootInterpolator(1.35f)).setDuration(420).start();

        View[] glints = {findViewById(R.id.imageView119), findViewById(R.id.imageView129),
                findViewById(R.id.imageView130), findViewById(R.id.imageView131)};
        for (int i = 0; i < glints.length; i++) {
            View glint = glints[i];
            glint.setScaleX(0);
            glint.setScaleY(0);
            glint.animate().scaleX(1).scaleY(1).rotationBy(90).setStartDelay(210 + i * 70L)
                    .setDuration(360).setInterpolator(new OvershootInterpolator(2)).start();
        }

        View[] rows = gametype == 2 ? new View[]{findViewById(R.id.teamslayout)}
                : new View[]{winnerlistp1layout, winnerlistp2layout, winnerlistp3layout, winnerlistp4layout};
        for (int i = 0; i < rows.length; i++) {
            View row = rows[i];
            if (row.getVisibility() != View.VISIBLE) continue;
            row.setTranslationY(dp(14));
            row.setAlpha(0);
            row.animate().translationY(0).alpha(1).setStartDelay(160 + i * 85L)
                    .setDuration(260).setInterpolator(new android.view.animation.DecelerateInterpolator()).start();
        }
    }

    private void showGameOverScreen() {
        new SavedMatch(this).clearIfCurrent(getIntent());
        gameOver = true;
        stopEverything();
        congratulationslayout.setVisibility(View.VISIBLE);
        if (foreground && !settlingTurn && animationsEnabled()) revealResults();
        redHomeBlink.clearAnimation();
        redHomeBlink.setVisibility(GONE);
        mainDiceImageView.setVisibility(GONE);
        hintArrow.setVisibility(GONE);

        congratulationSound = MediaPlayer.create(this, R.raw.congratulations);
        if (congratulationSound != null) {
            congratulationSound.setLooping(true);
            if (isSoundOn && foreground && !settlingTurn) congratulationSound.start();
        }

        ImageView imageView = findViewById(R.id.fireworksview);
        if (animationsEnabled()) {
            Glide.with(this).asGif().load(R.drawable.fireworksimg).into(imageView);
        } else {
            imageView.setVisibility(GONE);
        }
    }

    private static boolean animationsEnabled() {
        return android.os.Build.VERSION.SDK_INT < 26 || ValueAnimator.areAnimatorsEnabled();
    }

    private void setCurrentPlayerAsWinnerAtCurrentPosition(int currentPlayerSelectedIndex,String colour,String playername) {
        switch ((currentPlayerSelectedIndex+1)) {
            case 1:
                crownIndex1.setVisibility(View.VISIBLE);
                findViewById(R.id.winnerindexnumber1).setVisibility(View.VISIBLE);
                ((ImageView)findViewById(R.id.winnerindexnumber1)).setImageDrawable(getWinnerNumberDrawableByNumber(currentWinnerPosition));
                if(nop!=2) {
                    addCurrentPlayerToCongratsList(colour, player3name, currentWinnerPosition);
                }
                else {
                    addCurrentPlayerToCongratsList(colour, playername, currentWinnerPosition);
                }

                break;
            case 2:
                crownIndex2.setVisibility(View.VISIBLE);
                findViewById(R.id.winnerindexnumber2).setVisibility(View.VISIBLE);
                ((ImageView)findViewById(R.id.winnerindexnumber2)).setImageDrawable(getWinnerNumberDrawableByNumber(currentWinnerPosition));
                if(nop!=2) {
                    addCurrentPlayerToCongratsList(colour, player1name, currentWinnerPosition);
                }
                else {
                    addCurrentPlayerToCongratsList(colour, playername, currentWinnerPosition);
                }

                break;
            case 3:
                crownIndex3.setVisibility(View.VISIBLE);
                findViewById(R.id.winnerindexnumber3).setVisibility(View.VISIBLE);
                ((ImageView)findViewById(R.id.winnerindexnumber3)).setImageDrawable(getWinnerNumberDrawableByNumber(currentWinnerPosition));
                if(nop!=2) {
                    addCurrentPlayerToCongratsList(colour, player2name, currentWinnerPosition);
                }
                else {
                    addCurrentPlayerToCongratsList(colour, playername, currentWinnerPosition);
                }

                break;
            case 4:
                crownIndex4.setVisibility(View.VISIBLE);
                findViewById(R.id.winnerindexnumber4).setVisibility(View.VISIBLE);
                ((ImageView)findViewById(R.id.winnerindexnumber4)).setImageDrawable(getWinnerNumberDrawableByNumber(currentWinnerPosition));
                addCurrentPlayerToCongratsList(colour,playername,currentWinnerPosition);

                break;
        }
        currentWinnerPosition++;
    }

    private void addCurrentPlayerToCongratsList(String color,String name,int currentWinnerPosition) {
        switch (currentWinnerPosition) {
            case 1:
                wlistcrown1.setVisibility(View.VISIBLE);
                wlistcrown2.setVisibility(View.INVISIBLE);
                wlistpiece1.setImageDrawable(getPieceDrawableByColor(color));
                wlistname1.setText(name);
                wlistwinorlose1.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.winner1,null));
                break;
            case 2:
                wlistcrown2.setVisibility(View.VISIBLE);
                wlistcrown3.setVisibility(View.INVISIBLE);
                wlistpiece2.setImageDrawable(getPieceDrawableByColor(color));
                wlistname2.setText(name);
                wlistwinorlose2.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.winner1,null));
                break;
            case 3:
                wlistcrown3.setVisibility(View.VISIBLE);
                wlistcrown4.setVisibility(View.INVISIBLE);
                wlistpiece3.setImageDrawable(getPieceDrawableByColor(color));
                wlistname3.setText(name);
                wlistwinorlose3.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.winner1,null));
                break;
            case 4:
                wlistcrown4.setVisibility(View.VISIBLE);
                wlistcrown4.setVisibility(View.INVISIBLE);
                wlistpiece1.setImageDrawable(getPieceDrawableByColor(color));
                wlistname1.setText(name);
                wlistwinorlose4.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.loser1,null));
                break;
        }
    }

    Drawable getWinnerNumberDrawableByNumber(int x) {
        switch (x) {
            case 1:
                return ResourcesCompat.getDrawable(getResources(),R.drawable.winner1number,null);
            case 2:
                return ResourcesCompat.getDrawable(getResources(),R.drawable.winner2number,null);
            case 3:
                return ResourcesCompat.getDrawable(getResources(),R.drawable.winner3number,null);
            case 4:
                return ResourcesCompat.getDrawable(getResources(),R.drawable.winner4number,null);
        }
        return null;
    }

    Drawable getWinnerCrownDrawableByNumber(int x) {
        switch (x) {
            case 1:
                return ResourcesCompat.getDrawable(getResources(),R.drawable.listwinner1crown,null);
            case 2:
                return ResourcesCompat.getDrawable(getResources(),R.drawable.listwinner2crown,null);
            case 3:
                return ResourcesCompat.getDrawable(getResources(),R.drawable.listwinner3crown,null);
            case 4:
                return null;
        }
        return null;
    }

    private Drawable getStylishIconDrawableByColor(String colour) {
        switch(colour){
            case "red":
                return ResourcesCompat.getDrawable(getResources(),R.drawable.redpiecestylish,null);
            case "blue":
                return ResourcesCompat.getDrawable(getResources(),R.drawable.bluepiecestylish,null);
            case "green":
                return ResourcesCompat.getDrawable(getResources(),R.drawable.greenpiecestylish,null);
            case "yellow":
                return ResourcesCompat.getDrawable(getResources(),R.drawable.yellowpiecestylish,null);
        }
        return null;
    }

    private TokenPose squarePose(int square) {
        return new TokenPose(x[square] + blockSize / 2 - pivotX, y[square] + blockSize / 2 - pivotY, pinScale);
    }

    private List<Piece> occupants(int square) {
        List<Piece> group = new ArrayList<>();
        for (Player player : players) {
            for (Piece candidate : getPiecesByColor(player.color)) {
                if (candidate.isAlive && candidate.currBlock == square) group.add(candidate);
            }
        }
        return group;
    }

    // Predict the slot after a capture without changing the match before contact.
    private TokenPose landingPose(Piece mover) {
        int square = mover.currBlock;
        List<Piece> group = occupants(square);
        for (int i = 0; i < group.size(); i++) {
            if (MatchRules.canCapture(square, mover.colour, group.get(i).colour, gametype == 2)) {
                group.remove(i);
                break;
            }
        }
        return squarePose(square).place(square, group.indexOf(mover), group.size(), blockSize);
    }

    private void arrange(int square, List<Piece> group, boolean animate) {
        int active = 0, rank = 0;
        for (Piece token : group) if (token.isClickable) active++;
        TokenPose center = squarePose(square);
        for (int i = 0; i < group.size(); i++) {
            Piece token = group.get(i);
            TokenPose slot = center.place(square, i, group.size(), blockSize);
            TokenPose target = token.isClickable
                    ? center.selected(slot, group.size(), active, rank++, blockSize) : slot;
            token.readyToPick.setVisibility(token.isClickable ? View.VISIBLE : View.INVISIBLE);
            View view = token.piece;
            view.animate().cancel();
            if (animate && !settlingTurn && animationsEnabled()) {
                view.animate().translationX(target.x).translationY(target.y)
                        .scaleX(target.scale).scaleY(target.scale)
                        .setDuration(motion.tokenMillis(120)).start();
            } else {
                token.applyPose(target);
            }
            view.setElevation(TokenPose.depth(ROWS[square], token.isClickable, active > 0, i));
        }
    }

    private void regroup(int square) {
        if (square >= 0) arrange(square, occupants(square), true);
    }

    void checkPantaAdjustments(String color, int square) {
        arrange(square, getPiecesByColor(color), false);
    }

    private void checkAdjustments(int square) {
        if (square >= 0) arrange(square, occupants(square), false);
    }

    private Piece captureTarget(Piece killer, int square) {
        for (Player opponent : players) {
            if (!MatchRules.canCapture(square, killer.colour, opponent.color, gametype == 2)) {
                continue;
            }
            for (Piece piece : getPiecesByColor(opponent.color)) {
                if (piece.isAlive && piece.currBlock == square) {
                    return piece;
                }
            }
        }
        return null;
    }

    class Dice
    {
        ImageView diceImgView,tLeftImgColor,tRightImgColor,bLeftImgColor,bRightImgColor;
        AnimationDrawable diceAnimationDrawable;

        boolean isRolling, isDiceClickable;

        ConstraintLayout tLeftLayout,tRightLayout,bLeftLayout,bRightLayout;

        String mainColor;

        int player = 0,numberOfPlayers;
        Dice(ImageView diceImgView,int nop,String color)
        {
            this.diceImgView = diceImgView;
            this.numberOfPlayers = nop;
            diceAnimationDrawable = new AnimationDrawable();
            diceAnimationDrawable.addFrame(ResourcesCompat.getDrawable(getResources(),R.drawable.dice0001,null),48);
            diceAnimationDrawable.addFrame(ResourcesCompat.getDrawable(getResources(),R.drawable.dice0002,null),48);
            diceAnimationDrawable.addFrame(ResourcesCompat.getDrawable(getResources(),R.drawable.dice0003,null),48);
            diceAnimationDrawable.addFrame(ResourcesCompat.getDrawable(getResources(),R.drawable.dice0004,null),48);
            diceAnimationDrawable.addFrame(ResourcesCompat.getDrawable(getResources(),R.drawable.dice0005,null),48);
            diceAnimationDrawable.addFrame(ResourcesCompat.getDrawable(getResources(),R.drawable.dice0006,null),48);
            diceAnimationDrawable.addFrame(ResourcesCompat.getDrawable(getResources(),R.drawable.dice0007,null),48);
            diceAnimationDrawable.addFrame(ResourcesCompat.getDrawable(getResources(),R.drawable.dice0008,null),48);

            tLeftLayout = findViewById(R.id.tleftdicebg);
            tRightLayout = findViewById(R.id.trightdicebg);
            bLeftLayout = findViewById(R.id.bleftdicebg);
            bRightLayout = findViewById(R.id.brightdicebg);

            tLeftImgColor = findViewById(R.id.tleftpieceimage);
            tRightImgColor = findViewById(R.id.trightpieceimage);
            bLeftImgColor = findViewById(R.id.bleftpieceimage);
            bRightImgColor = findViewById(R.id.brightpieceimage);

            mainColor = color;

            isRolling = false;
            isDiceClickable = true;

            // Share the roll guard with the face, including during extra turns.
            diceImgView.setOnClickListener(view -> rollForHuman());
            View[] trays = {tLeftLayout, tRightLayout, bLeftLayout, bRightLayout};
            for (int i = 0; i < trays.length; i++) {
                final int position = i + 1;
                trays[i].setOnClickListener(view -> {
                    if (currentPlayerPosition == position) {
                        rollForHuman();
                    }
                });
                // The die itself remains the single accessibility action for rolling.
                trays[i].setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO);
            }

            if(nop==2) {
                menuremoveplayersbtn.setVisibility(GONE);
                tRightLayout.setVisibility(View.VISIBLE);
                bLeftLayout.setVisibility(View.VISIBLE);
                tLeftLayout.setVisibility(GONE);
                bRightLayout.setVisibility(GONE);

                switch (mainColor) {
                    case "red":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("red"));
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("yellow"));
                        break;
                    case "green":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("green"));
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("blue"));
                        break;
                    case "blue":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("blue"));
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("green"));
                        break;
                    case "yellow":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("yellow"));
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("red"));
                        break;
                }
            }
            else if(nop == 3) {
                rmp4bg.setAlpha(0.5f);
                rmpp4removeicon.setOnClickListener(null);
                tRightLayout.setVisibility(View.VISIBLE);
                bLeftLayout.setVisibility(View.VISIBLE);
                tLeftLayout.setVisibility(View.VISIBLE);
                bRightLayout.setVisibility(GONE);
                switch (mainColor) {
                    case "red":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("green")); //3
                        tLeftImgColor.setImageDrawable(getPieceDrawableByColor("yellow")); //1
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("blue")); //2
                        break;
                    case "green":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("yellow")); //2
                        tLeftImgColor.setImageDrawable(getPieceDrawableByColor("blue")); //3
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("red")); //1

                        break;
                    case "blue":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("red")); //3
                        tLeftImgColor.setImageDrawable(getPieceDrawableByColor("green")); //2
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("yellow")); //1
                        break;
                    case "yellow":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("blue")); //2
                        tLeftImgColor.setImageDrawable(getPieceDrawableByColor("red")); //1
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("green")); //3
                        break;
                }
            }
            else {
                tRightLayout.setVisibility(View.VISIBLE);
                bLeftLayout.setVisibility(View.VISIBLE);
                tLeftLayout.setVisibility(View.VISIBLE);
                bRightLayout.setVisibility(View.VISIBLE);
                switch (mainColor) {
                    case "red":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("red")); //3
                        tLeftImgColor.setImageDrawable(getPieceDrawableByColor("green")); //2
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("yellow")); //1
                        bRightImgColor.setImageDrawable(getPieceDrawableByColor("blue")); //4
                        break;
                    case "green":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("green")); //3
                        tLeftImgColor.setImageDrawable(getPieceDrawableByColor("yellow")); //1
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("blue")); //2
                        bRightImgColor.setImageDrawable(getPieceDrawableByColor("red")); //4
                        break;
                    case "blue":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("blue")); //3
                        tLeftImgColor.setImageDrawable(getPieceDrawableByColor("red")); //2
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("green")); //1
                        bRightImgColor.setImageDrawable(getPieceDrawableByColor("yellow")); //4
                        break;
                    case "yellow":
                        bLeftImgColor.setImageDrawable(getPieceDrawableByColor("yellow")); //2
                        tLeftImgColor.setImageDrawable(getPieceDrawableByColor("blue")); //1
                        tRightImgColor.setImageDrawable(getPieceDrawableByColor("red")); //3
                        bRightImgColor.setImageDrawable(getPieceDrawableByColor("green")); //4
                        break;
                }
            }
        }

        private void rollForHuman() {
            if (currentPlayer != null && !currentPlayer.isBot) {
                roll();
            }
        }

        boolean canRoll() {
            return foreground && matchStarted && !gameOver && boardLayoutDialog == null && pendingTurn == null
                    && !isRolling && (isDiceClickable || isDiceMovableExtraChance);
        }

        void roll() {
            if (!canRoll()) {
                return;
            }
            isRolling = true;
            isDiceClickable = false;
            isDiceMovableExtraChance = false;
            hintArrow.setVisibility(GONE);
            playCue(R.raw.diceroll);
            mainDiceImageView.setImageDrawable(diceAnimationDrawable);
            diceAnimationDrawable.setOneShot(true);
            diceAnimationDrawable.start();
            int roll = diceRandom.nextInt(6) + 1;
            scheduleTurn(() -> finishRoll(roll), 384);
        }

        void displayFace(int face) {
            int[] faces = {R.drawable.dice1, R.drawable.dice2, R.drawable.dice3,
                    R.drawable.dice4, R.drawable.dice5, R.drawable.dice6};
            mainDiceImageView.setImageDrawable(AppCompatResources.getDrawable(MainActivity.this,
                    faces[face - 1]));
        }

        private void finishRoll(int roll) {
            displayFace(roll);
            lastDiceFace = roll;
            isRolling = false;
            currentPlayerDice = roll;

            List<Piece> movable = new ArrayList<>();
            for (Piece piece : getPiecesByColor(currentPlayerColor)) {
                if (piece.check(roll)) {
                    movable.add(piece);
                }
            }
            if (movable.isEmpty()) {
                currentPlayerDice = -1;
                scheduleTurn(MainActivity.this::switchPlayers, 500);
                return;
            }

            Piece first = movable.get(0);
            boolean hasChoice = false;
            for (int i = 1; i < movable.size(); i++) {
                if (first.currBlock < 0 || first.currBlock != movable.get(i).currBlock) {
                    hasChoice = true;
                    break;
                }
            }
            if (!hasChoice) {
                first.play();
            } else if (currentPlayer.isBot) {
                chooseBotPiece(movable, roll).play();
            }
        }
    }

    private Piece chooseBotPiece(List<Piece> movable, int roll) {
        Piece best = movable.get(0);
        int bestPriority = -1;
        int bestProgress = -1;
        for (Piece piece : movable) {
            int priority = 0;
            int progress = piece.numberOfSteps;
            if (!piece.isAlive) {
                priority = 1;
            } else if (piece.numberOfSteps + roll > 50 || piece.isReadyToEnterWinnerZone) {
                priority = 2;
            } else {
                int square = (piece.currBlock + roll) % 52;
                if (MatchRules.isSafeSquare(square)) {
                    priority = 3;
                } else {
                    for (Player opponent : players) {
                        if (!MatchRules.canCapture(square, piece.colour, opponent.color, gametype == 2)) {
                            continue;
                        }
                        for (Piece target : getPiecesByColor(opponent.color)) {
                            if (target.isAlive && target.currBlock == square) {
                                progress = priority == 4 ? Math.max(progress, target.numberOfSteps)
                                        : target.numberOfSteps;
                                priority = 4;
                            }
                        }
                    }
                }
            }
            if (priority > bestPriority || (priority == bestPriority && progress > bestProgress)) {
                best = piece;
                bestPriority = priority;
                bestProgress = progress;
            }
        }
        return best;
    }

    private Drawable getPieceDrawableByColor(String color) {
        switch (color) {
            case "red":
                if (normalPiece) {
                    return ResourcesCompat.getDrawable(getResources(), R.drawable.redpiece, null);
                } else {
                    return getStylishIconDrawableByColor(color);
                }
            case "green":
                if (normalPiece) {
                    return ResourcesCompat.getDrawable(getResources(), R.drawable.greenpiece, null);
                } else {
                    return getStylishIconDrawableByColor(color);
                }
            case "blue":
                if (normalPiece) {
                    return ResourcesCompat.getDrawable(getResources(), R.drawable.bluepiece, null);
                } else {
                    return getStylishIconDrawableByColor(color);
                }
            case "yellow":
                if (normalPiece) {
                    return ResourcesCompat.getDrawable(getResources(), R.drawable.yellowpiece, null);
                } else {
                    return getStylishIconDrawableByColor(color);
                }
        } return null;
    }

    private List<Piece> getPiecesByColor(String currentPlayerColor) {
        switch(currentPlayerColor)
        {
            case "red":
                return rp;
            case "green":
                return gp;
            case "blue":
                return bp;
            case "yellow":
                return yp;
        }
        return rp;
    }

    class Player {
        int position;
        String color;
        int index;
        String name;
        boolean isBot;
        TextView playerNameTextView;


        public int getPosition() {
            return position;
        }

        public String getColor() {
            return color;
        }

        public int getDiceValue() {
            return diceValue;
        }

        int diceValue;

        public Player(int position, String color,String playerName,boolean isBot,int index) {
            this.position = position;
            this.color = color;
            this.name = playerName;
            this.index = index;
            this.isBot = isBot;
            playerNameTextView = getPlayerNameByPosition(this.position);
            if(this.isBot) {
                //name = "Bot";
                //playerNameTextView.setText(name);
            }
        }
        public int getIndex() {
            return index;
        }

        void setActive() {
            RelativeLayout.LayoutParams lp = new RelativeLayout.LayoutParams(Math.round(boardSize * 0.4f), Math.round(boardSize * 0.4f));
            redHomeBlink.setLayoutParams(lp);

            //lp.addRule(RelativeLayout.ALIGN_PARENT_RIGHT);
            if(position == 1)
            {    lp.addRule(RelativeLayout.ALIGN_TOP,R.id.imageView); lp.addRule(RelativeLayout.ALIGN_LEFT,R.id.imageView); }
            else if(position == 2)
            {    lp.addRule(RelativeLayout.ALIGN_TOP,R.id.imageView); lp.addRule(RelativeLayout.ALIGN_RIGHT,R.id.imageView); }
            else if(position == 3)
            {    lp.addRule(RelativeLayout.ALIGN_BOTTOM,R.id.imageView); lp.addRule(RelativeLayout.ALIGN_LEFT,R.id.imageView);}
            else if(position == 4)
            {    lp.addRule(RelativeLayout.ALIGN_BOTTOM,R.id.imageView); lp.addRule(RelativeLayout.ALIGN_RIGHT,R.id.imageView);}

            redHomeBlink.setLayoutParams(lp);

            GradientDrawable shade = new GradientDrawable();
            shade.setSize(lp.width, lp.height);
            shade.setStroke(Math.round(blockSize), 0x70000000);
            redHomeBlink.setImageDrawable(shade);
            if (animationsEnabled()) {
                Animation blink = AnimationUtils.loadAnimation(MainActivity.this, R.anim.blinkanimation);
                redHomeBlink.startAnimation(blink);
            } else redHomeBlink.setAlpha(.55f);
        }


    }

    private TextView getPlayerNameByPosition(int position) {
        switch (position)
        {
            case 1:
                return playername1;
            case 2:
                return playername2;
            case 3:
                return playername3;
            case 4:
                return playername4;
            default:
                return playername1;
        }
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Bundle extras = getIntent().getExtras();
        if (extras == null) {
            finish();
            return;
        }
        nop = extras.getInt("nop");
        String color = extras.getString("color");
        if (nop < 2 || nop > 4 || !Arrays.asList("blue", "red", "green", "yellow").contains(color)) {
            finish();
            return;
        }
        // Continue the same artwork behind transient system bars and the display cutout.
        getWindow().setBackgroundDrawableResource(R.drawable.backgroundmaze);
        setContentView(R.layout.activity_main);
        initViews();

        hintAnimation = ObjectAnimator.ofFloat(hintArrow, "translationX", -20, 20);
        hintAnimation.setRepeatCount(ValueAnimator.INFINITE);
        hintAnimation.setRepeatMode(ValueAnimator.REVERSE);
        hintAnimation.setDuration(250);

        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                if (quitgamelayout.getVisibility() == View.VISIBLE) {
                    ingamenobtn.callOnClick();
                } else {
                    menuexitbtn.callOnClick();
                }
            }
        });

        boolean isPLayer1Bot, isPLayer2Bot, isPLayer3Bot, isPLayer4Bot;
        player1name = extras.getString("player1name");
        player2name = extras.getString("player2name");
        player3name = extras.getString("player3name");
        player4name = extras.getString("player4name");

        player1color = extras.getString("player1color");
        player2color = extras.getString("player2color");
        player3color = extras.getString("player3color");
        player4color = extras.getString("player4color");

        isPLayer1Bot = extras.getBoolean("player1bot");
        isPLayer2Bot = extras.getBoolean("player2bot");
        isPLayer3Bot = extras.getBoolean("player3bot");
        isPLayer4Bot = extras.getBoolean("player4bot");

        normalPiece = extras.getBoolean("normalPiece");
        oneTokenOut = extras.getBoolean("oneTokenOut");

        gametype = extras.getInt("type"); // 1.classic , 2.teamup , 3.quick , 4.computer

        playername1.setText(player1name);
        playername2.setText(player2name);
        playername3.setText(player3name);
        playername4.setText(player4name);

        reddicevalue = greendicevalue = bluedicevalue = yellowdicevalue = 0;

        layoutBoard(displayMetrics.widthPixels, displayMetrics.heightPixels);

        if (nop == 2) {
            winnerlistp3layout.setVisibility(GONE);
            winnerlistp4layout.setVisibility(GONE);
            wlistwinorlose2.setImageDrawable(getResources().getDrawable(R.drawable.loser1));
            player1name = player3name;
            player2name = player2name;
            switch (color) {
                case "red":
                    ludoBoard.setRotation(0);
                    createPieces("red", 3, player1name, false);
                    createPieces("yellow", 2, player2name, isPLayer2Bot);
                    break;
                case "blue":
                    ludoBoard.setRotation(90);
                    createPieces("blue", 3, player1name, false);
                    createPieces("green", 2, player2name, isPLayer2Bot);
                    break;
                case "green":
                    ludoBoard.setRotation(270);
                    createPieces("green", 3, player1name, false);
                    createPieces("blue", 2, player2name, isPLayer2Bot);
                    break;
                case "yellow":
                    ludoBoard.setRotation(180);
                    createPieces("yellow", 3, player1name, false);
                    createPieces("red", 2, player2name, isPLayer2Bot);
                    break;
            }
        } else if (nop == 3) {
            addPiecesToRmpLayout(color, "Player 4", 4);
            player4color = color;
            switch (color) {
                case "red":
                    ludoBoard.setRotation(270);
                    createPieces("green", 3, player1name, isPLayer1Bot);
                    player1color = "green";
                    createPieces("yellow", 1, player2name, isPLayer2Bot);
                    player2color = "yellow";
                    createPieces("blue", 2, player3name, isPLayer3Bot);
                    player3color = "blue";
                    break;
                case "green":
                    ludoBoard.setRotation(180);
                    createPieces("yellow", 3, player1name, isPLayer1Bot);
                    player1color = "yellow";
                    createPieces("blue", 1, player2name, isPLayer2Bot);
                    player2color = "blue";
                    createPieces("red", 2, player3name, isPLayer3Bot);
                    player3color = "red";
                    break;
                case "blue": // 0
                    ludoBoard.setRotation(0);
                    createPieces("red", 3, player1name, isPLayer1Bot);
                    player1color = "red";
                    createPieces("green", 1, player2name, isPLayer2Bot);
                    player2color = "green";
                    createPieces("yellow", 2, player3name, isPLayer3Bot);
                    player3color = "yellow";
                    break;
                case "yellow":// 90
                    ludoBoard.setRotation(90);
                    createPieces("blue", 3, player1name, isPLayer1Bot);
                    player1color = "blue";
                    createPieces("red", 1, player2name, isPLayer2Bot);
                    player2color = "red";
                    createPieces("green", 2, player3name, isPLayer3Bot);
                    player3color = "green";
                    break;
            }
        } else {
            //Toast.makeText(this, "4", Toast.LENGTH_SHORT).show();
            switch (color) {
                case "red":
                    ludoBoard.setRotation(0);
                    createPieces("red", 3, player1name, isPLayer1Bot);
                    player1color = "red";
                    createPieces("green", 1, player2name, isPLayer2Bot);
                    player2color = "green";
                    createPieces("yellow", 2, player3name, isPLayer3Bot);
                    player3color = "yellow";
                    createPieces("blue", 4, player4name, isPLayer4Bot);
                    player4color = "blue";
                    break;
                case "blue":
                    ludoBoard.setRotation(90);
                    createPieces("blue", 3, player1name, isPLayer1Bot);
                    player1color = "blue";
                    createPieces("red", 1, player2name, isPLayer2Bot);
                    player2color = "red";
                    createPieces("green", 2, player3name, isPLayer3Bot);
                    player3color = "green";
                    createPieces("yellow", 4, player4name, isPLayer4Bot);
                    player4color = "yellow";
                    break;
                case "green":
                    ludoBoard.setRotation(270);
                    createPieces("green", 3, player1name, isPLayer1Bot);
                    player1color = "green";
                    createPieces("yellow", 1, player2name, isPLayer2Bot);
                    player2color = "yellow";
                    createPieces("blue", 2, player3name, isPLayer3Bot);
                    player3color = "blue";
                    createPieces("red", 4, player4name, isPLayer4Bot);
                    player4color = "red";
                    break;
                case "yellow":
                    ludoBoard.setRotation(180);
                    createPieces("yellow", 3, player1name, isPLayer1Bot);
                    player1color = "yellow";
                    createPieces("blue", 1, player2name, isPLayer2Bot);
                    player2color = "blue";
                    createPieces("red", 2, player3name, isPLayer3Bot);
                    player3color = "red";
                    createPieces("green", 4, player4name, isPLayer4Bot);
                    player4color = "green";
                    break;
                default:
                    ludoBoard.setRotation(0);
                    createPieces("blue", 3, player4name, isPLayer4Bot);
                    player1color = "blue";
                    createPieces("red", 1, player1name, isPLayer1Bot);
                    player2color = "red";
                    createPieces("green", 2, player2name, isPLayer2Bot);
                    player3color = "green";
                    createPieces("yellow", 4, player3name, isPLayer3Bot);
                    player4color = "yellow";
            }
        }
        View.OnTouchListener clickEffect = new View.OnTouchListener() {
            @SuppressLint("ClickableViewAccessibility")
            @Override
            public boolean onTouch(View v, MotionEvent event) {
                switch (event.getAction()) {
                    case MotionEvent.ACTION_DOWN:
                        ((ImageView) v).setColorFilter(ResourcesCompat.getColor(getResources(), R.color.dim_color, null), PorterDuff.Mode.SRC_ATOP);
                        break;
                    case MotionEvent.ACTION_UP:
                    case MotionEvent.ACTION_CANCEL:
                        ((ImageView) v).clearColorFilter();
                        break;
                }
                return false;
            }
        };

        ingamemenubtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                if (ingamemenuitemslayout.getVisibility() == View.VISIBLE) {
                    ingamemenuitemslayout.setVisibility(GONE);
                } else {
                    ingamemenuitemslayout.setVisibility(View.VISIBLE);
                }
            }
        });
        findViewById(R.id.save_game).setOnClickListener(view -> requestSave());
        findViewById(R.id.board_layout_menu_item).setOnClickListener(view -> showBoardLayout());

        menuremoveplayersbtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                ingamemenuitemslayout.setVisibility(GONE);
                ingamermplayout.setScaleX(0.0f);
                ingamermplayout.setScaleY(0.0f);
                ingamermplayout.setVisibility(View.VISIBLE);
                ingamermplayout.animate().scaleX(1.0f).scaleY(1.0f).setInterpolator(new OvershootInterpolator()).setDuration(200).setListener(new AnimatorListenerAdapter() {
                    @Override
                    public void onAnimationEnd(Animator animation) {
                        super.onAnimationEnd(animation);
                        ingamermplayout.animate().setListener(null);
                    }
                }).start();
            }
        });

        menuexitbtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                ingamemenuitemslayout.setVisibility(GONE);
                quitgamelayout.setScaleX(0.0f);
                quitgamelayout.setScaleY(0.0f);
                quitgamelayout.setVisibility(View.VISIBLE);
                quitgamelayout.animate().scaleX(1.0f).scaleY(1.0f).setInterpolator(new OvershootInterpolator()).setDuration(200).setListener(new AnimatorListenerAdapter() {
                    @Override
                    public void onAnimationEnd(Animator animation) {
                        super.onAnimationEnd(animation);
                        quitgamelayout.animate().setListener(null);
                    }
                }).start();
            }
        });

        // exit layout views
        quitgamelayout.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
            }
        });
        ingameyesbtn.setOnTouchListener(clickEffect);
        ingamenobtn.setOnTouchListener(clickEffect);
        ingamesoundbtn.setOnTouchListener(clickEffect);
        ingamemusicbtn.setOnTouchListener(clickEffect);

        ingameyesbtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                stopEverything();
                Intent i = new Intent(MainActivity.this, HomeActivity.class);
                i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
                startActivity(i);
                overridePendingTransition(0,0);
                finish();
            }
        });

        ingamenobtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                quitgamelayout.animate().scaleX(0.0f).scaleY(0.0f).setInterpolator(new AnticipateInterpolator()).setDuration(200).setListener(new AnimatorListenerAdapter() {
                    @Override
                    public void onAnimationEnd(Animator animation) {
                        super.onAnimationEnd(animation);
                        quitgamelayout.setVisibility(GONE);
                    }
                }).start();
            }
        });

        ingamesoundbtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                if(isSoundOn) {
                    isSoundOn = false;
                    stopCues();
                    releaseEffects();
                    sharedPreferences.edit().putBoolean("sound",false).apply();
                    ingamesoundbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.soundoff,null));
                    if(congratulationSound!=null) { if(congratulationSound.isPlaying()) { congratulationSound.pause(); } }
                } else {
                    isSoundOn = true;
                    sharedPreferences.edit().putBoolean("sound",true).apply();
                    ingamesoundbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.soundon,null));
                    if(congratulationSound!=null) { if(!congratulationSound.isPlaying()) { congratulationSound.start(); } }
                }
            }
        });

        ingamemusicbtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                if(isMusicOn) {
                    isMusicOn = false;
                    sharedPreferences.edit().putBoolean("music",false).apply();
                    ingamemusicbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.musicoff,null));
                } else {
                    isMusicOn = true;
                    sharedPreferences.edit().putBoolean("music",true).apply();
                    ingamemusicbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.musicon,null));
                }
            }
        });

        // rmplayout views
        rmpbackbtn.setOnTouchListener(clickEffect);
        rmpmenubtn.setOnTouchListener(clickEffect);
        ingamermplayout.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
            }
        });
        confirmrmplayout.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
            }
        });
        String finalPlayer1color = player1color;
        rmpp1removeicon.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                confirmrmplayout.setScaleX(0.0f);
                confirmrmplayout.setScaleY(0.0f);
                confirmrmplayout.setVisibility(View.VISIBLE);
                confirmrmplayout.animate().scaleX(1.0f).scaleY(1.0f).setInterpolator(new OvershootInterpolator()).setDuration(200).setListener(new AnimatorListenerAdapter() {
                    @Override
                    public void onAnimationEnd(Animator animation) {
                        super.onAnimationEnd(animation);
                        confirmrmplayout.animate().setListener(null);
                    }
                }).start();
                selectedconfirmrmpplayerindex = 1;
                selectedrmppiece.setImageDrawable(getPieceDrawableByColor(finalPlayer1color));
            }
        });

        String finalPlayer2color = player2color;
        rmpp2removeicon.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                confirmrmplayout.setScaleX(0.0f);
                confirmrmplayout.setScaleY(0.0f);
                confirmrmplayout.setVisibility(View.VISIBLE);
                confirmrmplayout.animate().scaleX(1.0f).scaleY(1.0f).setInterpolator(new OvershootInterpolator()).setDuration(200).setListener(new AnimatorListenerAdapter() {
                    @Override
                    public void onAnimationEnd(Animator animation) {
                        super.onAnimationEnd(animation);
                        confirmrmplayout.animate().setListener(null);
                    }
                }).start();
                selectedconfirmrmpplayerindex = 2;

                selectedrmppiece.setImageDrawable(getPieceDrawableByColor(finalPlayer2color));
            }
        });

        String finalPlayer3color = player3color;
        rmpp3removeicon.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                confirmrmplayout.setScaleX(0.0f);
                confirmrmplayout.setScaleY(0.0f);
                confirmrmplayout.setVisibility(View.VISIBLE);
                confirmrmplayout.animate().scaleX(1.0f).scaleY(1.0f).setInterpolator(new OvershootInterpolator()).setDuration(200).setListener(new AnimatorListenerAdapter() {
                    @Override
                    public void onAnimationEnd(Animator animation) {
                        super.onAnimationEnd(animation);
                        confirmrmplayout.animate().setListener(null);
                    }
                }).start();
                selectedconfirmrmpplayerindex = 3;
                selectedrmppiece.setImageDrawable(getPieceDrawableByColor(finalPlayer3color));
            }
        });

        String finalPlayer4color = player4color;
        rmpp4removeicon.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                confirmrmplayout.setScaleX(0.0f);
                confirmrmplayout.setScaleY(0.0f);
                confirmrmplayout.setVisibility(View.VISIBLE);
                confirmrmplayout.animate().scaleX(1.0f).scaleY(1.0f).setInterpolator(new OvershootInterpolator()).setDuration(200).setListener(new AnimatorListenerAdapter() {
                    @Override
                    public void onAnimationEnd(Animator animation) {
                        super.onAnimationEnd(animation);
                        confirmrmplayout.animate().setListener(null);
                    }
                }).start();
                selectedconfirmrmpplayerindex = 4;
                selectedrmppiece.setImageDrawable(getPieceDrawableByColor(finalPlayer4color));
            }
        });

        if (nop == 3) {
            rmp4bg.setAlpha(0.5f);
            rmpp4removeicon.setOnClickListener(null);
        }

        rmpbackbtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                ingamermplayout.animate().scaleX(0.0f).scaleY(0.0f).setInterpolator(new AnticipateInterpolator()).setDuration(200).setListener(new AnimatorListenerAdapter() {
                    @Override
                    public void onAnimationEnd(Animator animation) {
                        super.onAnimationEnd(animation);
                        ingamermplayout.setVisibility(GONE);
                    }
                }).start();
            }
        });

        rmpmenubtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                menuexitbtn.callOnClick();
            }
        });

        // confirm rmp layout views
        confirmrmpyesbtn.setOnTouchListener(clickEffect);
        confirmrmpnobtn.setOnTouchListener(clickEffect);
        confirmrmpyesbtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                removeThisPlayerByIndex(selectedconfirmrmpplayerindex);
                confirmrmplayout.setVisibility(GONE);
                ingamermplayout.setVisibility(GONE);
            }
        });

        confirmrmpnobtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                confirmrmplayout.animate().scaleX(0.0f).scaleY(0.0f).setInterpolator(new AnticipateInterpolator()).setDuration(200).setListener(new AnimatorListenerAdapter() {
                    @Override
                    public void onAnimationEnd(Animator animation) {
                        super.onAnimationEnd(animation);
                        confirmrmplayout.setVisibility(GONE);
                    }
                }).start();
            }
        });

        // Congratulations screen
        congratulationslayout.setOnClickListener(new View.OnClickListener() {@Override public void onClick(View view) {}});

        congratsmenubtn.setOnTouchListener(clickEffect);
        congratsreplaybtn.setOnTouchListener(clickEffect);
        congratssoundbtn.setOnTouchListener(clickEffect);
        congratssharebtn.setOnTouchListener(clickEffect);
        congratsmenubtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                ingameyesbtn.callOnClick();
            }
        });

        congratssoundbtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                if(isSoundOn) {
                    isSoundOn = false;
                    stopCues();
                    releaseEffects();
                    sharedPreferences.edit().putBoolean("sound",false).apply();
                    congratssoundbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.soundoff,null));
                    if(congratulationSound!=null) { if(congratulationSound.isPlaying()) { congratulationSound.pause(); } }
                } else {
                    isSoundOn = true;
                    sharedPreferences.edit().putBoolean("sound",true).apply();
                    congratssoundbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.soundon,null));
                    if(congratulationSound!=null) { if(!congratulationSound.isPlaying()) { congratulationSound.start(); } }
                }
            }
        });

        congratssharebtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
            }
        });

        congratsreplaybtn.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View view) {
                stopEverything();
                Intent i = getIntent();
                i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
                i.removeExtra(SavedMatch.STATE);
                i.removeExtra(SavedMatch.ID);
                startActivity(i);
                overridePendingTransition(0,0);
                finish();
            }
        });

        if(gametype==1) {
            findViewById(R.id.constraintLayout8).setVisibility(View.VISIBLE);
            findViewById(R.id.imageView114).setVisibility(View.GONE);
            findViewById(R.id.teamslayout).setVisibility(View.GONE);
        }

        if(gametype==2) {
            findViewById(R.id.constraintLayout8).setVisibility(GONE);
            findViewById(R.id.imageView114).setVisibility(View.GONE);
            findViewById(R.id.teamslayout).setVisibility(View.VISIBLE);
            ((ImageView)findViewById(R.id.imageView132)).setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.team1header,null));

            ((ImageView)findViewById(R.id.imageView137)).setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.team2header,null));

            ((ImageView)findViewById(R.id.imageView133)).setImageDrawable(getPieceDrawableByColor("blue"));
            ((ImageView)findViewById(R.id.imageView135)).setImageDrawable(getPieceDrawableByColor("green"));
            ((ImageView)findViewById(R.id.imageView138)).setImageDrawable(getPieceDrawableByColor("red"));
            ((ImageView)findViewById(R.id.imageView140)).setImageDrawable(getPieceDrawableByColor("yellow"));

            ((TextView)findViewById(R.id.team1name1)).setText(player3name);
            ((TextView)findViewById(R.id.team1name2)).setText(player2name);
            ((TextView)findViewById(R.id.team2name1)).setText(player1name);
            ((TextView)findViewById(R.id.team2name2)).setText(player4name);
        }

        if (gametype == 3) {
            findViewById(R.id.constraintLayout8).setVisibility(View.VISIBLE);
            findViewById(R.id.imageView114).setVisibility(GONE);
            findViewById(R.id.teamslayout).setVisibility(GONE);
        }

        if(gametype==4) {
            findViewById(R.id.constraintLayout8).setVisibility(View.VISIBLE);
            findViewById(R.id.imageView114).setVisibility(View.VISIBLE);
            findViewById(R.id.teamslayout).setVisibility(GONE);
        }


        placePieces();
        d = new Dice(mainDiceImageView, nop, color);
        GameWindow.configure(this, completeBackground, false, this::resizeBoardToWindow);
        Bundle match = savedInstanceState == null ? extras.getBundle(SavedMatch.STATE)
                : savedInstanceState.getBundle("match");
        if (match != null) {
            restoreMatch(match);
        } else {
            mainDiceImageView.setVisibility(GONE);
            hintArrow.setVisibility(GONE);
            scheduleTurn(this::startMatch, 450);
        }
    }

    @Override
    protected void onSaveInstanceState(@NonNull Bundle outState) {
        if (d != null) {
            settlePendingTurn();
            outState.putBundle("match", snapshot());
        }
        super.onSaveInstanceState(outState);
    }

    private void requestSave() {
        ingamemenuitemslayout.setVisibility(GONE);
        settlePendingTurn();
        if (gameOver) return;
        SavedMatch slot = new SavedMatch(this);
        if (slot.exists() && !slot.belongsTo(getIntent())) {
            globalHandler.removeCallbacks(botTurn);
            new MaterialAlertDialogBuilder(this)
                    .setTitle(R.string.replace_title)
                    .setMessage(R.string.replace_message)
                    .setNegativeButton(android.R.string.cancel, null)
                    .setPositiveButton(R.string.replace_save, (dialog, which) -> saveAndExit(slot))
                    .setOnDismissListener(dialog -> {
                        if (!isFinishing()) scheduleBot();
                    })
                    .show();
        } else {
            saveAndExit(slot);
        }
    }

    private void saveAndExit(SavedMatch slot) {
        settlePendingTurn();
        if (gameOver || isFinishing()) return;
        try {
            slot.save(getIntent(), snapshot());
        } catch (java.io.IOException | org.json.JSONException failure) {
            android.widget.Toast.makeText(this, R.string.save_failed, android.widget.Toast.LENGTH_LONG).show();
            return;
        }
        android.widget.Toast.makeText(this, R.string.game_saved, android.widget.Toast.LENGTH_SHORT).show();
        ingameyesbtn.performClick();
    }

    Bundle snapshot() {
        Bundle match = new Bundle();
        ArrayList<String> order = new ArrayList<>();
        for (Player player : players) {
            order.add(player.color);
        }
        match.putStringArrayList("order", order);
        match.putStringArrayList("winners", new ArrayList<>(winnerColors));
        match.putStringArrayList("removed", new ArrayList<>(removedColors));
        match.putString("active", currentPlayerColor);
        match.putInt("next", currentPlayerIndex);
        match.putInt("pendingDice", currentPlayerDice);
        match.putInt("lastFace", lastDiceFace);
        match.putBoolean("canRoll", d.isDiceClickable);
        match.putBoolean("extraRoll", isDiceMovableExtraChance);
        match.putBoolean("gameOver", gameOver);
        for (List<Piece> pieces : Arrays.asList(rp, gp, bp, yp)) {
            for (int i = 0; i < pieces.size(); i++) {
                Piece piece = pieces.get(i);
                Bundle token = new Bundle();
                token.putInt("block", piece.currBlock);
                token.putInt("steps", piece.numberOfSteps);
                token.putInt("homeSteps", piece.currWinnerBlock);
                match.putBundle(piece.colour + i, token);
            }
        }
        return match;
    }

    private void restoreMatch(Bundle match) {
        List<Player> originalPlayers = new ArrayList<>(players);
        List<String> order = match.getStringArrayList("order");
        winnerColors.addAll(match.getStringArrayList("winners"));
        removedColors.addAll(match.getStringArrayList("removed"));
        players.clear();
        for (String color : order) {
            players.add(findPlayer(originalPlayers, color));
        }
        for (List<Piece> pieces : Arrays.asList(rp, gp, bp, yp)) {
            for (int i = 0; i < pieces.size(); i++) {
                Piece piece = pieces.get(i);
                Bundle token = match.getBundle(piece.colour + i);
                piece.currBlock = token.getInt("block");
                piece.numberOfSteps = token.getInt("steps");
                piece.currWinnerBlock = token.getInt("homeSteps");
                piece.isAlive = piece.currBlock >= 0;
                piece.isClickable = false;
                piece.hasCompletedItsPurpose = piece.currWinnerBlock >= 6;
                piece.isReadyToEnterWinnerZone =
                        piece.currBlock == piece.endPosition || piece.currWinnerBlock > 0;
                if (piece.isReadyToEnterWinnerZone) {
                    piece.winnerBlocks = getWinnerBlocks(piece.endPosition);
                }
            }
        }
        for (String color : removedColors) {
            showRemovedPlayer(findPlayer(originalPlayers, color));
        }
        for (String color : winnerColors) {
            Player winner = findPlayer(originalPlayers, color);
            if (gametype == 2) {
                hidePlayerPieces(color);
                hideThisPlayerDiceBg(winner.index + 1);
            } else {
                setCurrentPlayerAsWinnerAtCurrentPosition(winner.index, winner.color, winner.name);
            }
        }
        if (players.size() <= 2 || !winnerColors.isEmpty()) {
            menuremoveplayersbtn.setVisibility(GONE);
        }
        matchStarted = true;
        gameOver = match.getBoolean("gameOver");
        currentPlayer = findPlayer(originalPlayers, match.getString("active"));
        currentPlayerIndex = match.getInt("next");
        currentPlayerDice = match.getInt("pendingDice");
        lastDiceFace = match.getInt("lastFace");
        d.isDiceClickable = match.getBoolean("canRoll");
        isDiceMovableExtraChance = match.getBoolean("extraRoll");
        gameStartImageView.setVisibility(GONE);
        d.displayFace(lastDiceFace);
        placePieces();
        showCurrentPlayer();
        if (gameOver) {
            if (gametype == 2) {
                showTeamResults(winnerColors.get(winnerColors.size() - 1));
            } else {
                showLastPlace(players.get(0));
                showGameOverScreen();
            }
        } else if (currentPlayerDice > 0) {
            hintArrow.setVisibility(GONE);
            for (Piece piece : getPiecesByColor(currentPlayerColor)) {
                piece.check(currentPlayerDice);
            }
        }
    }

    private Player findPlayer(List<Player> players, String color) {
        for (Player player : players) {
            if (player.color.equals(color)) {
                return player;
            }
        }
        throw new IllegalStateException("Unknown player color: " + color);
    }

    private void startMatch() {
        if (gametype == 3) {
            for (Player player : players) {
                List<Piece> pieces = getPiecesByColor(player.color);
                pieces.get(0).putOnBoard();
                pieces.get(1).putOnBoard();
            }
            placePieces();
        } else if (oneTokenOut) {
            for (Player player : players) {
                getPiecesByColor(player.color).get(0).putOnBoard();
            }
            placePieces();
        }
        playEffect(R.raw.gamestartsound);
        matchStarted = true;
        gameStartImageView.setVisibility(GONE);
        mainDiceImageView.setVisibility(View.VISIBLE);
        switchPlayers();
    }

    private void scheduleTurn(Runnable action, long delay) {
        pendingTurn = action;
        if (foreground && !settlingTurn) {
            globalHandler.postDelayed(turnTick, delay);
        }
    }

    private void finishPendingTurn() {
        Runnable action = pendingTurn;
        pendingTurn = null;
        if (action != null) {
            action.run();
        }
    }

    // Finish a roll or move before saving the match so it can only be applied once.
    private void settlePendingTurn() {
        globalHandler.removeCallbacks(turnTick);
        settlingTurn = true;
        try {
            while (pendingTurn != null) {
                finishPendingTurn();
            }
        } finally {
            settlingTurn = false;
        }
    }

    private void scheduleBot() {
        globalHandler.removeCallbacks(botTurn);
        if (foreground && !gameOver && boardLayoutDialog == null
                && currentPlayer != null && currentPlayer.isBot) {
            globalHandler.postDelayed(botTurn, 400);
        }
    }

    private void playCue(int effect) {
        if (!foreground || settlingTurn || !isSoundOn) return;
        int active = streams.get(effect);
        if (active != 0) cues.stop(active);
        streams.put(effect, cues.play(cueIds.get(effect), 1f, 1f, 1, 0, 1f));
    }

    private void stopCues() {
        for (int i = 0; i < streams.size(); i++) cues.stop(streams.valueAt(i));
        streams.clear();
    }

    private void playEffect(int effect) {
        if (!foreground || settlingTurn || !isSoundOn) {
            return;
        }
        MediaPlayer player = MediaPlayer.create(this, effect);
        if (player != null) {
            effects.add(player);
            player.setOnCompletionListener(completed -> {
                if (effects.remove(completed)) {
                    completed.release();
                }
            });
            player.start();
        }
    }

    private void pauseSound(MediaPlayer player) {
        if (player != null && player.isPlaying()) {
            player.pause();
        }
    }

    private void releaseEffects() {
        for (MediaPlayer effect : effects) {
            effect.release();
        }
        effects.clear();
    }

    private void stopEverything() {
        pendingTurn = null;
        for (List<Piece> pieces : Arrays.asList(rp, gp, bp, yp)) {
            if (pieces != null) {
                for (Piece piece : pieces) piece.cancelFrame();
            }
        }
        globalHandler.removeCallbacksAndMessages(null);
        releaseEffects();
        if (congratulationSound != null) {
            congratulationSound.release();
            congratulationSound = null;
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (d == null) {
            return;
        }
        foreground = true;
        hintAnimation.start();
        if (!matchStarted) {
            globalHandler.postDelayed(turnTick, 450);
        } else {
            placePieces();
            for (Piece piece : getPiecesByColor(currentPlayerColor)) {
                if (piece.isClickable && currentPlayerDice > 0) {
                    piece.activeState();
                }
            }
            if (congratulationSound != null && isSoundOn) {
                congratulationSound.start();
            }
            scheduleBot();
        }
    }

    @Override
    protected void onPause() {
        foreground = false;
        if (d != null) {
            settlePendingTurn();
            globalHandler.removeCallbacksAndMessages(null);
            hintAnimation.cancel();
            for (List<Piece> pieces : Arrays.asList(rp, gp, bp, yp)) {
                for (Piece piece : pieces) {
                    piece.rotateAnimator.cancel();
                    piece.piece.animate().cancel();
                }
            }
            if (burst != null) burst.stop();
            stopCues();
            pauseSound(congratulationSound);
            releaseEffects();
        }
        super.onPause();
    }

    @Override
    protected void onDestroy() {
        if (boardLayoutDialog != null) {
            boardLayoutDialog.setOnDismissListener(null);
            boardLayoutDialog.dismiss();
        }
        stopEverything();
        if (cues != null) cues.release();
        super.onDestroy();
    }

    private void hideThisPlayerDiceBg(int index) {
        switch (index) {
            case 1:
                findViewById(R.id.bleftdicebg).setVisibility(GONE);
                break;
            case 2:
                findViewById(R.id.tleftdicebg).setVisibility(GONE);
                break;
            case 3:
                findViewById(R.id.trightdicebg).setVisibility(GONE);
                break;
            case 4:
                findViewById(R.id.brightdicebg).setVisibility(GONE);
                break;
        }
    }

    private void removeThisPlayerByIndex(int index) {
        settlePendingTurn();
        if (players.size() <= 2 || gameOver) {
            return;
        }
        Player removed = null;
        for (Player player : players) {
            if (player.index == index - 1) {
                removed = player;
                break;
            }
        }
        if (removed == null) {
            return;
        }
        Player next = players.get(currentPlayerIndex);
        int removedIndex = players.indexOf(removed);
        players.remove(removed);
        removedColors.add(removed.color);
        showRemovedPlayer(removed);
        if (removed == currentPlayer) {
            currentPlayerIndex = removedIndex % players.size();
            switchPlayers();
        } else {
            currentPlayerIndex = next == removed ? removedIndex % players.size()
                    : players.indexOf(next);
        }
        if (players.size() == 2) {
            menuremoveplayersbtn.setVisibility(GONE);
        }
    }

    private void hidePlayerPieces(String color) {
        for (Piece piece : getPiecesByColor(color)) {
            piece.inactiveState();
            piece.piece.setVisibility(GONE);
        }
    }

    private void showRemovedPlayer(Player player) {
        int index = player.index;
        View[] rows = {rmp1bg, rmp2bg, rmp3bg, rmp4bg};
        View[] removeButtons = {rmpp1removeicon, rmpp2removeicon, rmpp3removeicon, rmpp4removeicon};
        ImageView[] exitBoxes = {p1exitbox, p2exitbox, p3exitbox, p4exitbox};
        rows[index].setAlpha(0.5f);
        removeButtons[index].setOnClickListener(null);
        hideThisPlayerDiceBg(index + 1);
        hidePlayerPieces(player.color);
        exitBoxes[index].setImageDrawable(getExitBoxByColor(player.color));
        exitBoxes[index].setVisibility(View.VISIBLE);
    }

    private Drawable getExitBoxByColor(String color) {
        switch (color)
        {
            case "red":
                return ResourcesCompat.getDrawable(getResources(),R.drawable.redexitbox,null);
            case "blue":
                return ResourcesCompat.getDrawable(getResources(),R.drawable.blueexitbox,null);
            case "green":
                return ResourcesCompat.getDrawable(getResources(),R.drawable.greenexitbox,null);
            case "yellow":
                return ResourcesCompat.getDrawable(getResources(),R.drawable.yellowexitbox,null);
        }
        return ResourcesCompat.getDrawable(getResources(),R.drawable.redexitbox,null);
    }

    void addPiecesToRmpLayout(String color,String name,int index) {
        switch (index) {
            case 1:
                rmpp1piece.setImageDrawable(getPieceDrawableByColor(color));
                rmpp1name.setText(name);
                break;
            case 2:
                rmpp2piece.setImageDrawable(getPieceDrawableByColor(color));
                rmpp2name.setText(name);
                break;
            case 3:
                rmpp3piece.setImageDrawable(getPieceDrawableByColor(color));
                rmpp3name.setText(name);
                break;
            case 4:
                rmpp4piece.setImageDrawable(getPieceDrawableByColor(color));
                rmpp4name.setText(name);
                break;
        }
    }


    void switchPlayers() {
        currentPlayer = players.get(currentPlayerIndex);
        currentPlayerIndex = (currentPlayerIndex + 1) % players.size();
        showCurrentPlayer();
        currentPlayerDice = -1;
        isDiceMovableExtraChance = false;
        d.isDiceClickable = true;
        scheduleBot();
    }

    private void showCurrentPlayer() {
        currentPlayerPosition = currentPlayer.getPosition();
        currentPlayerColor = currentPlayer.getColor();
        currentPlayerSelectedIndex = currentPlayer.getIndex();
        currentPlayerName = currentPlayer.name;
        if (!gameOver) {
            redHomeBlink.setVisibility(View.VISIBLE);
            currentPlayer.setActive();
            moveDice(currentPlayerPosition);
            hintArrow.setVisibility(currentPlayer.isBot ? GONE : View.VISIBLE);
        }
    }

    void moveDice(int position)
    {
        switch(position)
        {
            case 1:
                moveToTopLeft();
                break;
            case 2:
                moveToTopRight();
                break;
            case 3:
                moveToBottomLeft();
                break;
            case 4:
                moveToBottomRight();
                break;
        }

    }

    private void createPieces(String color, int position,String playername,boolean isBot) {
        if(nop==2) {
            if(players.size()==0)
            { players.add(new Player(position, color, playername, isBot, 0)); }
            else
            { players.add(new Player(position, color, playername, isBot, 2)); }
        }else {
            players.add(new Player(position, color, playername, isBot, players.size()));
            addPiecesToRmpLayout(color,getPlayerNameByPosition(position).getText().toString(),players.size());
        }
        float pos[][];
        int sPos[] = {39,0,26,13};
        switch (position) {case 1: pos = pos1; break; case 2: pos = pos2; break; case 3: pos = pos3; break; case 4: pos = pos4; break; default: pos = new float[4][2]; }
        switch (color) {
            case "red":
                rp.add(new Piece("red", redpiece1, findViewById(R.id.red1activecircle), findViewById(R.id.imageView6), findViewById(R.id.imageView7),  sPos[position - 1], pos[0][0], pos[0][1],isBot));
                rp.add(new Piece("red", redpiece2, findViewById(R.id.red2activecircle), findViewById(R.id.imageView62), findViewById(R.id.imageView72),  sPos[position - 1], pos[1][0], pos[1][1],isBot));
                rp.add(new Piece("red", redpiece3, findViewById(R.id.red3activecircle), findViewById(R.id.imageView63), findViewById(R.id.imageView73),  sPos[position - 1], pos[2][0], pos[2][1],isBot));
                rp.add(new Piece("red", redpiece4, findViewById(R.id.red4activecircle), findViewById(R.id.imageView64), findViewById(R.id.imageView74),  sPos[position - 1], pos[3][0], pos[3][1],isBot));
                break;
            case "green":
                gp.add(new Piece("green", greenpiece1, findViewById(R.id.green1activecircle), findViewById(R.id.imageView51), findViewById(R.id.imageView81),  sPos[position - 1], pos[0][0], pos[0][1],isBot));
                gp.add(new Piece("green", greenpiece2, findViewById(R.id.green2activecircle), findViewById(R.id.imageView52), findViewById(R.id.imageView82),  sPos[position - 1], pos[1][0], pos[1][1],isBot));
                gp.add(new Piece("green", greenpiece3, findViewById(R.id.green3activecircle), findViewById(R.id.imageView53), findViewById(R.id.imageView83),  sPos[position - 1], pos[2][0], pos[2][1],isBot));
                gp.add(new Piece("green", greenpiece4, findViewById(R.id.green4activecircle), findViewById(R.id.imageView54), findViewById(R.id.imageView84),  sPos[position - 1], pos[3][0], pos[3][1],isBot));
                break;
            case "blue":
                bp.add(new Piece("blue", bluepiece1, findViewById(R.id.blue1activecircle), findViewById(R.id.imageView41), findViewById(R.id.imageView91),  sPos[position - 1], pos[0][0], pos[0][1],isBot));
                bp.add(new Piece("blue", bluepiece2, findViewById(R.id.blue2activecircle), findViewById(R.id.imageView42), findViewById(R.id.imageView92),  sPos[position - 1], pos[1][0], pos[1][1],isBot));
                bp.add(new Piece("blue", bluepiece3, findViewById(R.id.blue3activecircle), findViewById(R.id.imageView43), findViewById(R.id.imageView93),  sPos[position - 1], pos[2][0], pos[2][1],isBot));
                bp.add(new Piece("blue", bluepiece4, findViewById(R.id.blue4activecircle), findViewById(R.id.imageView44), findViewById(R.id.imageView94),  sPos[position - 1], pos[3][0], pos[3][1],isBot));
                break;
            case "yellow":
                yp.add(new Piece("yellow", yellowpiece1, findViewById(R.id.yellow1activecircle), findViewById(R.id.imageView31), findViewById(R.id.imageView101),  sPos[position - 1], pos[0][0], pos[0][1],isBot));
                yp.add(new Piece("yellow", yellowpiece2, findViewById(R.id.yellow2activecircle), findViewById(R.id.imageView32), findViewById(R.id.imageView102),  sPos[position - 1], pos[1][0], pos[1][1],isBot));
                yp.add(new Piece("yellow", yellowpiece3, findViewById(R.id.yellow3activecircle), findViewById(R.id.imageView33), findViewById(R.id.imageView103),  sPos[position - 1], pos[2][0], pos[2][1],isBot));
                yp.add(new Piece("yellow", yellowpiece4, findViewById(R.id.yellow4activecircle), findViewById(R.id.imageView34), findViewById(R.id.imageView104),  sPos[position - 1], pos[3][0], pos[3][1],isBot));
                break;
        }
    }

    View getStepBubble(int n)
    {
        switch (n)
        {
            case 1:
                return step1;
            case 2:
                return step2;
            case 3:
                return step3;
            case 4:
                return step4;
            case 5:
                return step5;
            case 6:
                return step6;
        }
        return step1;
    }

    void initViews()
    {
        sharedPreferences = getSharedPreferences("LudoModUser",MODE_PRIVATE);
        motion = new MotionSettings(sharedPreferences.getInt(TOKEN_SPEED, MotionSettings.DEFAULT),
                sharedPreferences.getInt(RING_SPEED, MotionSettings.DEFAULT),
                sharedPreferences.getBoolean(SLIDE, false));
        diceReach = Math.max(0, Math.min(48, sharedPreferences.getInt(DICE_REACH_PREF, DEFAULT_REACH)));
        boardSidePaddingDp = BoardLayout.sidePadding(
                sharedPreferences.getInt(BOARD_PADDING_PREF, BoardLayout.DEFAULT_PADDING_DP));
        boardVerticalPosition = BoardLayout.verticalPosition(
                sharedPreferences.getInt(BOARD_POSITION_PREF, BoardLayout.CENTER));

        botwins= sharedPreferences.getInt("botwins",0);
        botloses=sharedPreferences.getInt("botloses",0);
        ((TextView)findViewById(R.id.userwins)).setText((botwins+""));
        ((TextView)findViewById(R.id.userloses)).setText((botloses+""));

        isSoundOn = sharedPreferences.getBoolean("sound",true);
        isMusicOn = sharedPreferences.getBoolean("music",false);

        completeBackground = findViewById(R.id.activitybg);
        boardFrame = findViewById(R.id.relativeLayout);
        displayMetrics = getResources().getDisplayMetrics();
        ludoBoard = findViewById(R.id.imageView);
        ludoBoard.getOverlay().add(yardSpots);
        red1activecircle = findViewById(R.id.red1activecircle);
        red2activecircle = findViewById(R.id.red2activecircle);
        red3activecircle = findViewById(R.id.red3activecircle);
        red4activecircle = findViewById(R.id.red4activecircle);
        redHomeBlink = findViewById(R.id.imageView3);
        redpiece1 = findViewById(R.id.redpiece1);
        redpiece2 = findViewById(R.id.redpiece2);
        redpiece3 = findViewById(R.id.redpiece3);
        redpiece4 = findViewById(R.id.redpiece4);

        greenpiece1 = findViewById(R.id.greenpiece1);
        greenpiece2 = findViewById(R.id.greenpiece2);
        greenpiece3 = findViewById(R.id.greenpiece3);
        greenpiece4 = findViewById(R.id.greenpiece4);

        bluepiece1 = findViewById(R.id.bluepiece1);
        bluepiece2 = findViewById(R.id.bluepiece2);
        bluepiece3 = findViewById(R.id.bluepiece3);
        bluepiece4 = findViewById(R.id.bluepiece4);

        yellowpiece1 = findViewById(R.id.yellowpiece1);
        yellowpiece2 = findViewById(R.id.yellowpiece2);
        yellowpiece3 = findViewById(R.id.yellowpiece3);
        yellowpiece4 = findViewById(R.id.yellowpiece4);

        // player names 1 to 4
        playername1 = findViewById(R.id.pname1);
        playername2 = findViewById(R.id.pname2);
        playername3 = findViewById(R.id.pname3);
        playername4 = findViewById(R.id.pname4);

        mainDiceImageView = findViewById(R.id.maindiceimageview);
        hintArrow = findViewById(R.id.hintarrowleft);

        crownIndex1 = findViewById(R.id.winnercrownindex1);
        crownIndex2 = findViewById(R.id.winnercrownindex2);
        crownIndex3 = findViewById(R.id.winnercrownindex3);
        crownIndex4 = findViewById(R.id.winnercrownindex4);

        // ingame menu items
        ingamemenubtn = findViewById(R.id.ingamemenubtn);
        ingamemenuitemslayout = findViewById(R.id.ingamemenuitemslayout);
        menuremoveplayersbtn = findViewById(R.id.rmpitemmenu);
        menuexitbtn = findViewById(R.id.exititemmenu);

        // ingame exitlayout views
        quitgamelayout = findViewById(R.id.ingamequitlayout);
        ingameyesbtn = findViewById(R.id.ingamequitlayoutyesbtn);
        ingamenobtn = findViewById(R.id.ingamequitlayoutnobtn);
        ingamesoundbtn = findViewById(R.id.ingamequitlayoutsoundbtn);
        ingamemusicbtn = findViewById(R.id.ingamequitlayoutmusicbtn);

        //in game rmplayout
        ingamermplayout = findViewById(R.id.ingamermplayout);
        rmp1bg = findViewById(R.id.rmp1);
        rmp2bg = findViewById(R.id.rmp2);
        rmp3bg = findViewById(R.id.rmp3);
        rmp4bg = findViewById(R.id.rmp4);
        rmpp1piece = findViewById(R.id.rmp1piece);
        rmpp2piece = findViewById(R.id.rmp2piece);
        rmpp3piece = findViewById(R.id.rmp3piece);
        rmpp4piece = findViewById(R.id.rmp4piece);
        rmpp1removeicon = findViewById(R.id.rmp1btn);
        rmpp2removeicon = findViewById(R.id.rmp2btn);
        rmpp3removeicon = findViewById(R.id.rmp3btn);
        rmpp4removeicon = findViewById(R.id.rmp4btn);
        rmpbackbtn = findViewById(R.id.rmpbackbtn);
        rmpmenubtn = findViewById(R.id.rmpmenubtn);
        rmpp1name = findViewById(R.id.rmp1name);
        rmpp2name = findViewById(R.id.rmp2name);
        rmpp3name = findViewById(R.id.rmp3name);
        rmpp4name = findViewById(R.id.rmp4name);


        //in gmae rmp sublayout confirmrmplayout
        confirmrmplayout = findViewById(R.id.confirmrmplayout);
        selectedrmppiece = findViewById(R.id.confirmremovepieceview);
        confirmrmpyesbtn = findViewById(R.id.confirmrmpyesbtn);
        confirmrmpnobtn = findViewById(R.id.confirmrmpnobtn);

        // players exit boxes
        p1exitbox = findViewById(R.id.p1exitbox);
        p2exitbox = findViewById(R.id.p2exitbox);
        p3exitbox = findViewById(R.id.p3exitbox);
        p4exitbox = findViewById(R.id.p4exitbox);

        // congratulaions layout

        congratulationslayout = findViewById(R.id.congratulationsscreen);

        congratsmenubtn = findViewById(R.id.congratsscreenmenubtn);
        congratssoundbtn = findViewById(R.id.congratsscreensoundbtn);
        congratssharebtn = findViewById(R.id.congratssharebtn);
        congratsreplaybtn = findViewById(R.id.congratsscreenreplaybtn);

        winnerlistp1layout = findViewById(R.id.winnerpositionlayout1);
        winnerlistp2layout = findViewById(R.id.winnerpositionlayout2);
        winnerlistp3layout = findViewById(R.id.winnerpositionlayout3);
        winnerlistp4layout = findViewById(R.id.winnerpositionlayout4);

        wlistcrown1 = findViewById(R.id.winnerliscrown1);
        wlistcrown2 = findViewById(R.id.winnerliscrown2);
        wlistcrown3 = findViewById(R.id.winnerliscrown3);
        wlistcrown4 = findViewById(R.id.winnerliscrown4);
        wlistpiece1 = findViewById(R.id.winnerlistp1);
        wlistpiece2 = findViewById(R.id.winnerlistp2);
        wlistpiece3 = findViewById(R.id.winnerlistp3);
        wlistpiece4 = findViewById(R.id.winnerlistp4);
        wlistwinorlose1 = findViewById(R.id.winorlose1);
        wlistwinorlose2 = findViewById(R.id.winorlose2);
        wlistwinorlose3 = findViewById(R.id.winorlose3);
        wlistwinorlose4 = findViewById(R.id.winorlose4);

        wlistname1 = findViewById(R.id.winnerlistpname1);
        wlistname2 = findViewById(R.id.winnerlistpname2);
        wlistname3 = findViewById(R.id.winnerlistpname3);
        wlistname4 = findViewById(R.id.winnerlistpname4);

        gameStartImageView = findViewById(R.id.gamestartimageview);

        pos1 = new float[4][2];
        pos2 = new float[4][2];
        pos3 = new float[4][2];
        pos4 = new float[4][2];

        players = new ArrayList<>();

        rp = new ArrayList<>();
        gp = new ArrayList<>();
        bp = new ArrayList<>();
        yp = new ArrayList<>();

        step1 = findViewById(R.id.step1);
        step2 = findViewById(R.id.step2);
        step3 = findViewById(R.id.step3);
        step4 = findViewById(R.id.step4);
        step5 = findViewById(R.id.step5);
        step6 = findViewById(R.id.step6);

        redCircle = AppCompatResources.getDrawable(this,R.drawable.red_circle_shaded);
        greenCircle = AppCompatResources.getDrawable(this,R.drawable.green_circle_shaded);
        blueCircle = AppCompatResources.getDrawable(this,R.drawable.blue_circle_shaded);
        yellowCircle = AppCompatResources.getDrawable(this,R.drawable.yellow_circle_shaded);

        wBlocks52 = new int[] {52, 53, 54, 55, 56, 57};
        wBlocks58 = new int[] {58, 59, 60, 61, 62, 63};
        wBlocks64 = new int[] {64, 65, 66, 67, 68, 69};
        wBlocks70 = new int[] {70, 71, 72, 73, 74, 75};

        AudioAttributes attributes = new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build();
        cues = new SoundPool.Builder().setAudioAttributes(attributes).setMaxStreams(6).build();
        for (int cue : new int[]{R.raw.step, R.raw.death, R.raw.diceroll, R.raw.safe, R.raw.panta}) {
            cueIds.put(cue, cues.load(this, cue, 1));
        }

        if(isSoundOn) {
            ingamesoundbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.soundon,null));
            congratssoundbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.soundon,null));
        } else { ingamesoundbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.soundoff,null));
            congratssoundbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.soundoff,null));}

        if(isMusicOn) {
            ingamemusicbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.musicon,null));
        } else { ingamemusicbtn.setImageDrawable(ResourcesCompat.getDrawable(getResources(),R.drawable.musicoff,null)); }


    }

    private boolean over(View view, float px, float py) {
        if (!view.isShown()) return false;
        view.getLocationInWindow(touchLocation);
        return px >= touchLocation[0] && px < touchLocation[0] + view.getWidth()
                && py >= touchLocation[1] && py < touchLocation[1] + view.getHeight();
    }

    private View activeTray() {
        switch (currentPlayerPosition) {
            case 1: return d.tLeftLayout;
            case 2: return d.tRightLayout;
            case 3: return d.bLeftLayout;
            default: return d.bRightLayout;
        }
    }

    boolean inDiceTarget(float px, float py) {
        View tray = activeTray();
        if (!tray.isShown()) return false;
        boolean top = currentPlayerPosition <= 2;
        tray.getLocationInWindow(touchLocation);
        float dx = px - touchLocation[0] - tray.getWidth() / 2f;
        float dy = (py - touchLocation[1] - tray.getHeight() / 2f) * (top ? -1 : 1);
        float width = Math.min(dp(127), tray.getWidth() + 34f * tray.getHeight() / 62);
        float half = Math.max(dp(44), Math.min(dp(70), tray.getHeight() + dp(13))) / 2f;
        completeBackground.getLocationInWindow(touchLocation);
        int safeTop = touchLocation[1] + completeBackground.getPaddingTop();
        int safeBottom = touchLocation[1] + completeBackground.getHeight() - completeBackground.getPaddingBottom();
        boardFrame.getLocationInWindow(touchLocation);
        int boardTop = touchLocation[1] + boardFrame.getPaddingTop();
        // Expansion goes away from the board. Reserve the lower menu even at maximum travel.
        return Math.abs(dx) <= width / 2 && dy >= -half && dy <= half + dp(diceReach)
                && py >= safeTop && py < safeBottom - dp(62)
                && (top ? py < boardTop : py >= boardTop + ludoBoard.getHeight());
    }

    private View tappedPiece(float px, float py) {
        float best = .8f * .8f;
        View result = null;
        for (Piece candidate : getPiecesByColor(currentPlayerColor)) {
            View view = candidate.piece;
            if (!candidate.isClickable || !view.isShown()) continue;
            view.getLocationInWindow(touchLocation);
            float dx = (px - touchLocation[0] - pivotX * view.getScaleX()) / blockSize;
            float dy = (py - touchLocation[1] - pivotY * view.getScaleY()) / blockSize;
            float score = TokenPose.touchScore(dx, dy, !normalPiece);
            if (score < best) {
                best = score;
                result = view;
            }
        }
        return result;
    }

    @Override public boolean dispatchTouchEvent(MotionEvent event) {
        int action = event.getActionMasked();
        float px = event.getX(), py = event.getY();
        if (action == MotionEvent.ACTION_DOWN) {
            trackingTap = false;
            touchTarget = null;
            if (d != null && foreground && currentPlayer != null && !currentPlayer.isBot
                    && !gameOver && boardLayoutDialog == null && !quitgamelayout.isShown()
                    && !ingamermplayout.isShown() && !confirmrmplayout.isShown()
                    && !ingamemenuitemslayout.isShown() && !over(ingamemenubtn, px, py)) {
                if (d.canRoll()) {
                    if (inDiceTarget(px, py)) touchTarget = mainDiceImageView;
                    // The transparent margin of the die image can cross the board.
                    trackingTap = touchTarget != null || over(mainDiceImageView, px, py);
                } else if (currentPlayerDice > 0 && !d.isRolling) {
                    touchTarget = tappedPiece(px, py);
                    trackingTap = true;
                }
                downX = px;
                downY = py;
            }
        }
        if (!trackingTap) return super.dispatchTouchEvent(event);
        if (action == MotionEvent.ACTION_POINTER_DOWN ||
                Math.hypot(px - downX, py - downY) > android.view.ViewConfiguration.get(this).getScaledTouchSlop()) {
            touchTarget = null;
        }
        if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL) {
            View target = touchTarget;
            trackingTap = false;
            touchTarget = null;
            if (action == MotionEvent.ACTION_UP && target != null && target.isClickable()
                    && target.isShown() && foreground) target.performClick();
        }
        return true;
    }

    private void showBoardLayout() {
        ingamemenuitemslayout.setVisibility(GONE);
        if (matchStarted) {
            settlePendingTurn();
        }
        if (gameOver) {
            return;
        }
        globalHandler.removeCallbacks(botTurn);

        View controls = getLayoutInflater().inflate(R.layout.dialog_board_layout, null);
        Slider reach = controls.findViewById(R.id.dice_reach);
        TextView label = controls.findViewById(R.id.dice_reach_label);
        reach.setValue(diceReach);
        label.setText(getString(R.string.dice_reach, diceReach));
        reach.addOnChangeListener((slider, value, fromUser) -> {
            diceReach = Math.round(value);
            label.setText(getString(R.string.dice_reach, diceReach));
            sharedPreferences.edit().putInt(DICE_REACH_PREF, diceReach).apply();
        });
        Slider position = controls.findViewById(R.id.board_vertical_position);
        Slider padding = controls.findViewById(R.id.board_side_padding);
        Slider token = controls.findViewById(R.id.token_speed);
        Slider ring = controls.findViewById(R.id.ring_speed);
        android.widget.RadioGroup style = controls.findViewById(R.id.token_style);
        style.check(motion.slide ? R.id.token_slide : R.id.token_hop);
        token.setValue(motion.tokenPercent);
        ring.setValue(motion.ringPercent);
        bindSpeedButtons(controls, token, R.id.token_minus, R.id.token_plus);
        bindSpeedButtons(controls, ring, R.id.ring_minus, R.id.ring_plus);
        token.setLabelFormatter(this::speedLabel);
        ring.setLabelFormatter(this::speedLabel);
        updateSpeedLabels(controls);
        token.addOnChangeListener((slider, value, fromUser) ->
                saveMotion(controls, Math.round(value), motion.ringPercent, motion.slide));
        ring.addOnChangeListener((slider, value, fromUser) ->
                saveMotion(controls, motion.tokenPercent, Math.round(value), motion.slide));
        style.setOnCheckedChangeListener((group, checked) ->
                saveMotion(controls, motion.tokenPercent, motion.ringPercent, checked == R.id.token_slide));
        position.setValue(boardVerticalPosition);
        padding.setValue(boardSidePaddingDp);
        position.setLabelFormatter(value -> {
            int offset = Math.round(value) - BoardLayout.CENTER;
            if (offset == 0) {
                return getString(R.string.board_position_centered);
            }
            return getString(offset < 0 ? R.string.board_position_up : R.string.board_position_down,
                    Math.abs(offset) * 2);
        });
        padding.setLabelFormatter(value -> getString(R.string.board_padding_value, Math.round(value)));
        position.addOnChangeListener((slider, value, fromUser) ->
                saveBoardLayout(Math.round(value), boardSidePaddingDp));
        padding.addOnChangeListener((slider, value, fromUser) ->
                saveBoardLayout(boardVerticalPosition, Math.round(value)));

        AlertDialog dialog = new MaterialAlertDialogBuilder(this)
                .setTitle(R.string.board_layout_title)
                .setView(controls)
                .setNeutralButton(R.string.board_layout_reset, null)
                .setPositiveButton(R.string.board_layout_done, null)
                .create();
        boardLayoutDialog = dialog;
        dialog.setOnDismissListener(ignored -> {
            boardLayoutDialog = null;
            scheduleBot();
        });
        Window window = dialog.getWindow();
        if (window != null) {
            window.setGravity(Gravity.BOTTOM);
            window.setDimAmount(0.12f);
        }
        dialog.show();
        if (window != null) {
            GameWindow.hideSystemBars(window);
        }
        dialog.getButton(AlertDialog.BUTTON_NEUTRAL).setOnClickListener(view -> {
            reach.setValue(DEFAULT_REACH);
            position.setValue(BoardLayout.CENTER);
            padding.setValue(BoardLayout.DEFAULT_PADDING_DP);
            token.setValue(MotionSettings.DEFAULT);
            ring.setValue(MotionSettings.DEFAULT);
            style.check(R.id.token_hop);
        });
    }

    private void bindSpeedButtons(View controls, Slider slider, int minusId, int plusId) {
        View minus = controls.findViewById(minusId);
        View plus = controls.findViewById(plusId);
        Runnable update = () -> {
            minus.setEnabled(slider.getValue() > slider.getValueFrom());
            plus.setEnabled(slider.getValue() < slider.getValueTo());
        };
        minus.setOnClickListener(v -> slider.setValue(Math.max(slider.getValueFrom(), slider.getValue() - 1)));
        plus.setOnClickListener(v -> slider.setValue(Math.min(slider.getValueTo(), slider.getValue() + 1)));
        slider.addOnChangeListener((view, value, fromUser) -> update.run());
        update.run();
    }

    private String speedLabel(float value) {
        return new java.text.DecimalFormat("0.00").format(value / 100f) + "×";
    }

    private void updateSpeedLabels(View controls) {
        ((TextView) controls.findViewById(R.id.token_speed_label))
                .setText(getString(R.string.token_speed, speedLabel(motion.tokenPercent)));
        ((TextView) controls.findViewById(R.id.ring_speed_label))
                .setText(getString(R.string.ring_speed, speedLabel(motion.ringPercent)));
    }

    private void saveMotion(View controls, int token, int ring, boolean slide) {
        int previousRing = motion.ringPercent;
        motion = new MotionSettings(token, ring, slide);
        sharedPreferences.edit().putInt(TOKEN_SPEED, motion.tokenPercent)
                .putInt(RING_SPEED, motion.ringPercent).putBoolean(SLIDE, slide).apply();
        updateSpeedLabels(controls);
        if (previousRing != motion.ringPercent) {
            for (List<Piece> pieces : Arrays.asList(rp, gp, bp, yp)) {
                for (Piece piece : pieces) {
                    if (piece.isClickable) {
                        float phase = piece.rotateAnimator.getAnimatedFraction();
                        piece.rotateAnimator.setDuration(motion.ringMillis());
                        piece.rotateAnimator.setCurrentPlayTime(Math.round(phase * motion.ringMillis()));
                    }
                }
            }
        }
    }

    private void saveBoardLayout(int position, int sidePaddingDp) {
        boardVerticalPosition = position;
        boardSidePaddingDp = sidePaddingDp;
        sharedPreferences.edit().putInt(BOARD_POSITION_PREF, position)
                .putInt(BOARD_PADDING_PREF, sidePaddingDp).apply();
        resizeBoardToWindow();
    }

    private void resizeBoard(int size) {
        if (size <= 0 || size == boardSize) {
            return;
        }
        if (matchStarted) {
            settlePendingTurn();
        }
        boardSize = size;
        ludoBoard.setLayoutParams(new RelativeLayout.LayoutParams(size, size));
        blockSize = size / 15f;
        yardSpots.setBounds(0, 0, size, size);
        sizeOfBox = Math.round(blockSize * 0.15f);
        int bubbleSize = Math.round(blockSize * 1.3f);
        for (View bubble : new View[]{step1, step2, step3, step4, step5, step6}) {
            bubble.setLayoutParams(new RelativeLayout.LayoutParams(bubbleSize, bubbleSize));
        }
        if (animatorSets != null) {
            for (AnimatorSet animation : animatorSets) {
                animation.cancel();
            }
        }

        for (int i = 0; i < ROWS.length; i++) {
            x[i] = COLUMNS[i] * blockSize;
            y[i] = ROWS[i] * blockSize;
        }

        float total = size * 0.4f;
        // Use the same board-relative tray geometry as the iOS match stage.
        float unit = Math.min(displayMetrics.density, size / 416f);
        for (int id : new int[]{R.id.tleftdicebg, R.id.trightdicebg, R.id.bleftdicebg, R.id.brightdicebg}) {
            ConstraintLayout tray = findViewById(id);
            ConstraintLayout.LayoutParams layout = (ConstraintLayout.LayoutParams) tray.getLayoutParams();
            layout.width = Math.round(115 * unit);
            layout.height = Math.round(62 * unit);
            if (id == R.id.tleftdicebg || id == R.id.bleftdicebg) layout.setMarginStart(Math.round(17 * unit));
            else layout.setMarginEnd(Math.round(17 * unit));
            if (id == R.id.tleftdicebg || id == R.id.trightdicebg) layout.bottomMargin = Math.round(5 * unit) - dp(30);
            else layout.topMargin = Math.round(5 * unit);
            tray.getChildAt(0).getLayoutParams().width = Math.round(50 * unit);
            tray.getChildAt(0).getLayoutParams().height = Math.round(40 * unit);
            tray.requestLayout();
        }
        ConstraintLayout.LayoutParams face = (ConstraintLayout.LayoutParams) mainDiceImageView.getLayoutParams();
        face.width = Math.round(74 * unit);
        face.height = Math.round(85 * unit);
        face.bottomMargin = Math.round(5 * unit);
        mainDiceImageView.requestLayout();
        // Align the base of the 41dp pin (or the disc center) to the cell center.
        pivotX = dp(34) / 2f;
        pivotY = normalPiece ? dp(41) - dp(18) + dp(27) / 2f : dp(41) / 2f;
        pinScale = normalPiece ? 1.56f * blockSize / dp(41) : 0.745f * 1.15f * blockSize / dp(34);

        crownIndex1.getLayoutParams().height = (int) total;
        crownIndex1.getLayoutParams().width = (int) total;
        crownIndex2.getLayoutParams().height = (int) total;
        crownIndex2.getLayoutParams().width = (int) total;
        crownIndex3.getLayoutParams().height = (int) total;
        crownIndex3.getLayoutParams().width = (int) total;
        crownIndex4.getLayoutParams().height = (int) total;
        crownIndex4.getLayoutParams().width = (int) total;

        for (int id : new int[]{R.id.winnerindexnumber1, R.id.winnerindexnumber2,
                R.id.winnerindexnumber3, R.id.winnerindexnumber4}) {
            ConstraintLayout.LayoutParams rank = (ConstraintLayout.LayoutParams) findViewById(id).getLayoutParams();
            rank.width = Math.round(blockSize * .99f);
            rank.height = Math.round(blockSize * 1.34f);
            rank.topMargin = Math.round(blockSize * 1.57f);
        }
        p1exitbox.getLayoutParams().height = (int) (total * 0.985);
        p2exitbox.getLayoutParams().height = (int) (total * 0.985);
        p3exitbox.getLayoutParams().height = (int) (total * 0.985);
        p4exitbox.getLayoutParams().height = (int) (total * 0.985);
        p1exitbox.getLayoutParams().width = (int) (total * 0.985);
        p2exitbox.getLayoutParams().width = (int) (total * 0.985);
        p3exitbox.getLayoutParams().width = (int) (total * 0.985);
        p4exitbox.getLayoutParams().width = (int) (total * 0.985);

        for (TextView name : new TextView[]{playername1, playername2, playername3, playername4}) {
            name.getLayoutParams().width = (int) total;
            name.setTextSize(android.util.TypedValue.COMPLEX_UNIT_PX, blockSize * .655f);
            name.setShadowLayer(blockSize * .048f, 0, blockSize * .025f, 0xff000000);
        }
        if(gametype!=4) {
            playername1.getLayoutParams().height = (int) (total);
            playername1.setRotation(90);
            playername1.setGravity(Gravity.BOTTOM);
            playername1.setTextAlignment(View.TEXT_ALIGNMENT_CENTER);
            ((ConstraintLayout.LayoutParams)playername1.getLayoutParams()).topMargin = (int) (30 * displayMetrics.density);

            playername2.setRotation(180);
            ((ConstraintLayout.LayoutParams)playername2.getLayoutParams()).topMargin =  (int) (30 * displayMetrics.density);

            playername4.getLayoutParams().height = (int) (total);
            playername4.setRotation(-90);
            playername4.setGravity(Gravity.BOTTOM);
            playername4.setTextAlignment(View.TEXT_ALIGNMENT_CENTER);
        }


        float[][][] yards = {pos1, pos2, pos3, pos4};
        for (int corner = 0; corner < yards.length; corner++) {
            for (int slot = 0; slot < 4; slot++) {
                yards[corner][slot][0] = (2 + 9 * (corner % 2) + 2 * (slot % 2)) * blockSize - pivotX;
                yards[corner][slot][1] = (2 + 9 * (corner / 2) + 2 * (slot / 2)) * blockSize - pivotY;
            }
        }

        placePieces();
        if (currentPlayer != null && !gameOver) {
            currentPlayer.setActive();
        }
        completeBackground.requestLayout();
    }

    private void resizeBoardToWindow() {
        int width = completeBackground.getWidth() - completeBackground.getPaddingLeft()
                - completeBackground.getPaddingRight();
        int height = completeBackground.getHeight() - completeBackground.getPaddingTop()
                - completeBackground.getPaddingBottom();
        if (width > 0 && height > 0) {
            layoutBoard(width, height);
        }
    }

    private void layoutBoard(int width, int height) {
        // Leave room above for the dice and below for the dice panel and match menu.
        int topClearance = dp(98);
        int bottomClearance = dp(137);
        int framePadding = boardFrame.getPaddingTop() + boardFrame.getPaddingBottom();
        int size = BoardLayout.boardSize(width, height, dp(boardSidePaddingDp), dp(260),
                topClearance + bottomClearance + framePadding);
        resizeBoard(size);
        int topMargin = BoardLayout.topMargin(height, size + framePadding, topClearance,
                bottomClearance, boardVerticalPosition);
        ConstraintLayout.LayoutParams params =
                (ConstraintLayout.LayoutParams) boardFrame.getLayoutParams();
        if (params.verticalBias != 0f || params.topMargin != topMargin) {
            params.verticalBias = 0f;
            params.topMargin = topMargin;
            boardFrame.setLayoutParams(params);
        }
    }

    private int dp(int value) {
        return Math.round(value * displayMetrics.density);
    }

    void placePieces() {
        for (List<Piece> pieces : Arrays.asList(rp, gp, bp, yp)) {
            for (int i = 0; i < pieces.size(); i++) {
                Piece piece = pieces.get(i);
                float[][] yard;
                switch (piece.startPosition) {
                    case 39: yard = pos1; break;
                    case 0: yard = pos2; break;
                    case 26: yard = pos3; break;
                    default: yard = pos4; break;
                }
                piece.defX = yard[i][0];
                piece.defY = yard[i][1];
                piece.cancelFrame();
                piece.piece.animate().cancel();
                if (!piece.isAlive && !piece.isClickable) piece.piece.setElevation(0);
                if (normalPiece) {
                    // Keep the tip over the foot, bringing the head down by about .10 cell.
                    piece.pieceIcon.setPivotY(pivotY);
                    piece.pieceIcon.setScaleY(.95f);
                    piece.pieceIcon.setTranslationY(.058f * blockSize / pinScale);
                }
                piece.piece.setPivotX(pivotX);
                piece.piece.setPivotY(pivotY);
                float ringScale = TokenPose.RING_DIAMETER * blockSize / (dp(27) * pinScale);
                piece.readyToPick.setScaleX(ringScale);
                piece.readyToPick.setScaleY(ringScale);
                piece.pieceStandIcon.setScaleX(ringScale);
                piece.pieceStandIcon.setScaleY(ringScale);
                piece.applyPose(piece.isAlive ? squarePose(piece.currBlock)
                        : new TokenPose(piece.defX, piece.defY, pinScale));
                if (piece.isAlive) {
                    piece.updateElevation();
                }
            }
        }
        for (int square = 0; square < x.length; square++) {
            checkAdjustments(square);
        }
        for (String color : winnerColors) {
            if (gametype != 2 && gametype != 3) {
                for (Piece piece : getPiecesByColor(color)) {
                    if (piece.hasCompletedItsPurpose) {
                        checkPantaAdjustments(color, piece.currBlock);
                        break;
                    }
                }
            }
        }
    }

    void initializeAnimatorSets() {
        animatorSets = new AnimatorSet[6];

        for (int i = 0; i < animatorSets.length; i++) {
            View v = getStepBubble(i+1);
            animatorSets[i] = createAnimatorSet(v);
            animatorSets[i].addListener(new AnimatorListenerAdapter() {
                @Override
                public void onAnimationEnd(Animator animation) {
                    super.onAnimationEnd(animation);
                    v.setVisibility(View.INVISIBLE);
                }
            });
        }
    }

    void showStep(int viewIndex,String color, float x, float y) {
        if (animatorSets == null || animatorSets.length != 6) {
            initializeAnimatorSets();
        }

        View view = null;
        view = getStepBubble(viewIndex);

        if (view != null) {
            view.setBackground(getColorDrawable(color));
            view.setTranslationX(x-sizeOfBox);
            view.setTranslationY(y-sizeOfBox);

            AnimatorSet animatorSet = animatorSets[viewIndex - 1];
            animatorSet.cancel();
            view.setVisibility(View.VISIBLE);
            animatorSet.setDuration(motion.tokenMillis(300));
            animatorSet.start();
        }
    }

    private AnimatorSet createAnimatorSet(View view) {
        AnimatorSet animatorSet = new AnimatorSet();

        float initialScale = 0.5f;
        float finalScale = 1.0f;
        PropertyValuesHolder scaleX = PropertyValuesHolder.ofFloat(View.SCALE_X, initialScale, finalScale);
        PropertyValuesHolder scaleY = PropertyValuesHolder.ofFloat(View.SCALE_Y, initialScale, finalScale);
        ObjectAnimator scaleAnimator = ObjectAnimator.ofPropertyValuesHolder(view, scaleX, scaleY);

        ObjectAnimator alphaAnimator = ObjectAnimator.ofFloat(view, View.ALPHA, 1.0f, 0.0f);

        animatorSet.playTogether(scaleAnimator, alphaAnimator);

        return animatorSet;
    }

    Drawable getColorDrawable(String color)
    {
        switch (color)
        {
            case "red":
                return redCircle;
            case "green":
                return greenCircle;
            case "blue":
                return blueCircle;
            case "yellow":
                return yellowCircle;
        }
        return redCircle;
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) {
            GameWindow.hideSystemBars(getWindow());
        }
    }

    void moveToTopLeft()
    {
        ConstraintLayout.LayoutParams lps = (ConstraintLayout.LayoutParams) mainDiceImageView.getLayoutParams();
        lps.startToStart = ConstraintLayout.LayoutParams.UNSET;
        lps.setMarginStart(-((int)displayMetrics.density));
        lps.endToEnd = R.id.tleftdicebg;
        lps.bottomToBottom = R.id.tleftdicebg;
        mainDiceImageView.setLayoutParams(lps);
        ConstraintLayout.LayoutParams arrowLps = (ConstraintLayout.LayoutParams) hintArrow.getLayoutParams();
        arrowLps.endToStart = ConstraintLayout.LayoutParams.UNSET;
        arrowLps.startToEnd = R.id.tleftdicebg;
        arrowLps.topToTop = R.id.tleftdicebg;
        arrowLps.bottomToBottom = R.id.tleftdicebg;
        hintArrow.setRotation(0);
        hintArrow.setLayoutParams(arrowLps);
    }

    void moveToTopRight()
    {
        ConstraintLayout.LayoutParams lps = (ConstraintLayout.LayoutParams) mainDiceImageView.getLayoutParams();
        lps.startToStart = R.id.trightdicebg;
        lps.setMarginStart(-((int)(2*displayMetrics.density)));
        lps.endToEnd = ConstraintLayout.LayoutParams.UNSET;
        lps.bottomToBottom = R.id.trightdicebg;
        mainDiceImageView.setLayoutParams(lps);
        ConstraintLayout.LayoutParams arrowLps = (ConstraintLayout.LayoutParams) hintArrow.getLayoutParams();
        arrowLps.startToEnd = ConstraintLayout.LayoutParams.UNSET;
        arrowLps.endToStart = R.id.trightdicebg;
        arrowLps.topToTop = R.id.trightdicebg;
        arrowLps.bottomToBottom = R.id.trightdicebg;
        hintArrow.setRotation(180);
        hintArrow.setLayoutParams(arrowLps);
    }

    void moveToBottomRight()
    {
        ConstraintLayout.LayoutParams lps = (ConstraintLayout.LayoutParams) mainDiceImageView.getLayoutParams();
        lps.startToStart = R.id.brightdicebg;
        lps.setMarginStart(-((int)(2*displayMetrics.density)));
        lps.endToEnd = ConstraintLayout.LayoutParams.UNSET;
        lps.bottomToBottom = R.id.brightdicebg;
        mainDiceImageView.setLayoutParams(lps);
        ConstraintLayout.LayoutParams arrowLps = (ConstraintLayout.LayoutParams) hintArrow.getLayoutParams();
        arrowLps.startToEnd = ConstraintLayout.LayoutParams.UNSET;
        arrowLps.endToStart = R.id.brightdicebg;
        arrowLps.topToTop = R.id.brightdicebg;
        arrowLps.bottomToBottom = R.id.brightdicebg;
        hintArrow.setRotation(180);
        hintArrow.setLayoutParams(arrowLps);
    }

    void moveToBottomLeft()
    {
        ConstraintLayout.LayoutParams lps = (ConstraintLayout.LayoutParams) mainDiceImageView.getLayoutParams();
        lps.startToStart = ConstraintLayout.LayoutParams.UNSET;
        lps.setMarginStart(-((int)displayMetrics.density));
        lps.endToEnd = R.id.bleftdicebg;
        lps.bottomToBottom = R.id.bleftdicebg;
        mainDiceImageView.setLayoutParams(lps);
        ConstraintLayout.LayoutParams arrowLps = (ConstraintLayout.LayoutParams) hintArrow.getLayoutParams();
        arrowLps.endToStart = ConstraintLayout.LayoutParams.UNSET;
        arrowLps.startToEnd = R.id.bleftdicebg;
        arrowLps.topToTop = R.id.bleftdicebg;
        arrowLps.bottomToBottom = R.id.bleftdicebg;
        hintArrow.setRotation(0);
        hintArrow.setLayoutParams(arrowLps);
    }

    int[] getWinnerBlocks(int n)
    {
        switch (n)
        {
            case 0:
                return wBlocks52;
            case 11:
                return wBlocks58;
            case 24:
                return wBlocks64;
            case 37:
                return wBlocks70;
            default:
                return wBlocks52;
        }
    }

}
