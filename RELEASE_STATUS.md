# Release Status - Compile Errors: The Night Camp

## Current state

- Book 09 of Compile Errors: Volume II
- Version: 1.0
- Bundle: com.lixing.compileerrorsthenightcamp
- App Apple ID: 6853943938
- App Store Connect status: WAITING_FOR_REVIEW (submitted 2026-12-30T03:06:16.151Z)
- Version ID: 7104190c-19d0-4e69-a364-8d507122d041
- Build 1: 1796b414-fb88-4e0f-aa72-893e5aff66a2 (VALID, iOS 16.0 minimum)
- Review submission: 06c6d4cb-daa3-4c86-9d07-4bdba88d62ad
- Internal beta group: 75088ec7-187d-4039-8493-6ccbbfce81e3 (build 1 attached)
- App Store link (once approved): https://apps.apple.com/app/id6853943938
- GitHub repo: lm203688/thenightcamp, main, Pages root (commit a884043495a30fbb511a1d62aaf3db1f1a3c9b9a)
- Pages: https://lm203688.github.io/thenightcamp/

## Completed

- Rules engine for pines-and-tents: fixed pines, tent/fern/open cycle, adjacency pairing, diagonal no-touch, row and column tent counts, conflicts and pitch ratings.
- Deterministic 90-camp campaign and 366-date daily generator; independent verifier passes all 456 boards.
- Custom Godot UI: title, manual, ledger, game, camp notes, note detail, settings and daily screens.
- Rules test: 31,414 checks, 0 fails.
- UI smoke test: 490 checks, 0 fails, including all 90 camps solved by pointer taps.
- 14 captures at 360x640, 360x780 and 480x640 with pointer sanity pass; 8 iPhone and 6 iPad App Store frames; 1024x1024 icon; 12 web gallery images.
- GitHub Pages index, privacy and support pages all return HTTP 200; Pages build and nightcamp-ci run both succeeded.
- ASC record created; metadata, subtitle, keywords, promo text and 1,603-character description written; GAMES / GAMES_PUZZLE / GAMES_BOARD; 4+; USD 3.99; 174 of 175 territories with mainland China excluded; Data Not Collected privacy published.
- 14 screenshots uploaded and COMPLETE (8 iPhone 6.9-inch, 6 iPad 13-inch).
- Xcode 27 archive workflow succeeded; build 1 VALID and attached to version 1.0.
- Guideline 2.1 review notes (3,810 characters, seven-answer structure) and a 70.65-second 720x1280 silent walk-through attachment COMPLETE.
- Version 1.0 submitted and both submission and version read back WAITING_FOR_REVIEW.

## Next gates

1. Wait for App Review. If rejected, inspect review messages / Resolution Center and fix without replacing the version needlessly.
2. After READY_FOR_SALE, create the Windows local backup under C:\Users\xing\Desktop\应用\游戏\iOS游戏备份\TheNightCamp (zip plus extracted project, excluding .git, .godot, build caches and all secrets), update backup manifest and checksum files, and calibrate the postmortem with real ASC data.

## Constraints

- English only across UI, comments, metadata and pages.
- Zero cost, offline, no ads, no in-app purchases, no accounts.
- Xcode 27 / iOS 27 SDK for new builds; Godot 4.8; iOS 16.0 deployment target.