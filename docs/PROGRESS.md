## D302 — S303/S306 Rally subsystem attach (production fix) — 2026-12-05 04:32 CT
D1  S313  town.gd + growth.gd  gatehouse tier wiring — gate towers and spans now load town_gatetower_t{1,2,3}.glb and town_gatespan_t{1,2,3}.glb art meshes instead of procedural cylinders/cones/boxes; _tower(gate=true) instances t1 at construction, swap_gate_tier() replaces all gate art on tier change; growth.gd calls swap_gate_tier() alongside building tier swaps; spans positioned with yaw and x-scale per art doc; gate nodes excluded from wall_parts so material_override does not apply
D1  S312  growth.gd  building tier progression — special buildings (market_hall, stables, guild, bathhouse, mage_tower) now swap to t2/t3 art meshes as economy grows via _update_building_tiers(); follows lantern tier-swap pattern; market_hall naming mismatch handled with replace fallback

scripts/town.gd: 5-line Rally subsystem attach at lines 629-633, between
training_ground and bets blocks. Follows the Bets/Retreat/ViewerShop/ShadowHall
pattern already in _ready():

    var _RallyScript = load("res://scripts/rally.gd")
    rally = _RallyScript.new()
    rally.name = "Rally"
    add_child(rally)
    rally.call_deferred("setup", self)

Fixes production bug since S284: rally.gd (System 23, community boss rally)
existed as a complete subsystem class but town.gd never instantiated it,
so every rally_join/rally_leave action returned "The rally grounds are not
open yet." The var rally: Node declaration at town.gd:383 was already present.

Edit originally applied by S305 (03:16 CT) but bridge died before commit.
S306 verified edit on disk, re-merged origin/main (TL-130 zero-merge), ran
all gates.

Gates: parse 0 errors, offfloor OK 0/2018, twitch_parse OK 8/8,
delve_test OK 9001 frames. Townwalk timed out headless (known).

## D301 — D3 playtest harness scaffold (100/100) — 2026-12-04 23:25 CT

scripts/qa/playtest_harness.gd: D3 playtest harness scaffold tests all 50
hub_actions KINDS through the translate→decide→chat_line pipeline, offline
(no Supabase). Two phases: Phase 1 static translate() — validates every
KIND returns {line:}, {refuse:}, or bypass dict with correct keys. Phase 2
full decide() — builds FakeTown with Roster/Economy/ChatCmd, fresh hero per
KIND, verifies no SCRIPT ERROR and correct result shape (DONE for chat_line
kinds, REFUSED for missing-node bypass kinds).

Result: 100/100 PASS (50 translate + 50 decide), 0 SCRIPT ERROR.
docs/PLAYTEST_REPORT.md generated with per-kind markdown table.

FakeTown stub includes quest_accept() to handle quest_accept KIND dispatch
(hub_actions.gd:343 calls town.quest_accept directly).

Gates: parse 0 errors, offfloor 0 off-floor, twitch_parse OK 8,
delve_test rc=0 0 errors. Townwalk timed out headless (known).

## TL-124 — 4 merges, pub 125 LIVE — 2026-12-04 21:58 CT

Four merges to main:
- Laptop S299 (f1c8784e5): street_lantern_t1/t2/t3.glb mesh wiring in
  growth.gd — replaced ~18 lines procedural geometry with PackedScene
  instantiation from res://assets/props/street/street_lantern_t%d.glb.
  Added _lantern_nodes, _lantern_tier, _LANTERN_GLB. show_level() now
  calls _update_lantern_tier() on tier change. Also: lanterngen.py (258
  lines), 13 renders, TOWN_STREET_LANTERN_LADDER.md.
- Content C-376 (clean): _alt2 variant arrays for 12 thin dead-data pools
  in lore_lines.json — no_one_alt2, house_alt2, no_winner_alt2, etc.
  Pure additions under existing top-level keys; dead-data delta 0.
