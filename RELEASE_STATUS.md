# Release Status - Compile Errors: The Night Camp

## Current state

- Book 09 of Compile Errors: Volume II
- Version: 1.0 (local development complete; not yet published)
- Bundle: com.lixing.compileerrorsthenightcamp
- App Apple ID: not yet assigned
- App Store Connect status: not yet submitted
- App Store link (once approved): not yet assigned
- GitHub repo: not yet created (planned lm203688/thenightcamp, main, Pages root)
- Planned Pages: https://lm203688.github.io/thenightcamp/

## Completed locally

- Rules engine rewritten for pines-and-tents: fixed pines, tent/fern/open cycle, adjacency pairing, diagonal no-touch, row and column tent counts, conflicts and pitch ratings.
- Deterministic 90-camp campaign and 366-date daily generator.
- Independent exhaustive unique-solution verifier passes all 456 boards.
- Custom Godot UI, title, manual, ledger, game, notes, note detail, settings and daily screens.
- Rules test: 31,414 checks, 0 fails.
- UI smoke test: 490 checks, 0 fails, including all 90 camps solved by pointer taps.
- 14 captures at 360x640, 360x780 and 480x640 with pointer sanity pass.
- 8 iPhone (1320x2868) and 6 iPad (2064x2752) App Store frames.
- 1024x1024 opaque icon and 12 web gallery images.
- index.html, privacy.html, support.html, contact sheet and metadata draft.

## Next gates

1. Run tools/check_pages.py and CI checks.
2. Create GitHub repo lm203688/thenightcamp, push main, enable Pages and verify all three URLs return 200.
3. Create App Store Connect record, metadata, $3.99 price, 175-territory availability excluding China mainland, 4+ age rating and Data Not Collected privacy label.
4. Run Xcode 27 / iOS 27 archive workflow, attach build 1 to version 1.0.
5. Create Internal TestFlight group with build 1 and invite the account holder.
6. Record a Guideline 2.1 review walk-through and attach it to review notes.
7. Submit version 1.0 for App Review and verify read-only status.

## Constraints

- English only across UI, comments, metadata and pages.
- Zero cost, offline, no ads, no in-app purchases, no accounts.
- Xcode 27 / iOS 27 SDK for new builds; Godot 4.8; iOS 16.0 deployment target.
- ASC write actions only after re-reading the release skill references.
- After READY_FOR_SALE, create the Windows local backup under the iOS game backup directory in the TheNightCamp folder and calibrate the postmortem with real ASC data.