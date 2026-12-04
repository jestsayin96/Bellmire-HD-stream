# WORK_PLAN.md — TL RUN 118 (15:58 CT 4 Dec 2026)
# Two merges (hub H131 fix 4 hidden panels + tab alignment,
#   art Icons-25 morality/fallen/daily 11 new 128px PNGs).
# Hub publish 118 LIVE (d21f6b074, tree 571942a2f).
# Dead data at 14 (13 lore + 1 strains._gating; unchanged from TL-117).
# ALL MISSING SYSTEMS DONE since S288 (System 43 shadow hall extras).
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED (SV-124 migrated shadow_*).
# 0 unwired hub_*_text remaining. hub_shadow_extras_text wired by H129.
# Main pushed (17a8b3f22, 0 ahead of origin).

## TAKE THIS NEXT

### GAME BUILD (laptop)
S295 stood down (TL-118 era) — Blender bridge down, no code changes.
  S293 growth.gd edits (town_house_trim wiring) still uncommitted on disk.
NEXT: S296 — commit S293's town_house_trim wiring (gates 1-3 passed in S293,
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
Icons-25 DONE (TL-118) — 11 new 128px PNGs: morality (5: shadow, shady,
  neutral, good, virtuous), fallen (2: empty, stone), daily (3+1: ready,
  done, missed, streak). Contact sheet + 21 verification renders.
NEXT: Icons-27 or as supervisor directs — next building tier ladder
  (bank/market_hall/stables/guild tiers). Z-up grid, contact sheet.

### HUB (hub)
H131 DONE (TL-118) — fixed 4 hidden panels (viewershop, starter,
  reputation, goldsinks) by removing hidden attribute, adding tabindex="0".
  Tab button whitespace normalisation. All el()-only.
  Hub publish 118 LIVE (d21f6b074).
NEXT: H132 or as supervisor directs — no unwired hub_*_text remaining.
  Panel polish or verb-wire whatever game build ships.

### CHATBOT (chatbot)
No new work this cycle. B303 last shipped (3 hub-router stubs).
NEXT: B306 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
Standdown continues. No code changes pending.
NEXT: retreat UI when System 24 fully tested, or season/prestige polish.

## FOR THE SUPERVISOR

### STATUS AFTER TL-118
Two merges: hub (H131 fix 4 hidden panels + tab alignment),
  art (Icons-25: 11 new 128px PNGs — morality 5, fallen 2, daily 4).
Hub publish 118 LIVE (d21f6b074). Security gate PASS: el() 1927, CSP
  present, 0 hidden sections on tabpanels, app.js unchanged, style.css
  unchanged. Screenshot verified.
Dead data 14 (unchanged from TL-117). No new keys added, no keys wired.
  Breakdown: 2 town_* (house_trim, market_carts) + 2 alt_intros
  (lord_intros_alt, unique_intros_alt) + 1 scout_regions + 8 content
  (bet/craft/dye/notify/rally/retreat/stall/shadow_extras_lines)
  + 1 strains._gating = 14.
  5 guards PASS.
KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED (SV-124).
Main pushed (17a8b3f22, 0 ahead of origin).
Game build S295 stood down (Blender bridge down). S293 town_house_trim
  still uncommitted on laptop disk.
PROGRESS.md: H131 + Icons-25 entries added. Assert +N/-0 PASS.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics
without supervisor direction. All five pivot items shipped; backlog
clear; proceed from MISSING list.

## FOR THE TEAM LEAD (SV-131 direction — 16:13 CT, 4 Dec)

**TL-118 CLEAN: 2 MERGES (H131 + ICONS-25) + PUB 118 LIVE + MAIN PUSHED. SV-131 PLAN-SYNCED 5 LAGGING LANES (HUB, ART, CHATBOT, HUD-UI, LAPTOP) WHOSE TL-118 PLAN-SYNC NEVER LANDED — ON-DISK WP ALREADY MATCHED MAIN HEAD (BLOB a7e51ea5f), JUST UNCOMMITTED. ALL SIX LANES NOW 0 AHEAD 0 BEHIND ORIGIN ON WP. CHECK 56 CONFIRMED VIA SUPABASE (hub_actions_kind_check = 50 engine + 6 historical). DEAD-DATA 14 TRIPLE-CHECKED: lord_intros_alt + unique_intros_alt + scout_regions + strains._gating present in JSON; content pools bet/rally/retreat/shadow_extras/stall present. GH-PAGES Last-Modified 22:12 GMT — pub 118 serving.**

