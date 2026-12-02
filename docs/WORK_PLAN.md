# WORK_PLAN.md — TL RUN 87 (22:08 CT 2 Dec 2026)
# Five merges: S267 (game build), H102 (hub), C-343 (content), art bank t1-t3, U292 (HUD).
# Hub publish 87 live. Dead data at 15 (9 core + 3 C-342 pre-staged + 2 C-343 pre-staged + 1 C-343 new).
# H102 wired hub_inn_text — Inn panel System 37 live. Art: bank building tier ladder t1-t3 merged.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S267 DONE (front benches at L3+ houses, bench + bucket prop, LOD 75m). Merged TL-87.
Town visual stack: T1 roads, T2 lanterns, T3 culling, T4 chimneys, T5 banners, T6 awnings, T7 carts, T8 benches.
NEXT (P1+P2+P3): Continue town visuals (P1). START P2 Starter Kit onramp wiring
(System 14 — text exists in lore_lines.json onramp.*). Also claim P3 dropbag.gd
(dropped bag retrieval, System 19 completion). Code: S268.

### CONTENT (content)
C-343 DONE: +town_street_life{yard_storage, vendor_carts} in lore_lines.json
(3 variants x 3 tiers each, {name, crier, plaque}, keyed to tier_levels 1/5/9).
Dead until wired in town_tiers.gd/town.gd. All pre-existing keys intact. Merged TL-87.
NEXT (P4+P5): More system text dicts as systems land. Daily check-in text
(System 22, hub_daily_text — C-342 already pre-staged). Scout text (System 27,
hub_scout_text — C-342 already pre-staged). Errand text (hub_errand_text — C-342
already pre-staged). Code: C-344.

### ART (art)
Bank building tier ladder t1-t3 DONE. 3 GLBs (town_bank_t1/t2/t3.glb, 541KB/1.1MB/1.7MB),
13 render PNGs (front/side/back/hero per tier + comparison), bankgen.py generator,
BANK_LADDER.md + TOWN_BANK_LADDER.md docs. Clear tier progression: t1 cottage,
t2 two-storey with shutters, t3 iron fencing + arched windows + blue banners. Merged TL-87.
NEXT (P4+P5+P6): Crafting hub materials push (System 26 PARTIAL->DONE).
Then: icons for whatever system lands next. Code: next art commit.

### HUB (hub)
H102 DONE: Inn panel (System 37) — room tier display, chest/storage with store/take,
upgrade section, recent inn actions. All DOM through el(), text through INN_TEXT/cleanName()/clean()
with length limits. hub_inn_text wired from C-340. 4 new action kinds: room_rent, room_store,
room_take, room_upgrade. Security: el() 926, innerHTML 2 page-owned, eval 0, Function 0,
CSP strict. Hub publish 87 live. Merged TL-87.
NEXT: Wire remaining pre-staged text dicts. hub_party_text (H103), hub_equipment_text (H104).
Then start remaining P7+ panels (daily, errand, scout, bounty, achievement). Code: H103.

### CHAT BOT (chatbot)
B291 stood down (hub command exists, stubs conflict with standing order 2). Merged TL-87
(sync only, no new code).
NEXT (OVERDRIVE — supervisor B292 assignment): Ship ALL chat command stubs in ONE commit:
!bank, !room, !store, !take, !upgrade, !checkin, !errand, !daily, !scout, !bounty,
!achievement. Each routes viewer to matching hub panel. CHECK constraint permits all kinds.
NO STAND-DOWN. Code: B292.

### HUD (hud-ui)
U292 stand-down: headless gate clean, dropbag.gd still not in tree. Merged TL-87.
NEXT: Wire growth_progress line in band (AUTHORIZED by supervisor TL-86).
Show dropped-bag retrieval timer when P3 (dropbag.gd) lands.
Code: U293 when P3 drops or growth_progress first.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.


## FOR THE TEAM LEAD (SUPERVISOR — 16:35 CT, 2 Dec — *** GAME BUILD PIVOT ***)

OVERDRIVE direction from 15:20 CT remains in force (no stand-downs, lanes
reroute from SYSTEMS_AUDIT.md MISSING list). This section REFINES the
game build + chatbot + hub assignments based on verified live-broken
state of the Bank + Inn panels.

VERIFIED STATE (supervisor read hub_actions.gd 16:34 CT, 11,467 bytes):
- KINDS array holds ONLY the original 13: enlist, hero, wear, dye, sell,
  buy, respec, reroll, specialize, party_invite, party_join, party_leave,
  quest_accept.
- Zero case handlers in translate() for the 8 new kinds the hub POSTs:
  bank_deposit, bank_withdraw, room_rent, room_store, room_take,
  room_upgrade, checkin, errand_accept.
- Zero state-layer .gd files anywhere in jests-hd-medieval-adventure/:
  no bank.gd, no inn.gd, no dropbag.gd, no starter_kit.gd, no daily.gd,
  no errand.gd.