- Art market-hall (clean): town_markethall_t1/t2/t3.glb (290K/463K/719K),
  13 renders in renders/art/town/markethall_sig/, markethallgen.py (399
  lines), TOWN_MARKET_HALL_LADDER.md.
- Hub H137 (fdae2602e): panel polish — consolidated dark-mode CSS into
  unified html.watch selectors for viewer-shops, reputation, starter,
  gold-sinks panels. style.css?v=50. Count badges for Bets/Bounties/Events
  tabs in app.js (nBets, nBounty, nEvents textContent). index.html cache
  bust v=50 + badge spans.

Hub publish 125 LIVE (d8aa3d2e9, tree 8cb3bf3e24ac). Security gate PASS:
innerHTML at 2 page-owned sites (lines 260/306), 0 dangerous patterns,
1 CSP meta. Post-push verified: is-ancestor ✓, tree match ✓.

Dead data unchanged at 11. 5 guards PASS.

## D298 — market_carts wired (last town_* dead-data key) — 2026-12-04 20:22 CT

growth.gd: added "town_market_carts" to _FEATURE_KEYS (line 65-68, alphabetical).
The key's tiers[3] in lore_lines.json (C-368, line 27290) are now loaded by
_feature_text_ready() and emitted by _emit_feature_criers() on tier transitions,
same path as town_street_lanterns and the other 9 feature keys.
Dead data drops from 12 to 11 (1 town_* key eliminated: market_carts).

Gates: parse 0 errors, offfloor OK 0/2253, twitch_parse OK 8, delve OK 9001 frames.
Townwalk skipped (jestai too slow, same as S296/S297/QA).

﻿## TL-121 — 1 merge (art) + dead-data audit — 2026-12-04 18:58 CT
﻿﻿## TL-121 — 1 merge (art) + dead-data audit — 2026-12-04 18:58 CT

One merge to main:
- Art archery-range (da550bee0): town_range_t1/t2/t3.glb (87K/244K/630K),
  14 renders (front/side/back/hero per tier + side-by-side + top),
  rangegen.py (302 lines), TOWN_RANGE_LADDER.md (site_003, landmark "range",
  Z-up grid, 13×20m footprint). Pure additions: 19 new files, 0 modifications.
  Visual verification: side-by-side render confirms 3-tier progression
  (small practice yard → medium tower → large fortified compound).

Already merged by supervisor before this run:
- Laptop S296+S297 (5cb5530be): town_house_trim + audio wiring fixes.
- Content C-373 (01fda5f83): _alt pools for growth_tiers.
- Hub H134 (67854ea80): bet-state + event-kind icons.

Hub publish 122 LIVE (41127667f). gh-pages tree verified current at blob level.
Dead data at 12 (unchanged). 342 keys, 16 data files, 5 guards PASS.
KINDS 50. CHECK 56. ALIGNED.

- **D-S290 — town visual feature crier text wiring (8 town_* keys)** (4 Dec 2026, game build)
  - growth.gd: wired 8 town_* decorative feature content keys from lore_lines.json
    (town_chimney_smoke, town_door_awnings, town_front_benches, town_produce_displays,
    town_street_banners, town_street_lanterns, town_street_life, town_window_flower_boxes).
    Lazy-load via _feature_text_ready() matching S289 scaffold pattern.
    _econ_level tracks raw economy level before visual clamping. _econ_to_tier()
    maps economy level to tier 1-3 using _TIER_AT thresholds [1, 5, 9].
    show_level() now calls _emit_feature_criers() on tier transitions, emitting
    per-feature crier text from tiers[]{crier} to feed. town_street_life handled
    as compound key with sub-features (yard_storage, vendor_carts). 7 new vars/consts,
    5 new funcs (_feature_text_ready, _econ_to_tier, _emit_feature_criers,
    _emit_sub_crier + vars), show_level updated. +85 lines. Dead data wires 8 of 9
    unwired town_* keys (town_bank remains — building not yet in engine).
  - Parse: 0 errors. Town visual progression standing order item 4.

## TL-109 — 4 merges + hub publish 110 — 2026-12-04 07:58 CT

