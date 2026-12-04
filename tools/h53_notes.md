
## H53 — Keep/Mill/Homes Works Labels + C-294 Upgrade Events
**Date:** 2026-11-30
**Row:** TTN#15 HUB → H53: Wire keep_works, mill_works, homes_works (C-294) labels and upgrade events.

### What changed
- **app.js / WORKS_LABELS**: Extended from 9 entries to 12 — added keep_works ("Keep Works"),
  mill_works ("Mill Works"), homes_works ("Homes Works"). These are the 3 remaining district
  works families from C-294, now wired into the game snapshot by S215.
- **app.js / FEATURE_LABELS**: Extended from 32 entries to 44 — added 12 new feature labels:
  record_room, treasury, hall_garden, court_bench (keep_works);
  millrace, grain_loft, mill_pond, bakehouse (mill_works);
  kitchen_gardens, chimneys, drains, shutters (homes_works).
- **app.js / LORE_FROZEN**: Added C-294 upgrade events data to works_upgrade_events —
  3 families × 4 features = 12 features, each with to_2 and to_3 containing {crier, plaque}.
  Total works families in LORE_FROZEN now: 12 (wall + 7 original + church + tavern + keep + mill + homes).
  LORE_SRC_SHA updated from "h52_works_upgrade_events" to "h53_keep_mill_homes_works_c294".
- **app.js / H52 comment**: Updated data source reference to include C-294.

### Design
S215 wired the last 3 works families (keep_works, mill_works, homes_works from C-294) into
both readers (town_tiers.gd changes() and snapshot_pub.gd _tier_rows()). The hub now needs
the matching labels and LORE_FROZEN fallback data. No structural code changes — the H52
rendering logic handles all 12 families generically via WORKS_LABELS lookup. The only changes
are adding entries to the two label dicts and extending LORE_FROZEN data.

### Security
- No new rendering code. Labels are page-owned string literals (never from snapshot).
- LORE_FROZEN data follows same shape (crier/plaque per to_2/to_3 per feature per family).
  All values reach DOM through existing el() + cleanName() path (line 826, 830, etc.).
- innerHTML count unchanged at 2 page-owned sites (:258, :304).
- CSP meta unchanged.
- node --check: PASS.
- No new .src, .href, .style assignments. No new innerHTML.

### Delta (app.js +4 lines code + ~3.5KB LORE_FROZEN data, NOTES.md +this entry)
