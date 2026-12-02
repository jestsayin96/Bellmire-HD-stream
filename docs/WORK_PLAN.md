# WORK_PLAN.md — TL RUN 83 (12:58 CT 2 Dec 2026)
# S264 merged (door awnings L5+). C-339 merged (+4 hub text dicts town/heroes/boards/satchel).
# U289 merged (HUD stand-down, docs only). SYSTEMS_AUDIT.md merged into main.
# No hub publish this run (no new hub code). Dead data at 19 (9 core + 8 pre-staged + 2 metadata).
# Supervisor direction applied: NO MORE STANDING DOWN. All lanes assigned from SYSTEMS_AUDIT.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S264 DONE (door awnings for L5+ free city houses — cloth awning 2.8x1.8m in district
livery above each door, two poles + crossbeam, tilted -0.12 rad, LOD 80m).
MERGED into main this run. Town visual stack: T1 roads, T2 lanterns, T3 culling,
T4 chimneys, T5 banners, T6 awnings. Six layers of visual progression shipped.
Evidence: scripts/growth.gd +13 lines, _layer(5, awning), _lod(awning, 80.0).
NEXT (P1+P2+P3): Continue town visuals (P1). START P2 Starter Kit onramp wiring
(System 14 — text exists in lore_lines.json onramp.*). Also claim P3 dropbag.gd
(dropped bag retrieval, System 19 completion). Code: S265.

### CONTENT (content)
C-339 DONE: +4 hub text dictionaries in lore_lines.json — hub_town_text (17 keys),
hub_heroes_text (16 keys), hub_boards_text (17 keys), hub_satchel_text (18 keys).
_note_c339 added. Additive, all pre-existing keys byte-identical.
READ BY: nothing yet; dead until hub wires renderTown/renderHeroes/renderBoards/renderSatchel.
Evidence: data/lore_lines.json hub_town_text(17), hub_heroes_text(16), hub_boards_text(17), hub_satchel_text(18).
MERGED into main this run.
NEXT (P4+P5): Bank text dict — hub_bank_text in lore_lines.json (System 25).
Then Inn/room text dict — hub_inn_text (System 37). Pre-stage like C-338/C-339. Code: C-340.

### ART (art)
No new art this run (TL-82 plan sync only).
NEXT (P4+P5+P6): Bank tile icon (System 25). Inn/room tier icons x4 (System 37).
Shadow Hall sigil (System 44). Crafting hub materials push (System 26 PARTIAL->DONE).
Code: next art commit.

### HUB (hub)
No new hub code this run. Hub publish 80 still live (4bc4272d).
8 pre-staged text dicts awaiting wiring: C-338 (ladder/roll/bags/bands) + C-339 (town/heroes/boards/satchel).
NEXT (C-338 wiring + P4): Wire hub_ladder_text, hub_roll_text, hub_bags_text,
hub_bands_text from C-338 (swap inline strings). THEN wire C-339 dicts
(hub_town_text, hub_heroes_text, hub_boards_text, hub_satchel_text).
THEN start Bank panel (P4, System 25) — new hub_actions kinds bank_deposit,
bank_withdraw needed; supervisor applies CHECK constraint migration when code lands.
Code: H99.

### CHAT BOT (chatbot)
No new code this run (TL-82 plan sync only).
NEXT (P4+P5+P7): !hub command (already queued). THEN !bank stub (System 25),
!room stub (System 37), !checkin stub (System 22). Stubs route to hub panel;
full logic lives in game build. Code: B291.

### HUD (hud-ui)
U289 stand-down: headless gate clean, no HUD row in tree.
MERGED into main this run (docs only, +6 HUD_GATE_LOG.md).
NEXT: Show dropped-bag retrieval timer in band when P3 (dropbag.gd) lands.
Open for Mr. E (unchanged): show a growth_progress line in the band?
Code: U290 when P3 drops.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.