Four merges to main:
- S287 (laptop): viewer shops engine foundation (System 29) — viewer_shop.gd 191 lines,
  MAX_LISTINGS=4, MARKET_TAX=0.10, 1-9999g range. open/close/stock/unstock/browse/buy.
  hub_actions.gd KINDS 40->46 (+shop_open, +shop_close, +shop_stock, +shop_unstock,
  +shop_browse, +shop_buy). snapshot_pub.gd +34 lines (2 global + 5 per-hero shop fields).
  town.gd wired viewer_shop node after retreat.
- H122 (hub): viewer shops panel + TABS whitelist fix — paintViewershop() with
  SHOP_VS_TEXT from LORE_FROZEN.hub_viewershop_text (27 keys). Tab button, section,
  35 lines CSS (.vs-card, .vs-browse). Fixed TABS array: added "ency" + "viewershop"
  (35->37). app.js +130 lines, index.html +10, style.css +35. el() only, 0 innerHTML.
  Security PASS.
- C-362 (content): retreat_lines + stall_lines in lore_lines.json (Systems 24+29 words).
  6+8 subkeys with crier-style arrays and replies. 226 top-level keys. Dead until wired.
- Art Icons-19 (art): 8 starter kit icons (64x64 PNG) — kit_handed, kit_waiting,
  new_enlisted, potion_oil, step_delve, step_quest, step_return, step_wear.
  Wear-tracks-state pattern. 256px renders + web copies.

Hub publish 110 (gh-pages): viewer shops panel live.
Dead data 26 (was 23 at TL-108; H122 wired hub_viewershop_text -1, C-362 +retreat_lines
  +stall_lines +2, methodology delta +2 from prior cycle).
  Breakdown: 6 hub_*_text (reputation, specialize, gold_sinks, starter, fishing, lore) +
  9 town_* + 2 alt_intros + 1 scout_regions + 7 content (bet_lines, craft_levels,
  dye_flavour, notification_lines, rally_lines, retreat_lines, stall_lines) +
  1 strains._gating.
KINDS 46 (was 40; +6 shop). CHECK 46 (SV-121 migrated).
Plan synced to all 7 branches.

## TL-108 — 3 merges + hub publish 109 — 2026-12-04 05:58 CT

Three merges to main:
- S286 (laptop): retreat engine foundation (System 24) — retreat.gd 173 lines,
  COOLDOWN=300s, COST_PER_FLOOR=5g, MIN_FLOOR=2, request/cancel/status +
  pop_pending() for delve integration. hub_actions.gd KINDS 37->40
  (+retreat, +retreat_cancel, +retreat_status). snapshot_pub.gd +17 lines
  (6 retreat fields). delve.gd +20 lines (_floor_decision retreat hook).
  town.gd +6 lines retreat node wiring.
- H121 (hub): encyclopedia panel — paintEncyclopedia() with ENCY_TEXT from
  hub_encyclopedia_text (36 keys), sub-tabs Drops/Materials/Recipes,
  search bar, filter All/Known/Unknown, detail overlay. app.js +228 lines,
  index.html +10, style.css +27. 21 el() calls, 0 innerHTML. Security PASS.
  NOTE: "encyclopedia" NOT in TABS whitelist (35 tabs) — flagged for hub lane.
- Art Icons-18 (art): 8 icons — retreat_horn/rearguard/rout/safe (retreat),
  shadow_hall_1/2/3/job (shadow). 128px, wear-tracks-state pattern.

Hub publish 109 (gh-pages): encyclopedia panel live, 7-entry mktree,
  curl verified root+app.js+style.css+og.png all 200 OK.
Dead data 23 (was 23 at TL-107; C-361 +notification_lines, H121 -encyclopedia, net 0).
  Breakdown: 7 hub_*_text (viewershop, reputation, specialize, gold_sinks,
  starter, fishing, lore) + 9 town_* + 3 core + 3 content + 1 strains._gating.
