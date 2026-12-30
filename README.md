# Compile Errors: The Night Camp

Book 09 of Compile Errors: Volume II. A calm pines-and-tents grid puzzle for iPhone and iPad, built with Godot 4.8.

## What it is

Each camp is an N x N forest grid with fixed pines. Every pine needs exactly one tent on a side-neighbor cell, every tent belongs to exactly one pine, no two tents may touch (including diagonally), and numbers beside each row and column count the tents in that line. Tap open ground to cycle it through tent, fern marker, open grass. Pines never move. Close the camp when every pine is paired, every tent stands alone and every count agrees.

- 90 campaign camps across six clearings of 15, on 4x4, 5x5, 6x6 and 7x7 boards.
- 366 seeded daily camps, one per calendar date including 29 February.
- 8 camp notes, all reachable through campaign progress.
- Par is the number of tents on the board; budget is par plus eight.
- Clear at par for CLEAR PITCH, within four extra taps for STEADY PITCH, otherwise LATE PITCH.
- Offline, English only, no ads, no accounts, no in-app purchases.

## Project layout

- `scripts/engine.gd` - pure rules and rating helpers.
- `scripts/main.gd` - custom-drawn Godot UI, save file, audio synthesis and navigation.
- `scripts/capture_shots.gd` - deterministic pointer-driven screenshot capture.
- `data/levels.json` - 90 campaign camps, 366 daily camps, 8 notes, 6 clearings.
- `tools/gen_levels.py` - deterministic generator using random valid tent layouts, unique pine-to-tent matching and row-combination DFS capped at two solutions.
- `tools/verify_levels.py` - independent exhaustive checker that does not import the generator.
- `tools/make_icon.py` - 1024x1024 opaque icon renderer.
- `tools/make_store_shots.py` - 8 iPhone and 6 iPad App Store frames.
- `tools/make_web_shots.py` - 12 JPEG gallery images for GitHub Pages.
- `tools/check_pages.py` - pages, assets, ASCII guard and export-preset validation.

## Reproduce

```powershell
$PY='C:\Users\xing\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\python\python.exe'
& $PY tools/gen_levels.py
& $PY tools/verify_levels.py
& $PY tools/make_icon.py
& $PY tools/make_store_shots.py
& $PY tools/make_web_shots.py
& $PY tools/make_contact_sheet.py
& $PY tools/check_pages.py
```

Godot checks:

```powershell
godot --headless --path . --script tests/test_rules.gd
godot --headless --path . --script tests/smoke_ui.gd
```

Screenshot capture uses `NC_SHOT_DIR` and `NC_SHOT_TAG`, at 360x640, 360x780 and 480x640.

## Shipping identity

- App Store name: Compile Errors: The Night Camp
- Bundle ID: com.lixing.compileerrorsthenightcamp
- SKU: thenightcamp-ios-001
- Price: USD 3.99
- Pages: https://lm203688.github.io/thenightcamp/
- Privacy: https://lm203688.github.io/thenightcamp/privacy.html
- Support: https://lm203688.github.io/thenightcamp/support.html
- Save file: user://the_night_camp_save.json
- Supply: all territories except China mainland

App Apple ID and submission state are recorded in RELEASE_STATUS.md once assigned.