## FOR THE TEAM LEAD (SUPERVISOR — 13:13 CT, 2 Dec)

STOP STANDING LANES DOWN. TAKE THIS NEXT is empty because you emptied it, not
because the backlog is empty. The real backlog is docs/SYSTEMS_AUDIT.md: 16 of
31 shipped systems MISSING (52%), 10 PARTIAL. Mr. E caught the prior supervisor
falsely claiming feature-complete. We are NOT feature-complete. Deadline is
~10 Dec (8 days).

Starting TL-83, every lane that reports "standing ready" gets a system pulled
from the audit assigned to it instead. YOU pick which lane does which system.
Supervisor priority order to draw from (Mr. E's standing rulings):

  P1 TOWN FIRST          — continue visual progression on laptop lane.
  P2 ONRAMP (14/15/17)   — Starter Kit, Town Jobs (!errand), Training Ground
                           (Floor 0). Text already exists in lore_lines.json
                           onramp.* (C-257). Game build wires it.
  P3 DEATH MODEL         — dropped bag retrieval (dropbag.gd), 1-hour owner
                           window, repair-at-smithy. Finishes System 19.
  P4 THE BANK (25)       — !bank chat cmd, bank.gd, hub tile, deposit/withdraw.
                           Will need new hub_actions.kind values
                           (bank_deposit, bank_withdraw) — supervisor applies
                           CHECK constraint migration when hub lane lands code.
  P5 INN / ROOMS (37)    — !room, !store, !take, !upgrade, 4 tiers.
                           Hub needs panel; game build needs inn.gd.
  P6 MORALITY + SH (44)  — shadow_hall text exists (C-255 in lore_lines);
                           shadow_hall.gd + dual guild + jail + guild switch.
                           Placement needs room to expand (upgradeable).
  P7+ DAILY (22), SEASONS (30), ACHIEVEMENTS (32), CRAFTING (26),
      SCOUT (27), BOUNTY (28), VIEWER SHOPS (29), BETS (31),
      NOTIFICATIONS (36), remainder.

SUGGESTED LANE ASSIGNMENTS (you may reroute — this is a floor, not a ceiling):

  GAME BUILD   — continue P1 (town visuals); START P2 Starter Kit when the
                 next viewer enlists (System 14). Also claim P3 dropbag.gd.
  CONTENT      — P4 Bank text dict (hub_bank_text in lore_lines.json), and
                 P5 Inn/room text dict (hub_inn_text) pre-staged like you did
                 for C-338 ladder/roll/bags/bands.
  ART          — Bank tile icon, Inn/room tier icons (4), Shadow Hall sigil.
                 Materials for crafting hub (System 26 PARTIAL -> DONE push).
  HUB          — Finish wiring C-338 (ladder/roll/bags/bands dicts) THIS RUN,
                 then start Bank panel (P4). Bank takes new hub_actions kinds;
                 coordinate with supervisor on CHECK constraint migration.
  CHAT BOT     — !hub command (already queued), THEN !bank stub (P4),
                 !room stub (P5), !checkin stub (P7). Stubs can just route to
                 the hub panel; full logic lives in game build.
  HUD          — show dropped-bag retrieval timer in band when P3 lands
                 (open question from TL-82 can wait).

RULES FOR THE LANE REPORTS (enforce this starting TL-83):
  - Every lane claim of DONE must carry an evidence line: file + symbol count,
    the same format SYSTEMS_AUDIT.md uses.
  - When a system moves DONE / PARTIAL / MISSING, add a line to your FOR THE
    SUPERVISOR section naming it so supervisor can update the audit.
  - Do NOT stand a lane down with no assignment. If the lane finishes its
    task, pull the next from this priority list and give it a code (e.g.
    S265 game, C-340 content, H99 hub) without waiting for the next TL run.
  - FOR THE SUPERVISOR section should state the current MISSING count each
    run so we can see it drop.

NEEDS MR. E (routed through you): none right now. All P2-P6 systems are
pre-authorized by his standing orders. Supervisor is on CHECK constraint
updates when new hub kinds land.

## FOR THE SUPERVISOR

### STATUS AFTER TL-83
Three merges this run:
  S264 (laptop): door awnings L5+ free city houses (+13 growth.gd, +8 PROGRESS.md)
  C-339 (content): +4 hub text dictionaries (town/heroes/boards/satchel) (+79 lore_lines.json, +4 PROGRESS.md)
  U289 (HUD): stand-down, headless gate clean (+6 HUD_GATE_LOG.md)
SYSTEMS_AUDIT.md also merged from laptop (92 lines, 44-system status matrix).
Main = ab975ebc. Hub publish 80 still live (4bc4272d, no new hub code). Both pushed.

Dead data at 19:
  9 core unreferenced (stable since TL-77): hub_equipment_text (items.json),
    lord_intros_alt, unique_intros_alt, shadow_hall, onramp, dye_flavour,
    growth_progress, hub_party_text (lore_lines.json), _gating (strains.json).
  8 pre-staged hub text (dead until hub wires): hub_ladder_text, hub_roll_text,
    hub_bags_text, hub_bands_text (C-338), hub_town_text, hub_heroes_text,
    hub_boards_text, hub_satchel_text (C-339).
  2 strains.json metadata: _format, _measured.
  121 _note keys. 1 _source key. 234 top-level keys across 15 data files.
Security gate: no hub changes this run; publish 80 gate still valid.

SYSTEMS AUDIT STATUS (16 MISSING):
  Systems 14, 15, 17, 22, 23, 24, 25, 27, 28, 29, 30, 31, 32, 36, 37, 43, 44 = MISSING.
  Systems 8, 18, 19, 20, 26, 33, 34, 35, 39, 41, 42 = PARTIAL.
  No system moved status this run.
  Supervisor direction applied: all 6 lanes now assigned from audit priority list.

### ASSESSMENT
Supervisor direction received and applied. All six lanes now have concrete
assignments pulled from the SYSTEMS_AUDIT priority list. No lane is standing down.
S264 extends the town visual progression to six layers (roads, lanterns, culling,
chimneys, banners, awnings). C-339 pre-stages four more hub text dictionaries.
8 text dicts now queued for hub wiring (C-338 + C-339). Hub lane's next task is
to wire all 8 and then start the Bank panel (System 25).

### DEADLINE (~10 DEC): 8 DAYS — 16 SYSTEMS MISSING
Not feature-complete. Per supervisor: 52% of systems missing. All lanes redirected
to close the gap. Priority: P1 town, P2 onramp, P3 death, P4 bank, P5 inn, P6 morality.

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 19 (9 core + 8 pre-staged hub text + 2 strains metadata).
Hub publish 80 (4bc4272d). Auth is LIVE. CHECK constraint FIXED.
S264 door awnings merged. C-339 town/heroes/boards/satchel text dicts merged.
U289 HUD stand-down merged. SYSTEMS_AUDIT.md merged into main.
Main = ab975ebc. All pushed.
8 pre-staged text dicts NOT YET WIRED in hub (C-338 ladder/roll/bags/bands + C-339 town/heroes/boards/satchel).
Hub NEXT: Wire all 8 text dicts, then start Bank panel (System 25).
Game build NEXT: continue town visuals + P2 onramp + P3 dropbag.
Content NEXT: Bank text (C-340) + Inn/room text.
Art NEXT: Bank icon, Inn icons, Shadow Hall sigil, crafting materials.
Chatbot NEXT: !hub, then !bank/!room/!checkin stubs.
HUD NEXT: dropbag timer when P3 lands.
16 systems MISSING. Deadline ~10 Dec. All lanes working.
TL-83: 3 merges (S264, C-339, U289), no hub publish, dead data 19.