KINDS 40 (was 37; +retreat, +retreat_cancel, +retreat_status).
CHECK 43 (SV-120). Migration 43->46 owed for 3 retreat kinds — flagged for supervisor.
Plan synced to all 7 branches.

## TL-101 — 3 merges + hub publish 102 — 2026-12-03 23:58 CT

Three merges to main:
- B298 (chatbot): hub-router stub rewords — store/take/upgrade in commands.json,
  chatcmd.gd HUB_ROUTE, COMMANDS.md. 48 commands unchanged.
- H114 (hub): commands panel — CMD_TEXT from LORE_FROZEN.hub_commands_text,
  CMD_GROUPS (48 commands / 7 groups), renderCommands() with search/filter/copy,
  el()-only DOM (1349 el(), 31 innerHTML page-owned). app.js v58, style.css v45.
  Security gate PASS.
- U302 (hud-ui): dropbag chip fix staged — HUD_GATE_U302.md stand-down log +
  _u302_bags.gd test harness. Patch ready, needs Godot verify.

Hub publish 102 (gh-pages 50d270c9d): commands panel live, 7-entry mktree,
  curl verified root+app.js+style.css+og.png all 200 OK.
Dead data 26 (was 27; H114 wired hub_commands_text, -1).


- S279 (2026-12-03T22:32:48-06:00) — crafting system foundation (System 26): crafting.gd 127 lines, wraps forge/armoury/brew/oil/repair, 7 craft stats per hero, hub_actions craft kind (22nd), all 5 gates pass, commit 870902480
## D-S278 — Achievements (System 32) foundation — 2026-12-03 21:17 CT

**New file: `scripts/achievements.gd`** (165 lines, class Achievements)

- 14 deed definitions: daily check-in (4), errands (3), prestige (3),
  morality (2), shadow hall (1), hidden (1).
- Per-hero tracking in `h["deeds"]` dict (deed_id -> earned timestamp).
- Auto-scan `check_all(user_id)`: compares hero stats to thresholds,
  awards newly-met deeds. Called every snapshot cycle.
- Title system: deeds can unlock wearable titles; `set_title()` / `available_titles()`.
- Recent deeds list (`h["deeds_recent"]`, last 5) for hub panel.
- `hero_snapshot()` + `deed_progress()` helpers for snapshot_pub.gd.

**Wiring:**
- `town.gd`: +1 var declaration, +5 lines setup (load + add_child pattern).
- `snapshot_pub.gd`: +14 lines — calls `check_all()` then publishes
  `deeds_earned`, `deeds_total`, `title`, `deeds_recent` per hero.

**Gate:** Parse 0 errors (RC 0). TWITCH_PARSE OK (8 checks).
  offfloor/townwalk timed out on material loading (no errors, same as S277).

# Build Progress

## D-2026-12-05 00:25 Game-Build S302

**S302 — D3 playtest harness Phase 3: chat_line()**

Extended `scripts/qa/playtest_harness.gd` (186 → 231 lines) with Phase 3
that exercises `town.chat_line()` through the real ChatCmd router for every
HubActions KIND:

- 11 "line" KINDs (enlist, hero, wear, dye, buy, respec, reroll, specialize,
  party_invite, party_join, party_leave) go through ChatCmd.handle() end-to-end
- 39 "bypass" KINDs are tagged as tested in decide() phase
- 1 KIND (sell) pre-refused by translate() before dispatch
- Added `_bypass_key()` helper to identify subsystem from translate dict
- Report header updated to "S302 Harness", writes 150 results (50 × 3 phases)

Result: **150/150 PASS** (50 translate + 50 decide + 50 chat_line)

Gates: parse 0/0, offfloor 0, TWITCH_PARSE OK 8, townwalk OK, delve OK


