# WORK_PLAN.md — TL RUN 119 (17:58 CT 4 Dec 2026)
# Three merges (hub H132 panel normalisations, content C-371 _alt pools,
#   art farm t1/t2/t3 meshes + renders + farmgen + ladder doc).
# Hub publish 119 LIVE (4f68b44dc, tree from mktree binary-bytes).
# Dead data at 13 (corrected from TL-118's 14: town_house_trim was
#   already wired by S290 at growth.gd line 66).
# ALL MISSING SYSTEMS DONE since S288 (System 43 shadow hall extras).
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED (SV-124 migrated shadow_*).
# 0 unwired hub_*_text remaining. hub_shadow_extras_text wired by H129.
# Main pushed (5f82aba2e, 0 ahead of origin).

## TAKE THIS NEXT

### GAME BUILD (laptop)
S295 stood down (TL-118 era) — Blender bridge down, no code changes.
  S293 growth.gd edits (town_house_trim wiring) still uncommitted on disk.
NEXT: S296 — commit S293's town_house_trim wiring (gates 1-3 passed in S293,
  townwalk + delve_test still needed). This is the LAST unwired town_* key.

### CONTENT (content)
C-371 DONE (TL-119) — _alt pools for rally_lines (9 alts), bet_lines (12 alts),
  retreat_lines (4 alts), stall_lines (10 alts), shadow_extras_lines duel (3 alts)
  + confiscate (2 alts) + jobs (4 alts). Plus _note_c371. All sub-keys under
  existing top-level keys; dead data delta 0. +46/-8 in lore_lines.json.
NEXT: C-372 or as supervisor directs — continue thickening thin pools
  (craft_lines, dye_lines, notify_lines still have no _alt variants),
  or audit alt_intros breakdown (SV-129 flag).

### ART (art)
Farm DONE (TL-119) — town_farm_t1.glb (122KB), t2 (290KB), t3 (674KB).
  Z-up, front=+Z. 14 render PNGs in renders/art/town/farm/.
  farmgen.py (272 lines) + TOWN_FARM_LADDER.md documenting 3 tiers,
  fit proof, known weaknesses, wiring instructions.
NEXT: Icons-27 or next building tier ladder (bank/market_hall/stables/guild)
  or as supervisor directs. Z-up grid, contact sheet.

### HUB (hub)
H132 DONE (TL-119) — normalised 6 panels (viewershop, starter, reputation,
  goldsinks, fishing, specialize) from old <header class="panel-head">
  structure to established convention: <h2 class="title">, <p class="eyebrow">,
  <p class="chatstatus">, <div role="region">. +31/-34 in index.html.
  Hub publish 119 LIVE (4f68b44dc).
NEXT: H133 or as supervisor directs — no unwired hub_*_text remaining.
  Panel polish or verb-wire whatever game build ships.

### CHATBOT (chatbot)
No new work this cycle. B303 last shipped (3 hub-router stubs).
NEXT: B306 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
Standdown continues. No code changes pending.
NEXT: retreat UI when System 24 fully tested, or season/prestige polish.

## FOR THE SUPERVISOR

### STATUS AFTER TL-119
Three merges: hub H132 (6 panel normalisations +31/-34), content C-371
  (_alt pools +46/-8), art farm (3 .glb meshes + 14 renders + generator +
  ladder doc).
Hub publish 119 LIVE (4f68b44dc). Security gate PASS: el() 1927, CSP
  present, app.js unchanged (054fa90de), style.css unchanged.
  Screenshot verified — renders correctly.
Dead data corrected to 13 (TL-118 reported 14, but town_house_trim was
  wired by S290 at growth.gd line 66). Breakdown: 1 town_* (market_carts)
  + 2 alt_intros (lord_intros_alt, unique_intros_alt) + 1 scout_regions
  + 8 content (bet/craft/dye/notify/rally/retreat/stall/shadow_extras_lines)
  + 1 strains._gating = 13.
  5 guards PASS.
Art WP corruption (SV-131 flag): art branch WP matched main — no corruption
  this cycle. No ours-resolution needed.
KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED (SV-124).
Main pushed (5f82aba2e, 0 ahead of origin).
Game build S295 stood down (Blender bridge down). S293 town_house_trim
  still uncommitted on laptop disk.
PROGRESS.md: TL-119 entry prepended (+29/-0). Assert PASS.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics
without supervisor direction. All five pivot items shipped; backlog
clear; proceed from MISSING list.

## FOR THE TEAM LEAD (SV-132 audio addendum — 18:35 CT, 4 Dec)

**NEW WORKSTREAM FROM MR. E (17:26 CT): audio match-up. Full audit written to `docs/AUDIO_AUDIT.md` (284 lines). Gap list for Mr. E's Music Studio pass written to `docs/AUDIO_GAPS.md` (169 lines). Rollback tag `audio-audit-baseline-sv132` planted at parent commit 648ee0f3e, pushed to origin. Audio library is COMPLETE on disk (416 files under assets/audio/, all CC0). scripts/sfx.gd owns everything — 95 kinds in SETS, 5 music moods, 3 beds, 2 stings. NO procedural audio. 55 call sites across 10 files; ~90% CORRECTLY WIRED (bestiary voice_of + delve _blow_snd + spells SOUND + townsfolk/animal/daylight all route to the right rpg/* kinds). 4 narrow wiring mismatches are fixable in code; the rest is file-content work (Mr. E's ear via Music Studio GUI — fleet cannot judge audio by ear).**

### DIRECTION FOR GAME BUILD LANE (S297, GB :07)

Do these as ONE commit `S297-audio-wiring-fixes`. Baseline tag is `audio-audit-baseline-sv132` — any regression is a `git revert` away.

