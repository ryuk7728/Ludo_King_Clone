# How we chose the dice touch area for Ludo 290

The default adds **20 dp on Android or 20 pt on iPhone** on the side of the active die facing the player. Its visible size stays the same. Open **Menu → Board & motion → Dice touch area** to adjust it in steps of four. The slider goes from 0 to 48. The available space near the screen edge and menu caps the extension. Reset restores 20.

Try **16** if nearby taps trigger a roll, or **24** if your thumb still lands just outside. At 48, the extra gain over 20 was only 1.44 percentage points in the simulation and unintended rolls more than doubled.

## Synthetic tap study

Two independent runs covered 2,000,000 simulated touches in total. Each run used 400,000 intended rolls, 400,000 nearby touches where a roll was unwanted, and 200,000 intended token selections. The samples represent assumptions about play. No player data was collected. Rates describe the simulated inputs only.

For dice, the model varied phone widths from 320 to 480 logical units, four portrait aspect ratios, board padding, vertical placement and four seats. Coordinates were reflected so that the direction toward the player's hand was consistent at each seat. Intended rolls mixed face taps (47%), broad thumb taps (25%), edge approaches (20%) and tray pin taps (8%). Nearby touches were evenly split between the outer space, arrow side and board. The model approximates the shared geometry. Actual safe areas and rounding can vary by device.

We compared 13 extensions and eight lateral adjustments while keeping at least the existing iPhone width where space permitted. We scored each option by subtracting half the nearby activation rate from the intended roll rate. This weights a deliberate dice tap twice as heavily as a nearby touch. Both seeds ranked +20 highest with no further widening. Choosing equal weights would favor +16.

| Extra reach | Intended rolls accepted | Nearby controls triggering a roll |
| ---: | ---: | ---: |
| 0 | 87.24% | 4.44% |
| 8 | 93.09% | 4.64% |
| 12 | 95.01% | 4.71% |
| 16 | 96.41% | 4.75% |
| **20** | **97.37%** | **5.86%** |
| 24 | 98.01% | 7.41% |
| 32 | 98.60% | 10.27% |
| 48 | 98.81% | 15.32% |

The table shows the second seed (291). Zero corresponds approximately to the earlier iPhone hit area. A simple rectangle the size of the visible tray accepted 80.03% of intended taps in the same run. Neither number is a measured baseline on Android.

## Choosing between overlapping pins

We tested eight arrangements with 25,000 aims per layout per seed. They included adjacent rows, columns, a diagonal, a corner, groups of two through four and two pairs above each other. We varied aim between the head, body and base, with three levels of touch scatter. Seven head-versus-base preferences were compared. Both runs favored adding 0.08 square-cell units of squared distance to the base score. The closest legal pin wins within the cutoff. Disc tokens use their centers.

| Layout | Last overlapping box wins | Closest pin with head preference |
| --- | ---: | ---: |
| Two on the same square | 53.46% | 89.37% |
| One directly above the other | 89.34% | 96.12% |
| All eight arrangements | 67.50% | 90.66% |

These are correct-choice rates from the second seed. The box rule models a simple overlapping target and does not reproduce either operating system's complete touch handling. The simulation holds token positions fixed across methods. It doesn't measure the separate visual benefit of fanning out selectable pins.

Run `python3 simulate.py` with NumPy installed to reproduce the study. The code uses fixed seeds 290 and 291.