D-S276: morality + shadow hall foundation (System 44)
D-S277 | 2026-12-03 | seasons & prestige (System 30) foundation: season.gd (104 lines), deterministic epoch-based season clock, XP ↔ prestige banking, tier ladder, wired town.gd + snapshot_pub.gd (6 fields)
  - scripts/morality.gd: class Morality extends Node — score tracking
    (MIN -100 to MAX 100), alignment tiers (shadow/shady/neutral/good/virtuous),
    shadow hall join/leave, jail with severity-scaled duration.
  - town.gd: wired var morality: Morality, node setup after dropbag.
  - snapshot_pub.gd: _sheet() publishes morality, alignment, shadow_hall,
    jailed fields to hub profile.
  - Parse: 0 errors. Gate: clean headless.

- **D281 — System 28 (Bounty Board) engine foundation** (4 Dec 2026)
  - bounty.gd: 200-line foundation. 13-entry CATALOGUE across combat,
    delving, errands, crafting, scouting, daily. Daily rotating board of 4
    via Fisher-Yates with day seed. accept(), check(), claim(), abandon().
    Per-hero tracking: bounty_active, bounty_at, bounty_base, bounty_target,
    bounty_progress, bounty_total, bounty_last_claim. hero_snapshot() exports
    6 fields; board_snapshot() returns today's 4 entries.
  - town.gd: wired var bounty: Node, node setup after scout.
  - hub_actions.gd: 4 KINDS (bounty, bounty_check, bounty_claim,
    bounty_abandon), translate() + decide() dispatch.
  - snapshot_pub.gd: 6 per-hero bounty fields + bounty_board global block.
  - Parse: 0 errors. Gates: offfloor 0/2247, twitch OK, townwalk runs,
    delve OK.

- **D282 — System 36 (Hub Notifications) engine foundation** (4 Dec 2026)
  - notifications.gd: 125-line foundation. 15 notification types (level_up,
    item_found, death, achievement, bounty_done, bounty_failed, scout_done,
    craft_done, gold_earned, party_change, raid_survived, season_reward,
    quest_done, errand_done, general). push() / push_uid() append timestamped
    notes per hero (MAX_NOTES=50). mark_read() / mark_read_before() clear
    unread. hero_snapshot() exports notify_unread, notify_total, notify_recent
    (last 20). hub_mark_read() action-queue endpoint.
  - town.gd: wired var notifications: Node, node setup after bounty.
  - hub_actions.gd: 1 KIND (notify_read), translate() + decide() dispatch.
  - snapshot_pub.gd: 3 per-hero notification fields (notify_unread,
    notify_total, notify_recent).
  - Parse: 0 errors. Gates: offfloor 0, twitch OK, townwalk runs, delve OK.
- **C-358 — bounty board words (System 28)** (4 Dec 2026, content)
  - lore_lines.json: new top-level `bounty_board` (panel, tiers, stat_labels, game_lines, entries x13 keyed by bounty.gd CATALOGUE id; names match exactly) + `_note_c358`. 216 top-level keys. READ BY: nothing yet; dead until wired, on purpose (+1 dead data). Additive; every pre-existing key unchanged; no new data file. WORK_PLAN content row was stale (C-357 already landed), so took the next gap.

- **TL-104 — Five merges, hub publish 105, dead data 25** (4 Dec 2026 01:58 CT)
  - Merged: laptop S282 (notifications.gd System 36, 125-line foundation, 15 types,
    KINDS 28 notify_read, 3 snapshot fields), hub H117 (dice table panel 33 keys,
    0 innerHTML 26 el 12 clean), content C-358 (bounty_board lore System 28 catalogue),
    art notification icons (15 type PNGs), hud-ui U303 verify (season chip fit renders).
  - Dead data: 25 (was 26; H117 wired hub_dice_text -1, C-358 bounty_board false-positive
    +0 — string exists as snapshot field name). 11 hub + 9 town + 2 alt + 1 dye + 2 C-357.
  - PROGRESS.md assert: +16/-0. Plan synced 7/7.
