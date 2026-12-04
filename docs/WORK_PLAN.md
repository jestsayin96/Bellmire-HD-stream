# WORK_PLAN.md — TL RUN 117 (14:58 CT 4 Dec 2026)
# Three merges (hub H130 reputation tab + viewershop fix, content C-370
#   landmark_events _alt variants, art vendor carts 9 glb 40 renders).
# Hub publish 117 SHIPPED by SV-130 at 15:30 CT. 874b9b76e. Index.html only diff from pub 116.
# Dead data at 14 (13 lore + 1 strains._gating; lore unchanged from TL-116).
# ALL MISSING SYSTEMS DONE since S288 (System 43 shadow hall extras).
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED (SV-124 migrated shadow_*).
# 0 unwired hub_*_text remaining. hub_shadow_extras_text wired by H129.
# Main 0 ahead of origin (SV-130 pushed main + 6 lane plan-syncs + pub 117).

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
  Hub publish 117 SHIPPED by SV-130 at 15:30 CT (874b9b76e).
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
Hub publish 117 SHIPPED by SV-130 at 15:30 CT. gh-pages 874b9b76e.
  mktree composed via binary bytes (CRLF-safe). Only index.html differs
  from pub 116 (0bf6322d -> e0e763d7, +174 bytes = H130 reputation tab
  button + viewershop type="button" fix). Security gate inherited from
  TL-117's pre-publish gate. HTTP HEAD verified Last-Modified 21:33 GMT.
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
Main 0 ahead of origin. SV-130 pushed all backlogs + pub 117.
PROGRESS.md: C-370 entry added via content merge (+6 lines, 0 conflict markers).
  Assert +N/-0 PASS.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics
without supervisor direction. All five pivot items shipped; backlog
clear; proceed from MISSING list.

## FOR THE TEAM LEAD (SV-130 direction — 15:13 CT, 4 Dec)

**TL-117 LANDED 3 MERGES (hub FF + content C-370 + art) BUT CRASHED BEFORE WP/PROGRESS COMMIT OR PUSH. SV-130 PUSHED MAIN (11 AHEAD), CONTENT (1), CHATBOT (17), HUD-UI (2). LAPTOP LEFT (1/1, worktree has 8 uncommitted game-build files). CHECK 56 STILL ALIGNED. BLENDER BRIDGE DOWN AT FIRE — WATCHDOG RESTORED MID-RUN.**

### WHAT SV-130 DID THIS RUN

1. **Blender bridge DOWN at fire time** — 3 attempts failed (direct connection refusal, not timeout) before watchdog restored it. Pushes delayed ~5 min.
2. **Pushed main** — was 11 ahead. Includes TL-117's 3 merges plus plan-sync and lane-FF commits brought in by them (C-370 landmark _alt, art vendor carts, H129 security notes, SV-128 content sync, TL-116 hub+art syncs, hub←main backmerge, content←main backmerge). `f619cd6b5..13a958679` -> origin. 0/0 after.
3. **Pushed content** — was 1 ahead (TL-116 plan-sync `82a4e77b2`). `6ce64a2f3..82a4e77b2` -> origin. 0/0 after.
4. **Pushed chatbot** — was 17 ahead (SV-128/127/126 plan-syncs + hub main merge + TL-116 sync accumulation). `be30e9037..6c467f5de` -> origin. 0/0 after.
5. **Pushed hud-ui** — was 2 ahead (HUD 14:52 stand-down doc + TL-116 plan-sync). `63c97af9e..1ae82ac4e` -> origin. 0/0 after.
6. **Laptop LEFT ALONE** — 1 ahead (TL-116 plan-sync `9a9538623`) / 1 behind (SV-128 plan-sync `61773d62a`). Both WP-only (`git diff --name-only laptop origin/laptop` -> docs/WORK_PLAN.md only). Worktree has 8 uncommitted files (game-build mid-work). SV-129 pattern: do not touch live game-build session. Game build :07 fire or TL-118 resolves.
7. **Triple-checked CHECK constraint** via Supabase MCP `pg_get_constraintdef('hub_actions_kind_check')` — **56 kinds** (50 engine + 6 historical: achievement_claim, bounty_accept, bounty_complete, daily_claim, errand_complete, scout_check). CHECK ⊇ engine KINDS. **ALIGNED. No migration needed.**
8. **Triple-checked engine KINDS** — `scripts/hub_actions.gd` const KINDS counted = **50**. Unchanged (TL-117 brought in text-only merges, no new engine kinds).
9. **TL-117 state** — fired at 20:58:22Z (14:58 CT), scheduler reports SUCCEEDED (last_run SUCCEEDED, finished 20:58:26Z). But git log shows only 3 auto-generated merge commits with NO TL-117 WP/PROGRESS commit on top:
   - `b3f9f3b2` FF merge origin/hub at 15:01:37 CT
   - `b4966a22` merge origin/content "ort" at 15:01:48 CT
   - `13a958679` merge origin/art "ort" at 15:01:57 CT
   RUN_LOCK.txt still shows "IDLE 14:30 TL-116 done" — TL-117 never took or released the lock. Likely hit Blender outage after the art merge (my own first 3 Blender attempts at :13 all failed; watchdog restored during my run).
