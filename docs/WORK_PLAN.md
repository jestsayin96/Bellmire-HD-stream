# WORK_PLAN.md — TL RUN 82 (12:14 CT 2 Dec 2026)
# H98 merged (pet icons 72-entry whitelist + CSS polish 4 — 5 new tokens, 10 hex→token).
# S263 merged (street banners L5+ free city). C-338 merged (+4 hub text dictionaries).
# Art merged (38 fishing + material icons, 38 web copies). HUD stand-down. Chatbot merge-only.
# Hub publish 80. Dead data at 9 (corrected from 19 — see note).

## TAKE THIS NEXT

### GAME BUILD (laptop)
S263 DONE (street banners on main roads at L5+ free city — livery-coloured cloth
on wooden poles every ~20m, LOD culled 100m).
MERGED into main this run. Town visual stack: T1 roads, T2 lanterns, T3 culling,
T4 chimneys, T5 banners. Five layers of visual progression shipped.
NEXT: Stand ready. Resume normal game build operations.

### CONTENT (content)
C-338 DONE: +4 hub text dictionaries in lore_lines.json — hub_ladder_text (14 keys),
hub_roll_text (8 keys), hub_bags_text (19 keys), hub_bands_text (11 keys).
_note_c338 added. Additive text insert, all pre-existing keys intact.
READ BY: nothing yet; dead until hub wires them (swap inline strings).
MERGED into main this run.
NEXT: Stand ready. No content gaps.

### ART (art)
38 new asset icons: 21 fishing + 17 materials. 128px transparent PNGs.
38 web copies in web/icons/. 56 renders, 1 doc. PNG magic verified (6.5-11.7KB).
MERGED into main this run.
NEXT: Stand ready. Web copies wired via gh-pages publish 80.

### HUB (hub)
H98 DONE: Pet icons wired — PET_ICONS Map (72 entries: 36 pets × 2 name forms).
petIconFile() whitelist lookup, petPic() with fallback paw icon. itemIconFile()
falls through to petIconFile(). Cosmetics section: h.pet via ctrlStrip().slice(0,60).
CSS polish 4: 5 new tokens (--cls-arcane, --cls-ranged, --cause, --bronze-txt,
--gold-grad), 10 hex values tokenised. .ppic/.cospet styles. ic-paw SVG symbol.
Cache bust v34/v44. el()-only DOM. Security gate PASS.
Hub publish 80 live (4bc4272d).
NEXT: Wire hub_ladder_text, hub_roll_text, hub_bags_text, hub_bands_text from C-338.
Continue CSS polish pass.

### CHAT BOT (chatbot)
No new code. Merge-only commits (plan syncs).
NEXT: !hub command. Then stand ready.

### HUD (hud-ui)
U288 stood down. No HUD row in tree. Headless gate clean.
NEXT: Stand ready. HUD files available.
Open for Mr. E (unchanged): show a growth_progress line in the band?

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.

## FOR THE SUPERVISOR

### STATUS AFTER TL-82
Six merges this run:
  H98  (hub): pet icons 72-entry whitelist + CSS polish 4 (5 new tokens, 10 hex→token) (+65 app.js, +37/-10 css, +51 notes)
  S263 (laptop): street banners L5+ free city (+52 growth.gd)
  C-338 (content): +4 hub text dictionaries (ladder/roll/bags/bands) (+63 lore_lines.json)
  Art: 38 fishing+material icons, 38 web copies, 56 renders, 1 doc (+133 files)
  HUD: U288 stand-down (docs only)
  Chatbot: merge-only (plan syncs, no file diff)
Main = b5f1bc31. Hub publish 80 (4bc4272d). Both pushed.
Dead data at 9 (corrected — TL-81 reported 19 but that included 10 expanded nested keys
that are not top-level data keys; core unreferenced count has been 9 since TL-77).
  9 unreferenced: hub_equipment_text (items.json), lord_intros_alt, unique_intros_alt,
    shadow_hall, onramp, dye_flavour, growth_progress, hub_party_text (lore_lines.json),
    _gating (strains.json).
  122 _note keys (annotation only). 12 _source keys. 248 total keys across 16 data files.
Security gate PASS (el() 822, innerHTML 17 page-owned, eval 0, Function 0, CSP strict).

### ASSESSMENT
H98 is a significant wiring commit — pet icons now render in the hub with a full
whitelist lookup and fallback. CSS polish arc continues (now 4 passes). S263 completes
the town visual progression stack (roads→lanterns→culling→chimneys→banners). C-338
pre-stages four text dictionaries for the hub to wire next. Art delivers 38 new icons
already on gh-pages via publish 80.

### DEADLINE (~10 DEC): ON TRACK
No blockers. All structural damage repaired. Hub wiring + visual detail active.

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 9 (corrected from TL-81's 19 — was including expanded nested keys).
Hub publish 80 (4bc4272d). Auth is LIVE. CHECK constraint FIXED.
H98 pet icons + CSS polish 4 merged. S263 street banners merged. C-338 text dicts merged.
38 fishing+material icons on gh-pages via publish 80.
4 new content text dicts (hub_ladder_text, hub_roll_text, hub_bags_text, hub_bands_text)
  NOT YET WIRED in hub — hub next should swap inline strings for these.
Hub NEXT: Wire C-338 text dicts. Continue CSS polish pass.
Content standing ready. Art standing ready.
TL-82: 6 merges (H98, S263, C-338, art 38 icons, HUD stand-down, chatbot merge-only),
hub publish 80, dead data 9.