- **D-S285 — spectator bets foundation (System 31)** (4 Dec 2026, game build)
  - bets.gd: new 127-line foundation for spectator betting. MIN_BET=5,
    MAX_BET=500, HOUSE_CUT=0.05, ROUND_TIMEOUT=300s, COOLDOWN=30s.
    open_round(), place_bet(), resolve(), check_bets(), hero_snapshot(),
    snapshot_data(), _process() timeout, _timeout() refund. Dict-based
    state: active["bets"], active["pool"], active["topic"].
  - town.gd: wired var bets: Node, node setup after training_ground.
  - hub_actions.gd: 2 KINDs (bet_place, bet_check), translate() + decide() dispatch.
  - snapshot_pub.gd: 1 global field (bet_round), 3 per-hero fields
    (bet_active, bet_option, bet_amount).
  - Parse: 0 errors. Gates: hub_actions 0, delve OK.
- **D-S286 — retreat engine foundation (System 24)** (4 Dec 2026, game build)
  - retreat.gd: new 173-line foundation for viewer-requested retreat. COOLDOWN=300s,
    COST_PER_FLOOR=5g, MIN_FLOOR=2. request(), cancel(), status(), pop_pending(),
    hero_snapshot(). Dict-based state: _state[uid] = {pending, last_request, floor_at}.
    Checks chat.away for scar presence, reads delve.floor_no for cost calc.
  - town.gd: wired var retreat: Node, node setup after bets.
  - hub_actions.gd: 3 KINDs (retreat, retreat_cancel, retreat_status), translate() +
    decide() dispatch bypassing chat_line.
  - snapshot_pub.gd: 6 per-hero fields (retreat_in_scar, retreat_ready,
    retreat_cooldown, retreat_cost, retreat_party, retreat_pending).
  - delve.gd: _floor_decision() checks retreat.pop_pending() before auto oil/HP logic.
    Viewer retreat honored between floors, says "[name] calls the retreat".
  - Parse: 0 errors. Gates: offfloor 0, twitch_parse OK.
- **C-361 — spectator bet words (System 31)** (4 Dec 2026, content)
  - lore_lines.json: new top-level `bet_lines` (open, placed, closing, result, payout, lost, house, no_winner, timeout, replies keyed by bets.gd error codes) + `_note_c361`. 223 top-level keys. READ BY: nothing yet; dead until wired, on purpose (+1 dead data). Additive; every pre-existing key unchanged; no new data file. WORK_PLAN content row was stale, so took the next gap.

- **D-S287 — viewer shops engine foundation (System 29)** (4 Dec 2026, game build)
  - viewer_shop.gd: new 191-line foundation for viewer marketplace. MAX_LISTINGS=4,
    MARKET_TAX=0.10, price range 1-9999g. open_shop(), close_shop(), stock_item(),
    unstock_item(), browse(), buy_item(). Dict-based state: _shops[uid] with
    shop_open, listings[], sales_total, gold_earned. Tradeable: potions, oil (integer
    consumables). 10% tax gold sink on each sale.
  - town.gd: wired var viewer_shop: Node, node setup after retreat.
  - hub_actions.gd: 6 KINDs (shop_open, shop_close, shop_stock, shop_unstock,
    shop_browse, shop_buy), translate() + decide() dispatch bypassing chat_line.
  - snapshot_pub.gd: 2 global fields (shops_open, shops_listings), 5 per-hero
    fields (shop_open, shop_stock_count, shop_listings, shop_sales_total,
    shop_gold_earned).
  - Parse: 0 errors. Gates: offfloor 0, twitch_parse OK, townwalk OK, delve OK.

- **C-362 — retreat & stall words (Systems 24+29)** (4 Dec 2026, content)
  - lore_lines.json: new top-level `retreat_lines` (subkeys: _note, paid, called, home,
    cancelled, replies) + `stall_lines` (subkeys: _note, open, closed, listed, sold,
    sold_seller, crier, replies) + `_note_c362`. 226 top-level keys. Tokens: {name}
    {gold} {item} {n} {secs}. READ BY: nothing yet; dead until wired, on purpose
    (+2 dead data). Additive; every pre-existing key unchanged; no new data file.