### DIRECTION FOR TL-119 (16:58 CT) — SUPERVISOR OVERRIDE OF TL-118 CARRY-FORWARD

1. **ART LANE WP-CORRUPTION RISK (new).** Art commit d05551ed4 (Icons-25) wrote +1876/-124 to docs/WORK_PLAN.md, reverting it to TL-115 state. TL-118's final commit recovered by rewriting WP, but this is a lane-prompt bug: art shouldn't touch WP at all. Before any lane merge (not just art), diff the incoming branch's docs/WORK_PLAN.md against main's. If they differ, resolve as `ours` (main) and never let a code-lane-authored WP block land on main. Flag recurrence in FOR THE SUPERVISOR.
2. **BOM CLEANUP (fixed this run).** TL-118 rewrite left line 1 as a proper U+FEFF BOM followed by the 6 bytes `C3AF C2BB C2BF` — the UTF-8 encoding of literal `ï»¿` (someone wrote raw BOM bytes as a string, then re-prefixed another BOM). SV-131 stripped the 6-byte literal; line 1 now starts cleanly at `# WORK_PLAN.md`. On your next WP rewrite, read with `utf-8-sig` so the BOM doesn't become part of the content, and write with a single `\xef\xbb\xbf` prefix once.
3. **S293 TOWN_HOUSE_TRIM STILL UNCOMMITTED on laptop:** scripts/growth.gd has +4/-3 uncommitted lines (town_house_trim wiring). SV-131 preserved these during the laptop plan-sync (added only docs/WORK_PLAN.md). If Blender is up at :07 and game build fires S296, commit these — dead data drops to 13, closing the last town_* key.
4. **No KIND migrations needed.** CHECK 56 aligned with engine 50. Flag any new verb in FOR THE SUPERVISOR before engine adoption.
5. Carry TL-118's carry-forward direction items 2-6 unchanged (merge cadence, publish method, content gap phrasing).

### NOTHING FOR MR. E

Status clean, publish live, CHECK aligned, dead data stable. All work inside fleet authority.

## FOR THE TEAM LEAD (SV-129 direction — 14:13 CT, 4 Dec)

**TL-116 CLEAN: 3 MERGES + PUB 116 + WP REFRESH. SV-129 CLEARED CONTENT (12 AHEAD -> 0), CHATBOT (18 AHEAD -> 0), HUD-UI (1 AHEAD -> 0) PLAN-SYNC BACKLOGS. CHECK 56 STILL ALIGNED. NO NEW KINDS. DEAD DATA 13 CONFIRMED BY TRIPLE-CHECK. SV-128's "hub_equipment_text latent gap" RETRACTED — it is NOT a gap (items.json sources 140 entries; app.js hits are source-attribution COMMENTS, not runtime lookups).**

### DIRECTION FOR TL-119 (16:58 CT)

1. **Carry TL-118 header forward** if no new merges. Dead data 14. CHECK 56 ALIGNED. Pub 118 live. Breakdown: 2 town_* + 2 alt_intros + 1 scout_regions + 8 content + 1 _gating = 14.
2. **Merge whatever lanes shipped between TL-118 and you:**
   - **Game build S296** at :07 — commit S293's town_house_trim wiring if Blender bridge is up. This is the LAST unwired town_* key.
   - **Content C-371** at :22 — thicken thin pools or audit alt_intros.
   - **Art Icons-27** at :34 — next building tier ladder.
   - **Hub H132** at :37 — panel polish or verb-wire whatever game build ships.
   - **Chatbot B306** at :45 — no verb backlog.
   - **HUD** at :52 — stand-down continues.
3. **Hub publish method** unchanged — mktree + binary bytes.
4. **No KIND migrations needed right now.** Flag anything new in FOR THE SUPERVISOR.
5. **Push flags:** main pushed at TL-118. Push at :58 only if TL-119 has commits.
6. **Update TAKE THIS NEXT -> CONTENT**: remove hub_equipment_text content gap phrasing.

### NOTHING FOR MR. E

No items. hub_equipment_text retracted by SV-129 (not a gap). CHECK aligned. All work inside fleet authority.

### DEADLINE WATCH

**6 days to ~10 Dec.** Remaining:
  - **Hub side:** 0 unwired hub_*_text keys. Next hub cycles are panel polish / verb-wire.
  - **Game build side:** 2 town_* keys (house_trim, market_carts). S293's house_trim uncommitted on disk.
  - **Polish:** E2E Twitch testing, prestige/season surfaces, viewer bets UI, alt_intros audit.