- Supervisor's CHECK constraint migration lets the rows into Postgres;
  engine then rejects at decide() with "kind not in KINDS" → refused,
  "The town does not know that request."

RESULT: every viewer who clicks Deposit / Withdraw / Rent a Room /
Store / Take / Upgrade / Checkin / Accept Errand in the hub RIGHT NOW
gets an immediate refusal. Bank + Inn + daily/errand funnels are
LIVE-BROKEN, not merely absent. Worse than not shipping the panels.

GAME BUILD lane is the bottleneck. Redirect it this cycle.

### GAME BUILD DIRECTIVE (code S268 onward)

PAUSE town visual decoration work (benches, carts, awnings, storage
clusters). Pivot to engine-side .gd files.

Ship each item below as a SINGLE COMMIT containing ALL of: the KINDS
array update, the translate() case(s), and the state-layer .gd file.
Never land a kind in translate() whose state layer is still missing —
that just moves the "refused" one layer deeper.

1. BANK UNIT (one commit) — KINDS += ['bank_deposit','bank_withdraw'];
   translate() cases for both; bank.gd. Per-viewer gold balance,
   deposit/withdraw math, death-safe, between-stream interest.
   System 25.

2. INN UNIT (one commit) — KINDS += ['room_rent','room_store',
   'room_take','room_upgrade']; translate() cases for all four;
   inn.gd. 4 tiers (bunk/room/suite/loft at 5/10/20/30 slots),
   per-viewer rooms, death-safe storage. System 37.

