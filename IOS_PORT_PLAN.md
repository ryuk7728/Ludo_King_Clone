# iOS port plan for the base iPhone 17

## What the first build will do

Build a native portrait Ludo app for the **base iPhone 17**. The first playable milestone is two-player offline pass-and-play with Classic and **1 Token Out**. The first TestFlight candidate expands pass-and-play to three and four players, restores an interrupted match, and supports replay from the results screen. Use an original app name, board, tokens, icons, and sound. The Android branch supplies a reference for gameplay behavior.

Use iOS 26.0 as the proposed deployment floor, since the base iPhone 17 shipped with the iOS 26 generation. Build with a stable Xcode and iOS SDK that support both the selected simulator and the iOS version installed on the physical test device. Run the device acceptance checklist on the base iPhone 17 and record its exact iOS version. Run the suite on the minimum supported simulator runtime when available and on the current supported runtime used for release. [Apple Xcode support](https://developer.apple.com/support/xcode/)

The base iPhone 17 has a 6.3-inch display with Dynamic Island and ProMotion up to 120 Hz. Fit the board to the available safe area in points and let the OS manage display refresh. Verify touch targets, board legibility, interruptions, and animation on the physical device. [Apple iPhone 17 specifications](https://www.apple.com/iphone-17/specs/)

## Android reference

Use commit [`0af5191`](https://github.com/ryuk7728/Ludo_King_Clone/commit/0af51912508b7efc8eef7ccac559556d73426dfc) as the behavior baseline.

| Reference | What to carry into the iOS specification |
| --- | --- |
| [`MatchRules.java`](https://github.com/ryuk7728/Ludo_King_Clone/blob/0af51912508b7efc8eef7ccac559556d73426dfc/app/src/main/java/com/vinaykpro/ludoking/MatchRules.java) | A six releases a token from the yard. Reaching home requires the exact count. The eight marked track squares protect tokens. Own tokens and teammates are protected from capture. |
| [`HomeActivity.java`](https://github.com/ryuk7728/Ludo_King_Clone/blob/0af51912508b7efc8eef7ccac559556d73426dfc/app/src/main/java/com/vinaykpro/ludoking/HomeActivity.java) | Pass-and-play configures two, three, or four active players. Its setup passes the **1 Token Out** choice into the match. |
| [`MainActivity.java`](https://github.com/ryuk7728/Ludo_King_Clone/blob/0af51912508b7efc8eef7ccac559556d73426dfc/app/src/main/java/com/vinaykpro/ludoking/MainActivity.java) | Classic starts with four tokens in each yard. **1 Token Out** places one token per active player on their own start square with three still in the yard. Review turn order, no-move passes, extra rolls, captures, finish conditions, and match restoration here. |
| [`MatchRulesTest.java`](https://github.com/ryuk7728/Ludo_King_Clone/blob/0af51912508b7efc8eef7ccac559556d73426dfc/app/src/test/java/com/vinaykpro/ludoking/MatchRulesTest.java) and [`AndroidPortTest.java`](https://github.com/ryuk7728/Ludo_King_Clone/blob/0af51912508b7efc8eef7ccac559556d73426dfc/app/src/androidTest/java/com/vinaykpro/ludoking/AndroidPortTest.java) | Recreate the meaningful rule and interaction cases in Swift. Add coverage for iOS layout, interrupted play, relaunch, and the full path from setup into a **1 Token Out** match. |

Before implementation, write expected turn sequences for ambiguous cases. Include what happens when a six has no legal move, when a roll grants multiple reasons for an extra turn, when several pieces share a square, and when the first player finishes in a larger match. Verify these sequences against the reference before locking the iOS fixtures. Treat **1 Token Out** as a Classic starting option with the same win condition.

Quick, Team Up, and games against the computer can follow the first TestFlight candidate. Quick starts with two tokens out per active player in the Android reference and changes the finish condition. Team Up needs teammate protections and team results. Computer play needs a legal move selector and foreground scheduling. Give each mode its own acceptance tests before adding it to the app menu.

## Proposed project structure

| Component | Responsibility |
| --- | --- |
| `ios/Packages/LudoCore` | Swift package for board topology, rules, game state, and deterministic unit tests. It uses Swift value types and can be tested independently of the app. |
| `ios/LudoApp.xcodeproj` | SwiftUI app for home, setup, match, resume, and results. Use one app-level state owner and SwiftUI navigation and accessibility. |
| `LudoAppTests` | App integration tests for state persistence, settings, launch and resume, and game session lifecycle. |
| `LudoAppUITests` | XCUITest journeys through the app and layout checks on the base iPhone 17 simulator profile. |

Represent the shared track, each player's home lane, and the yard explicitly. Use stable player and token IDs so board rendering, selections, and saves refer to the same pieces. Keep board coordinates in one place so displaying a token and finding its tap target use the same mapping.

Pass explicit actions such as a roll or token selection to the engine. It returns the next state and any events the app needs to animate. Model whose turn it is, whether the engine is waiting for a roll or a token choice, and whether the match has ended. Give a completed action a stable turn or revision identifier so duplicate taps and stale animation callbacks cannot commit it twice. Use a system random generator for live dice and scripted dice for repeatable tests.

Persist a versioned snapshot locally after each committed action. Include the active player, setup, token positions, last roll, pending token choice, and result. Write snapshots atomically and validate them on load. On interruption during a move, render the settled board on resume. On interruption while a player is choosing a token, restore that choice with the same roll. If a snapshot is unreadable or uses an unsupported version, show a clear recovery state with a way to start a fresh match.

## Implementation order and exit checks

| Phase | Work | Exit check |
| --- | --- | --- |
| 1. Rules and test fixtures | Define the board and rule contract. Write Swift tests for both starting configurations and fixed sequences through a complete match. Implement transitions against those tests. | The Swift package passes the rule tests, including an exact win and a rejected illegal move. |
| 2. Two-player match | Build home, setup, the square board, turn indicator, dice button, legal token selection, and results. Render with SwiftUI and drive animations from engine events. | A simulator UI test starts each mode from home, makes a move, and reaches results with predictable dice. |
| 3. Player counts and resume | Add three and four players, replay, saved sessions, and recovery from interruption. Add platform accessibility and improve cramped layouts. | All six combinations of player count and starting mode pass. A background or relaunch test preserves a pending choice and commits the resulting move exactly once. |
| 4. Base iPhone 17 qualification | Run the simulator suite, build a signed candidate, and install it on the physical base iPhone 17. Complete the device checklist and fix regressions before broader distribution. | The exact candidate build passes the automated suite and the physical-device checklist. |
| 5. Additional modes | Implement Quick, Team Up, and computer play incrementally, with mode-specific rules and lifecycle checks. | Each mode finishes a scripted match, restores its state after interruption, and passes its regression suite. |

## Tests to write

### Engine tests with Swift Testing

| Area | Required cases |
| --- | --- |
| Match setup | Parameterize two, three, and four players across Classic and **1 Token Out**. Classic starts with four tokens in each active yard. **1 Token Out** starts with one token on each active player's own start square and three in each yard. Only active colors appear in the turn order. |
| Dice and turn order | Rolls from one through six, invalid roll rejection, yard exit on six, pass with zero legal moves, deterministic handling of a forced move and a genuine choice, extra turn rules, and turn order wrapping after the last active player. |
| Movement | Track wrap, start squares for all colors, private home entry, exact finish, overshoot rejection, and finished tokens staying fixed. |
| Captures | Capture on an eligible square, return the captured token to its yard, grant the defined extra roll, preserve tokens on safe squares, and preserve own tokens. Add teammate cases with Team Up. |
| Results | Finish a scripted match in both starting configurations. Check the result, prevent moves after a terminal result, and verify replay creates a new state. |
| Invariants | Run seeded legal match sequences. After every action, verify each token has one valid position, the active player is eligible, and every accepted move was legal. Log the seed and action history when a case fails. |

### App integration tests

- Round-trip a versioned save in each state that can be resumed, including a pending token choice and a finished game. Compare restored players, turn, legal moves, token positions, and outcome.
- Simulate a video animation or timer callback arriving after backgrounding, replay, or session replacement. Assert that one action produces one committed state change and a stale callback leaves the new session intact.
- Exercise recovery for missing, corrupted, and unsupported-version saves, plus a write failure that keeps the previous valid snapshot usable.
- Use an isolated storage location and controllable timing for each test. Put fixed dice and seeded launch fixtures in the test configuration. Verify an archived candidate uses the live dice generator.

### XCUITest on the base iPhone 17 simulator

- Launch a clean installation. Start Classic from home, roll, select a legal token, and verify that the active player and board update as expected.
- Start **1 Token Out** through the visible setup controls. Assert each active player has exactly one token on their own starting square before the first roll. Exercise two, three, and four players and verify the first legal move.
- Play scripted matches to results, open replay, and verify that the new match starts from the selected configuration. Check that accidentally leaving a match offers a way to resume it.
- Background and foreground during a roll and while selecting a piece. Terminate and relaunch from a pending choice. Verify the restored player, dice value, and legal pieces, then complete the restored turn exactly once.
- Tap rapidly on the dice and on overlapping tokens. Check that only legal choices are accepted and that there is an accessible way to select each legal piece. An accessible list of legal moves can supplement taps on small board cells.
- Check that the board stays square within the safe area, with reachable dice and game controls. Exercise standard and large text sizes, Reduce Motion, and accessibility labels that distinguish player, token, dice, and turn. Use stable accessibility identifiers and condition-based waits so UI tests can run reliably in CI.

## Physical base iPhone 17 checklist

Record the model, iOS version, app build number, and result for each check. Run these on the signed candidate delivered through Xcode or TestFlight.

| Check | Pass condition |
| --- | --- |
| Install and launch | A fresh install opens the home screen. Relaunch preserves saved state. When an earlier candidate exists, upgrading over it preserves a compatible saved match. |
| Offline play | With Airplane Mode enabled and Wi-Fi off, complete one Classic match and one **1 Token Out** match. Start an additional three- or four-player match and verify the turn and token layout. |
| Board and touch | The board remains square and clear of Dynamic Island and the home indicator. Dice, back, resume, and replay controls remain usable. Aim for 44-point primary touch targets and verify overlapping tokens can be selected. |
| Interruptions and relaunch | For both starting modes, lock and unlock the phone, switch apps, and force-quit and relaunch with a saved match. Verify a pending choice resumes with the same roll and a committed move appears once. |
| Accessibility | Use VoiceOver, larger text, and Reduce Motion. Verify the current player and dice result are understandable and that a player can make a legal move and reach the results screen. |
| Sustained play | Play through several rounds and replay. Check for input loss, stuck animations, misplaced tokens, crashes, and distracting slowdowns with Low Power Mode on and off. Use Instruments on the device if performance problems appear. |

## Build and distribution

Use the Linux workspace for planning and, once a Swift toolchain is available, platform-independent engine tests. Use macOS with Xcode for the app build, simulator tests, physical device install, and signing. Set up a macOS CI job with a pinned Xcode and simulator runtime. At job startup, use `xcrun simctl list devices available` to resolve the **iPhone 17** simulator for that runtime. Capture test results as `.xcresult` bundles with the Xcode version, runtime, and source commit.

Example verification commands for the proposed project after it exists

```sh
swift test --package-path ios/Packages/LudoCore
xcrun simctl list devices available
xcodebuild test \
  -project ios/LudoApp.xcodeproj \
  -scheme LudoApp \
  -destination "platform=iOS Simulator,id=$IPHONE_17_SIMULATOR_UDID" \
  -resultBundlePath "$IOS_TEST_RESULT_PATH"
```

Install the first signed build on the physical phone through Xcode, or send an invitation-only TestFlight build to the intended tester. TestFlight requires an Apple Developer Program team, an App Store Connect app record, and a registered bundle identifier. External testers may require TestFlight App Review. Tag the verified source commit and record the matching TestFlight build number after the device checks pass. [Apple TestFlight](https://developer.apple.com/testflight/)

The port is ready for the base iPhone 17 when the core and app tests pass, the release candidate passes the simulator and physical-device checks, and both offline modes can be started, completed, and resumed on that phone.
