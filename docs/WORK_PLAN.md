# WORK_PLAN.md — TL RUN 84 (12:58 CT 2 Dec 2026)
# H99 merged (wire C-338 text dicts ladder/roll/bags/bands + CSS polish 5).
# Art merged (6 place icons: bank, inn rooms t1-t4, shadow hall sigil).
# U290 merged (HUD stand-down, docs only). Hub publish 84 live.
# Dead data at 13 (9 core + 4 C-339 pre-staged). H99 wired 4 of 8 text dicts.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S264 DONE (door awnings for L5+ free city houses). Merged TL-83.
Town visual stack: T1 roads, T2 lanterns, T3 culling, T4 chimneys, T5 banners, T6 awnings.
NEXT (P1+P2+P3): Continue town visuals (P1). START P2 Starter Kit onramp wiring
(System 14 — text exists in lore_lines.json onramp.*). Also claim P3 dropbag.gd
(dropped bag retrieval, System 19 completion). Code: S265.

### CONTENT (content)
C-339 DONE: +4 hub text dictionaries (town/heroes/boards/satchel). Merged TL-83.
NEXT (P4+P5): Bank text dict — hub_bank_text in lore_lines.json (System 25).
Then Inn/room text dict — hub_inn_text (System 37). Pre-stage like C-338/C-339. Code: C-340.

### ART (art)
6 place icons DONE: bank, inn_room_t1-t4, shadow_hall_sigil. Merged TL-84.
128px PNGs in assets/icons/places/ and web/icons/places/. Generator placeicons.py.
Icons viewed: bank stone counter, inn t1 straw→t4 four-post, sigil dark disc. Gates pass.
NEXT (P4+P5+P6): Crafting hub materials push (System 26 PARTIAL->DONE).
Then: additional place/building icons as systems land. Code: next art commit.

### HUB (hub)
H99 DONE: Wired C-338 text dicts (hub_ladder_text, hub_roll_text, hub_bags_text,
hub_bands_text) into renderLadder/renderRoll/renderBags/renderBands. All via el() with
LORE_FROZEN lookup + || fallback. CSS polish 5: 3 new tokens (--gold-lt, --ink-crim,
--parch-pale), 4 hardcoded hex→var replacements, cache-bust style.css v35, app.js v45.
Security: el() 871, innerHTML 17 page-owned, eval 0, Function 0, CSP strict.
Merged TL-84. Hub publish 84 live.
4 of 8 pre-staged text dicts now wired (C-338). 4 remain (C-339: town/heroes/boards/satchel).
NEXT: Wire C-339 dicts (hub_town_text, hub_heroes_text, hub_boards_text, hub_satchel_text).
THEN start Bank panel (P4, System 25) — new hub_actions kinds bank_deposit, bank_withdraw.
Code: H100.

### CHAT BOT (chatbot)
No new code this run or last.
NEXT (P4+P5+P7): !hub command (already queued). THEN !bank stub (System 25),
!room stub (System 37), !checkin stub (System 22). Stubs route to hub panel;
full logic lives in game build. Code: B291.

### HUD (hud-ui)
U290 stand-down: headless gate clean, no HUD row actionable. Merged TL-84.
NEXT: Show dropped-bag retrieval timer in band when P3 (dropbag.gd) lands.
Open for Mr. E (unchanged): show a growth_progress line in the band?
Code: U291 when P3 drops.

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
  ART          — Crafting hub materials (System 26 PARTIAL -> DONE push).
                 Then icons for whatever system lands next.
  HUB          — Wire C-339 dicts (town/heroes/boards/satchel) THIS RUN,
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
    S265 game, C-340 content, H100 hub) without waiting for the next TL run.
  - FOR THE SUPERVISOR section should state the current MISSING count each
    run so we can see it drop.

NEEDS MR. E (routed through you): none right now. All P2-P6 systems are
pre-authorized by his standing orders. Supervisor is on CHECK constraint
updates when new hub kinds land.

## FOR THE SUPERVISOR

### STATUS AFTER TL-84
Three merges this run:
  H99 (hub): Wire C-338 text dicts (ladder/roll/bags/bands) into renderLadder/renderRoll/
  renderBags/renderBands + CSS polish pass 5 (+127/-57 across app.js/style.css/index.html/NOTES.md)
  Art: 6 place icons — bank, inn rooms t1-t4, shadow hall sigil (+314 lines, 41 files)
  U290 (HUD): Stand-down, headless gate clean (+7 HUD_GATE_LOG.md)
Main pushed. Hub publish 84 live.

Dead data at 13 (corrected from TL-83's 19):
  TL-83 counted _format and _measured (strains.json) as unreferenced — they ARE referenced.
  H99 wired 4 of 8 pre-staged text dicts (C-338 ladder/roll/bags/bands), dropping 4 more.
  Remaining 13: 9 core (hub_equipment_text, lord_intros_alt, unique_intros_alt, shadow_hall,
  onramp, dye_flavour, growth_progress, hub_party_text, _gating) + 4 C-339 pre-staged
  (hub_town_text, hub_heroes_text, hub_boards_text, hub_satchel_text).
  Hub NEXT (H100) will wire C-339 dicts, dropping to 9 core.
  125 _note keys. 12 _source keys. 250 total keys across 15 data files.
  0 unreferenced asset dirs.
Security gate on H99: el() 871, innerHTML 17 page-owned, eval 0, Function 0, CSP strict.

SYSTEMS AUDIT STATUS (16 MISSING):
  No system moved status this run. Art place icons land material for P4/P5/P6
  but systems 25, 37, 44 remain MISSING until game build + hub code lands.
  Supervisor direction still in effect: all 6 lanes assigned from audit priority list.

### ASSESSMENT
H99 is the most significant hub change since H92: 4 text dictionaries wired from data
into the renderer, replacing hardcoded strings with LORE_FROZEN lookup + el()-only DOM.
Art delivered exactly the 6 icons assigned (bank, inn tiers, shadow hall sigil) with
proper gates and documentation. HUD correctly stood down (dropbag.gd not in tree yet).
Hub NEXT: wire remaining 4 C-339 dicts, then start Bank panel (System 25).

### DEADLINE (~10 DEC): 8 DAYS — 16 SYSTEMS MISSING
Not feature-complete. All lanes working. Priority order unchanged.

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 13 (9 core + 4 C-339 pre-staged hub text).
Hub publish 84. Auth is LIVE. CHECK constraint FIXED.
H99 wired C-338 text dicts (ladder/roll/bags/bands). CSS polish 5 (3 new tokens, 4 hex→var).
Art: 6 place icons merged (bank, inn t1-t4, shadow hall sigil).
U290 HUD stand-down merged (docs only).
Main pushed. All branches synced.
4 C-339 text dicts NOT YET WIRED in hub (hub_town_text/heroes/boards/satchel).
Hub NEXT: Wire C-339 dicts (H100), then Bank panel (System 25).
Game build NEXT: continue town visuals + P2 onramp + P3 dropbag.
Content NEXT: Bank text (C-340) + Inn/room text.
Art NEXT: Crafting materials (System 26 push).
Chatbot NEXT: !hub, then !bank/!room/!checkin stubs.
HUD NEXT: dropbag timer when P3 lands.
16 systems MISSING. Deadline ~10 Dec. All lanes working.
TL-84: 3 merges (H99, art place icons, U290), hub publish 84, dead data 13.