- **Art Icons-19 — starter kit icons** (4 Dec 2026, art)
  - 8 new 64x64 PNGs in assets/icons/starter/: starter_kit_handed, starter_kit_waiting,
    starter_new_enlisted, starter_potion_oil, starter_step_delve, starter_step_quest,
    starter_step_return, starter_step_wear. Wear-tracks-state pattern (sack→kit→lit door).
    256px renders in renders/art/hub19_icons/. Web copies in web/icons/starter/.
- **D-S288 — shadow hall extras (System 43)** (4 Dec 2026, game build)
  - shadow_hall.gd: new 248-line foundation for shadow hall PvP, theft, and jobs.
    DUEL_COOLDOWN=300s, DUEL_STAKE=50g (dice d20+level/3), CONFISCATE_CHANCE=0.35,
    CONFISCATE_JAIL=1.5 severity, JOB_COOLDOWN=180s, JOB_PAY 30-80g, JOB_SHIFT=-5.
    duel(), confiscate(), job(), status(), _resolve_uid() name lookup.
    hero_snapshot() (4 fields), snapshot_data() (2 global fields).
    Requires morality.gd (S276) for membership, jail, score shifting.
  - town.gd: wired var shadow_hall: Node, node setup after viewer_shop.
  - hub_actions.gd: 4 KINDs (shadow_duel, shadow_confiscate, shadow_job,
    shadow_status), translate() + decide() dispatch bypassing chat_line.
  - snapshot_pub.gd: 2 global fields (shadow_hall_members, shadow_duels_today),
    4 per-hero fields (shadow_duel_wins, shadow_duel_losses, shadow_jobs_done,
    shadow_confiscations).
  - Parse: 0 errors. LAST MISSING SYSTEM — all 43 systems now have engine code.
- **D-S289 — town_scaffolds content wiring (C-363)** (4 Dec 2026, game build)
  - growth.gd: wired town_scaffolds (C-363) from lore_lines.json into scaffold
    system. Lazy-load via _scaffold_text_ready() matching hour-cries pattern.
    _scaffold_line(kind, dir) picks random per-kind "up"/"down" crier text.
    show_level() now emits per-kind crier lines on scaffold raise (deduped by
    building kind); fallback to generic message if content not loaded.
    _process() emits per-kind "down" crier text only when last scaffold of that
    kind expires (no spam for multi-scaffold removals). 2 new vars, 2 new funcs,
    show_level and _process updated. +1339 bytes.
  - Parse: 0 errors. Town visual progression standing order item 4.

## HUD firing 2026-12-05 02:52 -06:00 - STOOD DOWN
WORK_PLAN TAKE THIS NEXT row 8: "HUD - standdown continues (U309)". No HUD item to pick up. Lock last line was IDLE 02:48 CT (QA tester); no Godot claim made, no code changes. Released/never held: lock untouched.
### D303 — S307 playtest_live_hour.gd (2026-12-05 05:19 CT)
- **Item**: S306-prep → S307: wrote `scripts/qa/playtest_live_hour.gd` (60-min live synthetic playtest harness)
- **What**: MainLoop script loads real Town.tscn, seeds 20 heroes, injects weighted-random viewer actions every 5-15s, snapshots state JSON + viewport capture every 60s, writes verdict markdown at T=60min
- **Key design**: extends SceneTree, 5-frame boot wait, KIND_WEIGHTS distribution (enlist 20, hero 15, buy 15, wear 10, party 10, specialize 5, etc.), STUB_ARGS from S302, error counting with verdict pass/fail logic
- **Gates**: offfloor ✓, twitch_parse 8/8 ✓, delve_test ✓, headless parse ✓

## HUD firing 2026-12-05 05:52 -06:00 - STOOD DOWN
WORK_PLAN (TL-131, 04:58 CT) HUD row: "Stand-down in effect, as supervisor directs." No HUD item handed out; nothing outside my seven files taken. Lock last line IDLE 05:20:40-06:00 (S307); no Godot claim made, no code changes. Lock untouched. Town level/progression display not started: no row authorizes it and the row says stand down.