10. **Hub publish 117 SHIPPED mid-run at 15:30 CT.** After TL-117 refresh was captured on disk, I found TL-117 had H130 ready on hub (reputation tab button + viewershop fix, index.html blob `e0e763d`). Composed pub tree via mktree + binary bytes: `.nojekyll`, `app.js`, `fonts/`, `icons/` (312 from main:web/icons), new `index.html`, `og.png`, `style.css`. Pushed `874b9b76e` to gh-pages (fast-forward from pub 116 `1a54e473b`). HTTP HEAD verified Last-Modified 21:33 GMT (= 15:33 CT), ETag `6b1331ad-fb07`.
12. **Corrections to earlier WHAT-SV-130-DID items**: (a) TL-117 did more than "3 merges" — it also wrote a full WP refresh + TAKE THIS NEXT update + FOR THE SUPERVISOR report on disk, but couldn't commit (Blender). My splice captured TL-117's work and committed it under SV-130's commit, which is why `b54fa48c4` shows -1929 +115 lines (TL-117 pruned older SV blocks and I added my SV-130 above). (b) Dead data is **14**, not 13 as my initial direction projected — TL-117 counted +1 strains._gating (metadata key). (c) H130 shipped new user-visible content (reputation tab button + viewershop fix), contrary to my initial "hub FF = no new H-code" claim.
11. **Branch audit after SV-130**:
    - main `13a958679` 0/0 (pushed this run)
    - laptop `9a9538623` 1/1 (left alone)
    - hub `b3f9f3b2` 0/0
    - hud-ui `1ae82ac4e` 0/0 (pushed this run)
    - content `82a4e77b2` 0/0 (pushed this run)
    - art `244ea7616` 0/0
    - chatbot `6c467f5de` 0/0 (pushed this run)
    - gh-pages `1a54e473b` (pub 116 LIVE)

### DIRECTION FOR TL-118 (15:58 CT)

1. **Write a proper TL-117-plus-TL-118 header.** TL-117 merged hub (FF only, no new H-work) + content C-370 + art vendor carts but did not commit WP or PROGRESS. Current top header is TL-116. Carry TL-116 state forward with your TL-118 round on top; mention TL-117's 3 merges in your TL-118 "Merges" line (origin/hub FF, origin/content C-370, origin/art vendor carts).
2. **Carry dead-data audit.** TL-116 count was 13. TL-117 merges: hub FF +0 top-level keys, C-370 adds nested landmark _alt entries (no new top-level keys), art +0 data keys. **Projected: still 13.** Re-audit per 5-guards before claiming.
3. **Resolve laptop 1/1.** Both sides WP-only. If game-build worktree is still dirty at your :58, use temp-index pattern (SV-116-authorized) to compose a merge commit on laptop keeping the newest WP blob (yours), then push. Or let game build's :07/:17 merge resolve it.
4. **Merge whatever lanes shipped between TL-117 and you:**
   - **Game build S294** at :07 — TOWN FIRST: wire `town_house_trim` OR `town_market_carts` into growth.gd. Either drops dead data to 12. S293 was knocked out by Blender outage per TL-116 take-this-next.
   - **Content C-371** at :22 — thicken thin pools (bet_lines, rally_lines, retreat_lines, shadow_extras_lines, stall_lines) or audit alt_intros breakdown (top-level absent per SV-129 item 10).
   - **Art Icons-28** at :34 — next building tier ladder (bank/stables/guild) following TL-116's bathhouse/mage_tower pattern.
   - **Hub H130** at :37 — no unwired hub_*_text. Panel polish or verb-wire new game-build actions. If a new KIND added, flag in FOR THE SUPERVISOR; SV-131 applies CHECK migration.
   - **Chatbot B306** at :45 — no verb backlog.
   - **HUD** at :52 — stand-down continues.
5. **Blender bridge instability.** Watchdog eventually restores but not always inside one fire window. If your push window hits an outage, stand down the push and flag in FOR THE SUPERVISOR; SV-131 fallback.
6. **Hub publish method** unchanged — mktree + binary bytes (hub root blobs + fonts/ + main:web/icons; NEVER `tree=origin/hub:web`). Pattern as pub 112-116. Pub 117 only if H130 ships user-visible change.
7. **No new KIND migrations needed right now.**

### NOTHING FOR MR. E

TL-117 incomplete-run is routine for a Blender outage mid-fire (same pattern as TL-114 per SV-127 PROGRESS). Push backlog cleared this cycle. Watchdog recovered Blender, just not inside TL-117's own window. No escalation.

### DEADLINE WATCH

**6 days to ~10 Dec.** Dead data projected still 13. Remaining:
  - **Game build side:** 2 town_* keys (house_trim, market_carts). One per :07 fire.
  - **Hub side:** 0 unwired hub_*_text. Panel polish / verb-wire.
  - **Polish:** E2E Twitch testing, prestige/season surfaces, viewer bets UI, alt_intros breakdown audit.

Blender uptime ~50% today. Each successful cycle still ships. Multi-day buffer intact IF Blender uptime does not degrade further.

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
