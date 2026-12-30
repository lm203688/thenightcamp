# Compile Errors: The Night Camp - Game Design Document

## 1. Position

Book 09 of Compile Errors: Volume II. A calm, deterministic pines-and-tents logic puzzle (Tents family) for iPhone and iPad. Premium at USD 3.99, English only, fully offline, no ads, no in-app purchases, no accounts. Supply excludes China mainland.

## 2. Core rules

- Board: N x N forest grid, N in {4, 5, 6, 7}.
- Fixed pines sit on a set of cells. They never move and cannot be tapped.
- Every pine must be side-adjacent (orthogonal) to exactly one tent.
- Every tent must be side-adjacent to exactly one pine. Side-neighbors only, never a corner.
- No two tents may touch, including diagonally.
- Row and column clues give the exact number of tents in each row and column. Pines, fern markers and open cells do not count.
- Each open cell cycles on tap: open grass -> tent -> fern marker -> open grass.
- A fern marker is only a user note for ruled-out ground; it is ignored by the solved test.
- Solved when every pine has exactly one adjacent tent, every tent has exactly one adjacent pine, no two tents touch, and every row and column count matches.

## 3. Par, budget and ratings

- Par is the number of tents in the solution: pitching each tent correctly takes one tap and needs no markers.
- Budget is par + 8.
- CLEAR PITCH: turns <= par.
- STEADY PITCH: turns <= par + 4.
- LATE PITCH: turns <= budget.
- Budget exhaustion before solving sets a PITCH SPENT overlay. UNDO restores the previous board and turn count; RESTART resets every open cell to grass with pines fixed and turns to zero.

## 4. Content structure

Six clearings, 15 camps each, 90 total:

| Clearing | Name | Grid sizes | Tents | Note filed at opener |
| --- | --- | --- | --- | --- |
| I | The Kindling | 4x4 | 2-3 | The First Tent |
| II | The Pine Row | 4-5 | 3-4 | The Only Neighbor |
| III | The Lantern Path | 5x5 | 3-4 | The Row Count |
| IV | The River Bank | 5-6 | 4-5 | The Diagonal Rule |
| V | The High Ridge | 6x6 | 5-6 | The High Ridge |
| VI | The Night Camp | 6-7 | 6-7 | The Night Camp |

Camps 7 and 14 in Clearing I additionally file The Return Trail and The Evening Fire. All eight camp notes are reachable inside the campaign.

## 5. Daily camp

- 366 keys MM-DD covering the full leap-year calendar, including 02-29.
- Sizes, pines, tent layouts and par are generated deterministically from seed 20261231.
- Stored result keyed by full local date YYYY-MM-DD. No streak and no timer.

## 6. Generation and verification

- Generator samples a valid tent layout with no orthogonal or diagonal adjacency, then assigns each tent to one of its adjacent pines while giving every pine exactly one tent, derives row and column counts, and accepts only pairs with exactly one solution under a row-mask DFS capped at two solutions.
- Independent verifier re-checks all rules without importing the generator: it enumerates row tent masks, rejects adjacent tents within and between rows, checks column counts, diagonal separation, pine/tent side pairing, clues, par/budget, date coverage and note reachability.
- Verified result: 90 campaign + 366 daily unique, 456 total. Par histogram {2: 4, 3: 146, 4: 150, 5: 134, 6: 19, 7: 3}; size histogram {4: 141, 5: 153, 6: 155, 7: 7}.
- Note reachability check: Clearing I opener first, Clearing II opener pair, Clearing III opener line, Clearing IV opener diag, Clearing V opener ridge, Clearing VI opener crown, Clearing I camp 8 (slot 7) return, Clearing I camp 15 (slot 14) evening.

## 7. Interface and visual language

- Deep pine night background, mint layered pines, amber canvas tents with a teal pennant, crossed-sprig fern markers, warm lantern gold highlights.
- Row and column counts show current / target on all four sides; over-target cells turn red, matched counts turn gold.
- Conflicting tents also show a red outline and cross, so state is never carried by colour alone.
- Screens: title, how to play, camp ledger, game, camp notes, note detail, settings.
- All drawing is custom Godot 2D canvas code. Tones are synthesized at runtime.
- Layout reflows across 360x640, 360x780 and 480x640 capture sizes; portrait and tablet friendly.

## 8. Save data

Single local JSON at user://the_night_camp_save.json with solved, ratings, daily, seen, settings.sound and current. Settings erase requires a second confirming tap within three seconds. No network, analytics or third-party SDK.

## 9. Fictional framing

All clearings, camps, pines, tents, notes and rules are original puzzle fiction. Nothing is advice about camping, forestry, navigation, outdoors survival or safety.