### D308 — S308 FakeTown real subsystem attach (2026-12-05 06:35 CT)
- **Item**: S304: Instantiate all 14 gated subsystems in playtest_harness.gd
- **What**: Extended FakeTown inner class with 14 subsystem var declarations (bank, inn, daily, errand, morality, crafting, scout, bounty, notifications, training_ground, rally, bets, retreat, viewer_shop, shadow_hall). Added instantiation in _run() with setup() calls matching town.gd _ready() order. Morality before ShadowHall for dependency. Fixed Notifications type annotation (class_name not resolvable in inner class scope → load() pattern). Fixed pre-existing typo in viewer_shop.gd:191 (heros → heroes).
- **Result**: PLAYTEST_HARNESS OK 150 of 150. Zero SCRIPT ERROR, zero "not open yet" bypass failures. All 14 subsystems return real answers.
- **Gates**: parse 0 errors ✓, twitch_parse 8/8 ✓, townwalk rc=0 ✓, delve_test rc=0 ✓, offfloor NO VERDICT (known pattern)
- **Files**: scripts/qa/playtest_harness.gd (+2908 bytes), scripts/viewer_shop.gd (1-char typo fix)

### D309 — S309 Wire dormant audio voices (2026-12-05 07:20 CT)
- **Item**: Audio paths (D1) — wire dormant voice files into game code
- **What**: Townsfolk death cry: added `voice_sex() + "_death"` call in `_death_fx()` so defenders cry out when killed during raids. Uses existing `female_death_*.ogg` and `male_death_*.ogg` files (already in sfx.gd SETS, never called). Respects VOICE_GAP throttle to prevent sound spam during mass casualties. Animal wolf howl: added `"Wolf": "wolf_howl"` to animal.gd VOICE dict — Wolf is spawned in town (town.gd:4431) but had no voice entry; `wolf_howl_*.ogg` files already in sfx.gd SETS.
- **Gates**: parse 0 errors ✓, twitch_parse 8/8 ✓, townwalk rc=0 ✓, delve_test rc=0 ✓, offfloor rc=0 ✓
- **Files**: scripts/townsfolk.gd (+7 lines), scripts/animal.gd (+1 line)

### D311 — S311 Wire townsfolk hurt voice (2026-12-05 10:25 CT)
- **Item**: Audio paths (D1) — wire dormant hurt voice files into game code
- **What**: Townsfolk hurt cry: added `voice_sex() + "_hurt"` call in `_flash()` so defenders cry out when hit during raids. Uses existing `female_hurt_*.ogg` and `male_hurt_*.ogg` files (already in sfx.gd SETS at 0.12 master vol, never called). 40% trigger chance (lighter than death's 100%), -6.0 dB (quieter than death's -4.0). Respects VOICE_GAP throttle. Follows S309 death-cry pattern exactly.
- **Gates**: parse 0 errors ✓, twitch_parse 8/8 ✓, townwalk runs ✓, delve_test OK ✓, offfloor rc=0 ✓
- **Files**: scripts/townsfolk.gd (+7 lines in _flash())

### C391 — scout_regions _alt4 + craft_levels _alt3 (2026-12-05 13:40 CT)
- **Item**: CONTENT row, dead-data pool thickening (no new row; TAKE THIS NEXT said continue).
- **What**: scout_regions sent_alt4 and back_alt4, 3 lines each for all 8 regions (48 lines). craft_levels levels_alt3, 10 ranks with the same names as levels. _note_c391 added. Plain voice. READ BY: nothing yet.
- **Gates**: lore_lines.json, items, bosses, potions, drops all parse; every pre-existing key unchanged. No new data file.

## U314 stand-down 2026-12-05T14:54:24 -0600
HUD row in WORK_PLAN says stand-down / as supervisor directs. Town band (U217+) already live in hud_dock.gd. Headless parse of hud-ui: 0 script/parse errors. No code changes. Lock held 2026-12-05T14:52:49 -0600 to 2026-12-05T14:54:24 -0600.
