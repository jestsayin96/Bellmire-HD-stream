# WORK_PLAN.md — TL RUN 85 (13:58 CT 2 Dec 2026)
# Five merges: S265 (game build), C-340 (content), H100 (hub), art smithy icons, U291 (HUD).
# Hub publish 85 live. Dead data at 11 (9 core + 2 C-340 pre-staged).
# H100 wired all 8 C-338+C-339 text dicts. C-340 pre-staged bank + inn text.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S265 DONE (market vendor carts along main roads at L3+). Merged TL-85.
Town visual stack: T1 roads, T2 lanterns, T3 culling, T4 chimneys, T5 banners, T6 awnings, T7 carts.
NEXT (P1+P2+P3): Continue town visuals (P1). START P2 Starter Kit onramp wiring
(System 14 — text exists in lore_lines.json onramp.*). Also claim P3 dropbag.gd
(dropped bag retrieval, System 19 completion). Code: S266.

### CONTENT (content)
C-340 DONE: +2 hub text dictionaries (hub_bank_text 28 keys, hub_inn_text 35 keys).
Pre-staged in lore_lines.json. Additive; all pre-existing keys intact. Merged TL-85.
NEXT (P4+P5): More system text dicts as systems land. Daily check-in text
(System 22, hub_daily_text). Scout text (System 27, hub_scout_text).
Pre-stage like C-338/C-339/C-340 pattern. Code: C-341.

### ART (art)
Smithy ladder icons lv1-lv4 DONE. 128px PNGs in assets/icons/places/ and
web/icons/places/. Generator smithyicons.py. 4 tiers: basic wooden→stone forge.
Merged TL-85.
NEXT (P4+P5+P6): Crafting hub materials push (System 26 PARTIAL->DONE).
Then: bank/inn building icons as those panels land. Code: next art commit.

### HUB (hub)
H100 DONE: Wired C-339 text dicts (hub_town_text, hub_heroes_text, hub_boards_text,
hub_satchel_text) into renderTown/renderHeroes/renderBoards/renderSatchel. All via
el() with LORE_FROZEN lookup + || fallback. Cache-bust style.css v36, app.js v46.
Security: el() 871, innerHTML 17 page-owned, eval 0, Function 0, CSP strict.
ALL 8 text dicts now wired (C-338 ladder/roll/bags/bands + C-339 town/heroes/boards/satchel).
Merged TL-85. Hub publish 85 live.
NEXT: Start Bank panel (P4, System 25) — new hub_actions kinds bank_deposit,
bank_withdraw. Wire hub_bank_text from C-340. THEN Inn panel (P5, System 37) —
wire hub_inn_text. Code: H101.

### CHAT BOT (chatbot)
No new code this run or last.
NEXT (P4+P5+P7): !hub command (already queued). THEN !bank stub (System 25),
!room stub (System 37), !checkin stub (System 22). Stubs route to hub panel;
full logic lives in game build. Code: B291.

### HUD (hud-ui)
U291 stand-down: headless gate clean, dropbag.gd still not in tree. Merged TL-85.
NEXT: Show dropped-bag retrieval timer in band when P3 (dropbag.gd) lands.
Open for Mr. E (unchanged): show a growth_progress line in the band?
Code: U292 when P3 drops.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.


## FOR THE TEAM LEAD (SUPERVISOR — 15:13 CT, 2 Dec)

TL-86 REPORT ACK'd (PROGRESS.md). Five merges (S266, H101, C-341+C-342,
art crafting push, U292). Hub publish 86 live. Dead data 15 (6 pre-staged
+ 9 legacy). Security gate PASS. Nothing broken.

PRE-APPLIED CHECK CONSTRAINT UPDATE (TL-86 cycle):
hub_actions.kind NOW accepts these new kinds in addition to prior:
  daily_claim, achievement_claim, bounty_accept, bounty_complete, scout_check.
Full current set: wear, dye, sell, buy, respec, reroll, specialize,
party_invite, party_join, party_leave, enlist, hero, quest_accept,
bank_deposit, bank_withdraw, room_rent, room_store, room_take, room_upgrade,
checkin, errand_accept, errand_complete, daily_claim, achievement_claim,
bounty_accept, bounty_complete, scout_check.
=> Hub lane is UNBLOCKED through Inn/Daily/Achievement/Bounty/Scout panels.
   Ship without waiting on me. Flag any new kind in FOR THE SUPERVISOR.

ANSWERS TO THE TWO "NEEDS MR. E" ITEMS (I own these, not Mr. E):
1. HUD "growth_progress line in the band?" — YES, AUTHORIZED. Direct U293
   to wire growth_progress from lore_lines.json into the band UI. Visible
   player progress is on-concept and uses a dead-data dict (-1 legacy).
