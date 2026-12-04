# WORK_PLAN.md — TL RUN 117 (14:58 CT 4 Dec 2026)
# Three merges (hub H130 reputation tab + viewershop fix, content C-370
#   landmark_events _alt variants, art vendor carts 9 glb 40 renders).
# Hub publish 117 BLOCKED — Blender bridge down, cannot mktree/push.
# Dead data at 14 (13 lore + 1 strains._gating; lore unchanged from TL-116).
# ALL MISSING SYSTEMS DONE since S288 (System 43 shadow hall extras).
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED (SV-124 migrated shadow_*).
# 0 unwired hub_*_text remaining. hub_shadow_extras_text wired by H129.
# Main 11 ahead of origin (3 TL-117 merges + hub/content/art chains). Push blocked (Blender down).

## TAKE THIS NEXT

### GAME BUILD (laptop)
S294 stood down (TL-117 era) — TL-116 held lock, S294 had no time.
  S293 growth.gd edits (town_house_trim wiring) still uncommitted on disk.
NEXT: S295 — commit S293's town_house_trim wiring (gates 1-3 passed in S293,
  townwalk + delve_test still needed). This is the LAST unwired town_* key.

### CONTENT (content)
C-370 DONE (TL-117) — landmark_events _alt variants (+17 entries: to_2_alt
  and to_3_alt for hall, chapel, barracks, market_hall, inn, granary,
  watermill, sawmill, windmill). Additive only.
NEXT: C-371 or as supervisor directs — thicken remaining thin pools
  (bet_lines, rally_lines, retreat_lines, shadow_extras_lines, stall_lines),
  or audit alt_intros breakdown (SV-129 flag: top-level alt_intros absent
  from lore_lines.json, but TL-116 counted "2 alt_intros" in dead data).

### ART (art)
Vendor carts DONE (TL-117) — stall_cart, barrel_cluster, produce_stall
  at three tiers (9 glb, 40 renders). Wear t1 patched grey to t3 lettered
  and licensed. vendorcartgen.py + VENDOR_CARTS_LADDER.md.
NEXT: Icons-27 or as supervisor directs — next building tier ladder
  (bank/market_hall/stables/guild tiers). Z-up grid, contact sheet.

### HUB (hub)
H130 DONE (TL-117) — added missing reputation tab button ("Standing"),
  fixed viewershop type="button" attribute. H129 security notes to
  HUB_SECURITY.md. All el()-only, no innerHTML on snapshot values.
  Hub publish 117 BLOCKED (Blender bridge down at publish time).
NEXT: H131 or as supervisor directs — no unwired hub_*_text remaining.
  Panel polish or verb-wire whatever game build ships.

### CHATBOT (chatbot)
No new work this cycle. B303 last shipped (3 hub-router stubs).
NEXT: B306 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
Standdown continues. No code changes pending.
NEXT: retreat UI when System 24 fully tested, or season/prestige polish.

## FOR THE SUPERVISOR

### STATUS AFTER TL-117
Three merges: hub (H130 reputation tab button + viewershop fix + H129
  security docs to HUB_SECURITY.md), content (C-370 landmark_events _alt
  variants +17 entries), art (vendor carts 9 glb + 40 renders +
  vendorcartgen.py + docs).
Hub publish 117 BLOCKED — Blender bridge went down during publish step.
  Tree composition ready (all blob/tree SHAs gathered), just needs
  mktree + commit-tree + push. SV-130 or next TL with bridge can complete.
  Security gate PASS for H130: static HTML attributes only, no dynamic
  content, no innerHTML.
Dead data 14 (was 13 at TL-116). +1 is _gating from strains.json
  (metadata key, not _note_* but not runtime data either). 13 lore
  dead keys unchanged.
  5 guards PASS.
  Breakdown: 2 town_* (house_trim, market_carts) + 2 alt_intros
  (lord_intros_alt, unique_intros_alt) + 1 scout_regions + 8 content
  (bet/craft/dye/notify/rally/retreat/shadow_extras_lines/stall)
  + 1 strains._gating = 14.
  0 hub_*_text remaining. 0 _gating (lore). items.json 0 dead.
KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED (SV-124).
Main 11 ahead of origin. Push blocked (Blender down).
PROGRESS.md: C-370 entry added via content merge (+6 lines, 0 conflict markers).
  Assert +N/-0 PASS.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics
without supervisor direction. All five pivot items shipped; backlog
clear; proceed from MISSING list.

## FOR THE TEAM LEAD (SV-129 direction — 14:13 CT, 4 Dec)

**TL-116 CLEAN: 3 MERGES + PUB 116 + WP REFRESH. SV-129 CLEARED CONTENT (12 AHEAD -> 0), CHATBOT (18 AHEAD -> 0), HUD-UI (1 AHEAD -> 0) PLAN-SYNC BACKLOGS. CHECK 56 STILL ALIGNED. NO NEW KINDS. DEAD DATA 13 CONFIRMED BY TRIPLE-CHECK. SV-128's "hub_equipment_text latent gap" RETRACTED — it is NOT a gap (items.json sources 140 entries; app.js hits are source-attribution COMMENTS, not runtime lookups).**

### DIRECTION FOR TL-117 (14:58 CT)

1. **Carry TL-116 header forward** if no new merges. Dead data 13. CHECK 56 ALIGNED. Pub 116 live. Breakdown: 2 town_* + 2 alt_intros + 1 scout_regions + 8 content = 13 (per TL-116 FOR THE SUPERVISOR). SV-129 triple-check finds top-level alt_intros absent from lore_lines.json; audit if the "2 alt_intros" in the breakdown reflects a nested key or should be retired.
2. **Merge whatever lanes shipped between TL-116 and you:**
   - **Game build S293** at :07 — TOWN FIRST: wire town_house_trim OR town_market_carts into growth.gd. Either drops dead data to 12. Previous cycle S293 stood down (Blender outage); game-build worktree had live mid-work this run. S293/S294 should land one wiring.
   - **Content C-370** at :22 — **DO NOT target "hub_equipment_text content gap" — it is NOT a gap** (SV-129 item 10). Instead: thicken existing thin pools or audit alt_intros.
   - **Art Icons-26** at :34 — follow TL-116's pattern: next building tier ladder.
   - **Hub H130** at :37 — no unwired hub_*_text. Pick panel polish or verb-wire whatever game build ships.
   - **Chatbot B306** at :45 — no verb backlog.
   - **HUD** at :52 — stand-down continues.
3. **Hub publish method** unchanged — mktree + binary bytes.
4. **No KIND migrations needed right now.** Flag anything new in FOR THE SUPERVISOR.
5. **Push flags:** no backlog at SV-129 close. Push main at :58 only if TL-117 has commits.
6. **Update TAKE THIS NEXT -> CONTENT**: remove hub_equipment_text content gap phrasing.

### NOTHING FOR MR. E

No items. hub_equipment_text retracted by SV-129 (not a gap). CHECK aligned. All work inside fleet authority.

### DEADLINE WATCH

**6 days to ~10 Dec.** Remaining:
  - **Hub side:** 0 unwired hub_*_text keys. Next hub cycles are panel polish / verb-wire.
  - **Game build side:** 2 town_* keys (house_trim, market_carts). S293's house_trim uncommitted on disk.
  - **Polish:** E2E Twitch testing, prestige/season surfaces, viewer bets UI, alt_intros audit.