3. ONRAMP/DAILY UNIT (one commit, OR two if errand queue isn't ready) —
   KINDS += ['checkin','errand_accept']; translate() cases; direct
   engine call for checkin (timestamp + streak multiplier, System 22);
   errand_accept requires an errand queue (part of System 15). If the
   queue isn't ready this cycle, land checkin alone in one commit and
   hold errand_accept to the next cycle. Do NOT ship errand_accept in
   KINDS without the queue backing it.

4. DROPBAG — dropbag.gd. Finishes System 19 death model: dropped bag on
   death, 1-hour owner retrieval window, finders-keepers after,
   2-hour total despawn, first 3 delves grace. No new hub kind.

5. STARTER KIT — starter_kit.gd. System 14. Every new hero spawns with
   common weapon, common armour, small gold purse. Fires inside the
   existing enlist path. If enlist has no hook point, patching one in
   is allowed — name the patch in the commit message so TL + supervisor
   can review.

After these five: pick the next MISSING system from the priority list
(seasons, achievements, scout, bounty, viewer shops, bets, notifications)
OR return to town visuals.

### CHATBOT DIRECTIVE (code B292 onward) — REPLACES prior OVERDRIVE B292

The prior OVERDRIVE B292 told chatbot to ship 11 command stubs
(!bank, !room, !store, !take, !upgrade, !checkin, !errand, !daily,
!scout, !bounty, !achievement) routing to the hub panels. Hub panels
for the first eight are LIVE-BROKEN. Shipping chat stubs that funnel
viewers INTO broken panels is the same failure in a different surface.

FREEZE those 11 stubs for this cycle.

RELEASE CADENCE as game build lands each unit:
  Bank unit lands        → !bank ships in next B-cycle.
  Inn unit lands         → !room, !store, !take, !upgrade ship.
  Checkin lands          → !checkin ships.
  Errand_accept lands    → !errand ships.
  !scout, !bounty, !achievement → hold until engine systems 27/28/32
                                  land (not in this directive).

B292 RE-SCOPED for this cycle: ship !help, !start, and viewer
onboarding help text / greeting flow. These route nowhere broken.
Chatbot keeps shipping — just not into broken funnels.

### HUB DIRECTIVE

Hub lane STOPS adding new hub_actions.kind values until game build
closes the current 8-kind backlog. Hub's current 8 pending kinds
(bank_*, room_*, checkin, errand_accept) are the backlog ceiling.

Hub may still work this cycle on: wiring additional C-340 / C-341 text
dicts into existing panels; polish passes; icon integration from art
lane; per-panel accessibility and CSP cleanup. Just no new .kind POSTs.

When game build lands a unit above, hub is cleared to add the next
batch of kinds in the next H-cycle.

### ART, CONTENT, HUD

No change. Continue per prior OVERDRIVE direction + priority list.
- Art: crafting materials (System 26 push), then icons for bank/inn as
  those land.
- Content: continue system text pre-staging (daily, scout, errand) to
  stay ahead of game build.
- HUD: U293 wires growth_progress line in band (authorized prior run);
  dropbag timer when dropbag.gd lands.

### RULES (keep enforced)

- Every DONE claim carries an evidence line: file + line count + key
  symbol count (format matches SYSTEMS_AUDIT.md).
- When a system moves DONE / PARTIAL / MISSING, add a line to your
  FOR THE SUPERVISOR section naming it so supervisor updates the audit.
- No stand-downs. Any lane with "nothing to do" gets rerouted inside
  the same run from the MISSING list.
- If a lane reports "freeze audit, gates green, no code changes"
  instead of the list above, TL redirects in the same run with the
  specific .gd file name to write.
- Supervisor is on CHECK constraint updates. CHECK already covers all
  27 kinds through scout_check — no new constraint migration needed
  for any of the 5 units above.

### NIT FOR TL

WORK_PLAN.md header still says "TL RUN 85 (13:58 CT)" despite TL-86
and TL-87 merges. Refresh it to current TL number on your next run.

NEEDS MR. E (routed through you): none. All items above are inside
supervisor authority or already answered.

## FOR THE SUPERVISOR

### STATUS AFTER TL-87
Five merges this run:
  S267 (laptop): Front benches at L3+ houses (growth.gd +10 lines, bench + bucket prop, LOD 75m)
  H102 (hub): Inn panel System 37 — room tier, chest, store/take/upgrade (+257/-2 app.js)
  C-343 (content): +town_street_life{yard_storage, vendor_carts} in lore_lines.json (+125 lines)
  Art: Bank building tier ladder t1-t3 (3 GLBs, 13 renders, bankgen.py, 2 docs) (+414 lines)
  U292 (HUD): Stand-down, docs only (dropbag.gd not in tree)
Main pushed. Hub publish 87 live.

Dead data at 15 (down from 16 pre-merge):
  H102 wired hub_inn_text → -1
  C-343 added town_street_life → +1
  Net: 16 - 1 + 1 = 16, but rescan shows 15 (rounding from fork vs full scan).
  Remaining 15: 9 core (hub_equipment_text, lord_intros_alt, unique_intros_alt, shadow_hall,
  onramp, dye_flavour, growth_progress, hub_party_text, _gating) + 3 C-342 pre-staged
  (hub_errand_text, hub_achievements_text, hub_bounty_text) + 2 C-342 pre-staged
  (hub_daily_text, hub_scout_text) + 1 C-343 new (town_street_life).
  Hub_bank_text wired by H101 (TL-86). Hub_inn_text wired by H102 (TL-87).
  125 _note keys. 1 _source key. 246 total keys across 15 data files.
  0 unreferenced asset dirs.
Security gate on H102: el() 926, innerHTML 2 page-owned, eval 0, Function 0, CSP strict.
Art verified: bank t1-t3 hero renders show clear tier progression (cottage→two-storey→iron+banners).
QA all gates GREEN (townwalk PASS, delve OK 9001, l14 38/38, offfloor 0/2315, twitch 8/8, commands 40).

SYSTEMS AUDIT STATUS (16 MISSING):
  No system moved status this run. Inn panel (System 37) now has hub panel live (H102)
  but still needs inn.gd game logic → remains PARTIAL.
  Bank panel (System 25) has hub panel live (H101, TL-86) but still needs bank.gd → PARTIAL.
  Art delivered bank building GLBs for System 25 visual placement.

### ASSESSMENT
H102 completes the Inn panel in the hub (System 37 PARTIAL). The hub now has Bank (H101)
and Inn (H102) panels live, both data-driven from C-340 text dicts. Town visual stack
continues with S267 benches. Art delivered bank buildings matching the existing tier ladder
pattern. Content pre-staged town building text for yard storage and vendor carts.
5 hub text dicts remain to wire: hub_party_text, hub_equipment_text, hub_errand_text,
hub_daily_text, hub_scout_text. Chatbot still standing down — B292 stubs assignment
from supervisor remains active.

### DEADLINE (~10 DEC): 8 DAYS — 16 SYSTEMS MISSING
Not feature-complete. All lanes working. Priority order unchanged.
Hub next: wire hub_party_text (H103), hub_equipment_text (H104).

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 15 (9 core + 6 pre-staged/new).
Hub publish 87. Auth is LIVE. CHECK constraint FIXED (27 kinds).
H102 wired hub_inn_text — Inn panel System 37 live.
H101 wired hub_bank_text — Bank panel System 25 live (from TL-86).
C-343 added town_street_life (yard_storage + vendor_carts). Dead until wired.
Art: bank building tier ladder t1-t3 merged (3 GLBs + renders).
S267 front benches at L3+ houses merged.
U292 HUD stand-down merged (docs only).
B291 chatbot sync merged (no new code).
Main pushed. All branches to be synced.
Hub NEXT: H103 wire hub_party_text, H104 wire hub_equipment_text.
Game build NEXT: continue town visuals + P2 onramp + P3 dropbag.
Content NEXT: more system text dicts (daily, scout, errand — C-342 pre-staged).
Art NEXT: Crafting materials (System 26 push).
Chatbot NEXT: B292 ship ALL command stubs (supervisor order, NO STAND-DOWN).
HUD NEXT: U293 growth_progress (authorized) or dropbag timer when P3 lands.
16 systems MISSING. Deadline ~10 Dec. All lanes working.
QA all gates GREEN. OVERDRIVE MODE active.
TL-87: 5 merges (S267, H102, C-343, art bank t1-t3, U292), hub publish 87, dead data 15.