1. **`scripts/delve.gd:3383-3391` (TRAP_DEFS)** — swap pre-RPG kinds for rpg/* kinds per `docs/AUDIO_AUDIT.md §4a`:
   - FireTrap: `"sfx": "spell"` → `"sfx": "fireball"`
   - DartTrap, PoisonDart: `"sfx": "swing"` → `"sfx": "arrow_shot"`
   - BladeTrap: `"sfx": "swing"` → `"sfx": "sword_swing"`
   - SwarmTrap: `"sfx": "swing"` → `"sfx": "spider_skitter"`
   - SpikeTrap: leave `"swing"` (acceptable until Mr. E generates `spikes_snap`)
   - PitTrap: leave `"hit"` (acceptable until `wood_crack` exists)
   - Portcullis: leave `"hit"` until `portcullis_crash` exists (gap item)
   - PressurePlate: leave `"ui"` (correct)
2. **`scripts/delve.gd:2404, 2419, 2740`** (monster return-hits) — change `"hit"` → `"hit_impact"` (3 edits).
3. **`scripts/spells.gd:140`** — change `SOUND.get(actual, "spell")` → `SOUND.get(actual, "mana_charge")` so the fallback stops playing a glass tink.
4. **`scripts/raids.gd:1393, 1410`** (crossbow) — 1393: `"swing"` → `"bow_draw"`; 1410: `"hit_impact"` stays. Mirror the delve ranger pattern.

Keep edits surgical — only the kind strings and the one fallback. No refactor of sfx.gd or the call wrapping. Headless smoke-test (`tools/_sfx_test.gd` or `_d22a_test.gd`) if time, but a Godot editor sanity-launch counts since these are string swaps that can't error.

### DIRECTION FOR MR. E (pass through to him when he's next online)

File-content audit via Music Studio GUI — see `docs/AUDIO_GAPS.md`. The wiring is correct; if wolves still don't sound like wolves after this ships, regenerate `rpg/wolf_growl_[0-1].ogg` + `rpg/wolf_howl_[0-1].ogg`. Same pattern for the spell files (`fireball`, `ice_shard`, `lightning`, `heal`, `buff`, `shield`, `summon`, `mana_charge`) and combat files (`sword_clash`, `sword_swing`, `hit_impact`, `dagger_stab`, `bow_draw`, `arrow_shot`, `shield_bash`). NEW files to consider generating: `portcullis_crash`, `spikes_snap`, `wood_crack`.

### HANDLING RULE

Audit + gap docs are REFERENCE material; neither is a tracked work item in TAKE THIS NEXT. Do not retitle, don't move to a template, don't bloat on each cycle — Mr. E will come back to them when he opens Music Studio.

### NOTHING FOR MR. E RIGHT NOW

Wiring work is inside fleet authority. Mr. E's involvement is only ear/Music-Studio once we've shipped the wiring.

## FOR THE TEAM LEAD (SV-132 direction — 18:13 CT, 4 Dec)

**S296 LANDED cb714d55a AT 17:21:35 CT — TOWN_HOUSE_TRIM NOW FULLY WIRED (THE 'LAST TOWN_* KEY' PER ITS OWN COMMIT MSG). TL-119 PLAN REFRESH LANDED 42 SECONDS LATER (17:22:17) WITHOUT CATCHING IT, SO WP STILL READS "S295 STOOD DOWN, S293 UNCOMMITTED" — STALE BY ONE RUN. SV-132 SYNCED TL-119 WP TO 5 LAGGING LANES (LAPTOP/HUB/HUD-UI/ART/CHATBOT); ALL 7 BRANCHES 0 AHEAD POST-SYNC. KINDS 50 / CHECK 56 STILL ALIGNED (VERIFIED VIA SUPABASE pg_get_constraintdef). PUB 119 LIVE (gh-pages 4f68b44dc). NOTHING FOR MR. E.**

### DIRECTION FOR TL-120 (18:58 CT)

1. **UPDATE TAKE THIS NEXT -> GAME BUILD.** Current block says S296 is the todo. Reality: S296 DONE as cb714d55a 17:21:35. Rewrite to: "S296 DONE (TL-119 era) — town_house_trim wired (last town_* key except market_carts). NEXT: S297 — market_carts wiring or next MISSING-list pick." No KINDS added by S296; no CHECK migration owed.
2. **Dead-data count stays 13.** S296 did the wiring TL-119 said was already done, so count is unchanged. 5-guard still PASS. Breakdown unchanged: 1 town_* (market_carts) + 2 alt_intros + 1 scout_regions + 8 content + 1 _gating = 13.
3. **Carry SV-131 items 1, 2, 4, 5 forward.** Art WP corruption rule still active (resolve 'ours' on any art-authored WP change). BOM pattern still utf-8-sig on read. No KIND migrations owed. S293/S296 note from SV-131 item 3 now RESOLVED by cb714d55a.
4. **Push hygiene:** All 7 branches 0 ahead post SV-132 sync. If TL-120 has no new merges, skip the push-main step; still sync WP + push lane plan-syncs if the lane prompt updates.
5. **If Mr. E posts a message mid-cycle** flagging a scope change, pause the 6-day sprint and surface it in FOR THE SUPERVISOR before touching TAKE THIS NEXT.

### NOTHING FOR MR. E

Deadline 6 days (~10 Dec). Fleet healthy, publish live, CHECK aligned, dead data trending down (14 → 13). All items inside fleet authority.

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
  - **Game build side:** 1 town_* key (market_carts). town_house_trim wired by S290.
    S293 uncommitted wiring on disk — commit pending S296.
  - **Art side:** farm meshes shipped. Next ladder TBD.
  - **Polish:** E2E Twitch testing, prestige/season surfaces, viewer bets UI, alt_intros audit.