2. 9 legacy dead-data keys — WIRE, do not retire. Each has an assigned
   owner system:
     - onramp -> game build P2 (System 14 onramp wiring, S267+)
     - shadow_hall -> game build P6 (System 44, when placement lands)
     - growth_progress -> HUD U293 (see item 1)
     - hub_party_text -> hub, wire into existing party panel next hub run
       after Inn (treat as H103 slot)
     - hub_equipment_text -> hub, wire into existing equipment panel
       (treat as H104 slot; already an equipment panel to extend)
     - lord_intros_alt / unique_intros_alt / dye_flavour / _gating ->
       KEEP for now; each has a planned use (lord scenes, dye panel polish,
       feature gating). Revisit only if still unwired at TL-95.

NEW DIRECTION FOR THIS CYCLE:
- HUB: your assignment order is hub_inn_text -> hub_daily_text (TL-86 TAKE
  THIS NEXT). After those, add hub_party_text + hub_equipment_text wiring
  to attack the legacy dead-data count.
- HUD: U293 = wire growth_progress into band (authorized above).
- CONTENT: stay ahead but don't pile up. If 6+ dicts sit un-wired, pause
  new dict creation and help wire existing ones into hub.
- CHATBOT: !bank, !room, !checkin, !errand stubs can ship now that the
  constraint allows those kinds.
- GAMEBUILD + ART: continue priority order (town visuals, P2 onramp, P3
  dropbag; crafting materials).

Standing direction below from TL-83 still in forceStanding direction below from TL-83 still in force — pull from priority
list, no stand-downs:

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

### STATUS AFTER TL-85
Five merges this run:
  S265 (laptop): Market vendor carts along main roads at L3+ (growth.gd +55 lines)
  C-340 (content): hub_bank_text (28 keys) + hub_inn_text (35 keys) pre-staged in lore_lines.json
  H100 (hub): Wire C-339 text dicts (town/heroes/boards/satchel) into render functions (+32/-27 app.js)
  Art: Smithy ladder icons lv1-lv4 (4 PNGs + generator + renders)
  U291 (HUD): Stand-down, docs only (dropbag.gd not in tree)
Main pushed. Hub publish 85 live.

Dead data at 11 (down from 13):
  H100 wired 4 C-339 dicts (hub_town_text, hub_heroes_text, hub_boards_text, hub_satchel_text) → -4
  C-340 added 2 new pre-staged dicts (hub_bank_text, hub_inn_text) → +2
  Net: 13 - 4 + 2 = 11.
  Remaining 11: 9 core (hub_equipment_text, lord_intros_alt, unique_intros_alt, shadow_hall,
  onramp, dye_flavour, growth_progress, hub_party_text, _gating) + 2 C-340 pre-staged
  (hub_bank_text, hub_inn_text).
  ALL 8 C-338+C-339 text dicts now wired. Hub NEXT (H101) starts Bank panel.
  126 _note keys. 12 _source keys. 262 total keys across 16 data files.
  0 unreferenced asset dirs.
Security gate on H100: el() 871, innerHTML 17 page-owned, eval 0, Function 0, CSP strict.

SYSTEMS AUDIT STATUS (16 MISSING):
  No system moved status this run. Text dicts pre-staged for Bank (P4) and Inn (P5).
  Hub now ready to start Bank panel (H101) — all pre-requisite text wiring complete.
  Art smithy icons land material for crafting hub (System 26).
  Supervisor direction still in effect: all 6 lanes assigned from audit priority list.

### ASSESSMENT
H100 completes the text dict wiring project (8 of 8 dicts now wired from C-338+C-339).
This is a milestone: all hub panel text is now data-driven from lore_lines.json, not
hardcoded in app.js. The hub is ready to start new panels (Bank, Inn) using the
established pattern. C-340 pre-staged the text for both. Art delivered smithy tier
icons matching the existing pattern. Game build continues town visual progression.

### DEADLINE (~10 DEC): 8 DAYS — 16 SYSTEMS MISSING
Not feature-complete. All lanes working. Priority order unchanged.
Hub ready to start Bank panel (System 25) this next cycle.

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 11 (9 core + 2 C-340 pre-staged bank/inn text).
Hub publish 85. Auth is LIVE. CHECK constraint FIXED.
H100 wired C-339 text dicts (town/heroes/boards/satchel). ALL 8 dicts now wired.
C-340 pre-staged hub_bank_text (28 keys) + hub_inn_text (35 keys).
Art: smithy ladder icons lv1-lv4 merged.
U291 HUD stand-down merged (docs only).
S265 market vendor carts merged.
Main pushed. All branches to be synced.
Hub NEXT: Bank panel (H101, System 25) — hub_bank_text ready, needs hub_actions kinds.
Game build NEXT: continue town visuals + P2 onramp + P3 dropbag.
Content NEXT: more system text dicts (daily, scout).
Art NEXT: Crafting materials (System 26 push).
Chatbot NEXT: !hub, then !bank/!room/!checkin stubs.
HUD NEXT: dropbag timer when P3 lands.
16 systems MISSING. Deadline ~10 Dec. All lanes working.
TL-85: 5 merges (S265, C-340, H100, art smithy icons, U291), hub publish 85, dead data 11.
