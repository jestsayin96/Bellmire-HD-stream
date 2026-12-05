# Bellmire HD - Supervisor Systems Audit

Refreshed 4 Dec 2026 (CT) post-TL-124, verified against engine: scripts/ has 69 .gd files; hub_actions.gd KINDS = 50; Supabase CHECK = 56 (50 + 6 historical). Method: grep of scripts/ per system, file line counts, KINDS list. Evidence is code presence, not a played run. The D3 playtest harness is the real verdict and has not run yet.

PDF rebuild deferred (reportlab install pending Mr. E approval). docs/SYSTEMS_AUDIT.pdf is the stale 2 Dec copy or absent; this .md is authoritative.

## 4 Dec Status Matrix

| # | System | Status | Evidence |
|---|--------|--------|----------|
| 1-7, 9, 10 | Rarity ladder, named weapons/armour/accessories, potion vials, weapon/armour variety, hero bodies, 12 creature bodies | DONE | Carried from 2 Dec; not re-audited this pass |
| 8 | Shield variety | PARTIAL | Models placed; shield logic still unverified |
| 14 | Starter Kit | DONE | starter_kit.gd (22 lines), 17 refs |
| 15 | Town Jobs (!errand) | DONE | errand.gd (164 lines), KIND errand_accept |
| 16 | Fishing economy | DONE | fishing.gd, angler.gd, data/fishing.json |
| 17 | Training Ground | DONE | training_ground.gd (183 lines), KINDs train, train_leave, train_lesson, train_graduate, train_skip |
| 18 | Quest Board | PARTIAL | KIND quest_accept; board size vs spec (10-15 rotating) unverified |
| 19 | Death Penalty | DONE | dropbag.gd (68 lines); 1-hour owner window not re-verified |
| 20 | Gold Sinks | DONE | gear.gd, viewer_shop.gd; hub gold-sinks panel (H125); viewer tax unverified |
| 21 | Viewer Profile (!me) | DONE | KIND hero; chatcmd.gd |
| 22 | Daily Check-in / Streaks | DONE | daily.gd (73 lines), KIND checkin |
| 23 | Community Boss Raid (!rally) | DONE | rally.gd (54 refs), KINDs rally_join, rally_leave |
| 24 | Retreat | DONE | retreat.gd (37 refs), KINDs retreat, retreat_cancel, retreat_status |
| 25 | The Bank | DONE | bank.gd (105 lines), KINDs bank_deposit, bank_withdraw |
| 26 | Crafting | DONE | crafting.gd (42 refs), KIND craft, data/recipes.json |
| 27 | Scouting | DONE | scout.gd (56 refs), KIND scout |
| 28 | Bounty Board | DONE | bounty.gd (83 refs), KINDs bounty, bounty_check, bounty_claim, bounty_abandon |
| 29 | Viewer Shops | DONE | viewer_shop.gd (191 lines), KINDs shop_open, shop_close, shop_stock, shop_unstock, shop_browse, shop_buy |
| 30 | Seasons and Prestige | DONE | season.gd (103 lines) |
| 31 | Spectator Bets | DONE | bets.gd (27 refs), KINDs bet_place, bet_check |
| 32 | Achievements / Titles | DONE | achievements.gd (211 lines) |
| 33 | Shared Dungeon Map | PARTIAL | Map tab on hub; town_nav.gd, 23 map refs in chatcmd.gd; shared-state depth unverified |
| 34 | Town Events | DONE | festival 65 refs in town.gd, raids.gd, rally.gd |
| 35 | Guilds (shared vault, reputation) | DONE | guild refs in chatcmd.gd, roster.gd, growth.gd; dual-guild via morality.gd |
| 36 | Hub Notifications | DONE | notifications.gd (188 lines), KIND notify_read |
| 37 | The Inn | DONE | inn.gd (143 lines), KINDs room_rent, room_store, room_take, room_upgrade |
| 38 | Tavern Games (!dice) | DONE | dice.gd, economy.gd |
| 39 | NPC Reputation | PARTIAL | Only 7 refs, all in roster.gd; silent discount unverified |
| 40 | Class Specialization | DONE | KIND specialize; roster.gd, chatcmd.gd |
| 41 | Encyclopedia and Crafting Hub | PARTIAL | bestiary.gd (875 lines), drops/materials/recipes json; hub display not confirmed by this audit |
| 42 | Party System | DONE | party_frames.gd; KINDs party_invite, party_join, party_leave; kick/disband unverified |
| 43 | Shadow Hall extras | DONE | KINDs shadow_duel, shadow_confiscate, shadow_job, shadow_status |
| 44 | Morality and Dual Guild | DONE | morality.gd (123 lines), shadow_hall.gd (248 lines) |

## Tallies (rows above, grouped rows count once)

- DONE: 28 of 33
- PARTIAL: 5 of 33
- MISSING: 0 of 33

Remaining PARTIALs are unverified depth, not missing systems: shield logic (8), quest board size (18), shared map (33), NPC reputation discount (39), encyclopedia display (41). Do not call the game done until the D3 playtest report says so.

---

# Historical record: 2 Dec 2026 original (preserved unchanged)

# Bellmire HD — Supervisor Systems Audit

Built 2 Dec 2026 after supervisor falsely claimed 'feature-complete' when 16+ of the 44-system design were not shipped. This is the honest state of the game. Read before telling Mr. E the game is done. Companion PDF: docs/SYSTEMS_AUDIT.pdf.

## 44-System Status Matrix

| #  | System                                              | Status  | Evidence |
|----|-----------------------------------------------------|---------|----------|
| 1  | Rarity hue ladder (454 icons)                       | DONE    | icons shipped, ladder tangerine/red |
| 2  | Named weapons wired from items.json                 | DONE    | wear cmd; items.json 107 weapons |
| 3  | Named armour wired from items.json                  | DONE    | 33 armour entries |
| 4  | Accessories with real models                        | DONE    | accessories dict in items.json |
| 5  | Potion vials (packs)                                | DONE    | potions.json wired |
| 6  | Weapon variety (packs)                              | DONE    | KayKit/Quaternius placed |
| 7  | Armour variety (packs)                              | DONE    | Quaternius bodies fitted |
| 8  | Shield variety (packs)                              | PARTIAL | models placed, logic unclear |
| 9  | Hero body refresh                                   | DONE    | KayKit heroes |
| 10 | 12 creatures own body                               | DONE    | ticked 17 Nov |
| 14 | Starter Kit                                         | MISSING | zero starter_kit refs |
| 15 | Town Jobs (!errand)                                 | MISSING | no errand cmd, no job.gd |
| 16 | Fishing Economy tuning                              | DONE    | fishing.gd + fishing.json |
| 17 | Training Ground (Floor 0)                           | MISSING | zero training_ground refs |
| 18 | Quest Board                                         | PARTIAL | 5 board + 17 starters (spec: 10-15 rotating) |
| 19 | Death Penalty (respawn + durability)                | PARTIAL | respawn=1, durability=6; dropped_bag MISSING |
| 20 | Gold Sinks                                          | PARTIAL | forge/repair/oil exist; viewer-tax unknown |
| 21 | Viewer Profile / Hero Card (!me)                    | DONE    | !me exists |
| 22 | Daily Check-in / Streaks (!checkin)                 | MISSING | zero !checkin refs |
| 23 | Community Boss Raid (!rally)                        | MISSING | zero !rally refs |
| 24 | Retreat (!retreat)                                  | MISSING | zero !retreat refs |
| 25 | The Bank (!bank)                                    | MISSING | zero !bank, no bank.gd |
| 26 | Crafting (!craft, recipes)                          | PARTIAL | recipes.json exists, zero !craft cmd |
| 27 | Scouting (!scout)                                   | MISSING | zero !scout refs |
| 28 | Bounty Board (!bounty)                              | MISSING | zero !bounty refs |
| 29 | Viewer Shops                                        | MISSING | zero viewer_shop refs |
| 30 | Seasons & Prestige                                  | MISSING | hub tab exists, no season.gd |
| 31 | Spectator Bets                                      | MISSING | zero bet refs |
| 32 | Achievements / Titles                               | MISSING | zero achievement refs |
| 33 | Shared Dungeon Map                                  | PARTIAL | map tab on hub |
| 34 | Town Events                                         | PARTIAL | festival=65, dragon=1, fire=5; no !rally raids |
| 35 | Guilds (shared vault, reputation)                   | PARTIAL | guild cmd + file; dual-guild missing |
| 36 | Hub Notifications                                   | MISSING | no notification system |
| 37 | The Inn (viewer rooms / storage tiers)              | MISSING | zero !room, zero !store |
| 38 | Tavern Games (!dice)                                | DONE    | 14 !dice refs |
| 39 | NPC Reputation (invisible loyalty)                  | PARTIAL | reputation in roster.gd; silent-discount unverified |
| 40 | Class Specialization (!specialize L10)              | DONE    | !specialize + paths cmd |
| 41 | Encyclopedia & Crafting Hub                         | PARTIAL | drops/materials/recipes json; display missing |
| 42 | Party System                                        | PARTIAL | !party=17, !solo=8; verify leave/kick/disband |
| 43 | Shadow Hall extras (PvP, confiscation)              | MISSING | blocked on System 44 |
| 44 | Morality & Dual Guild / Shadow Hall                 | MISSING | zero shadow_hall/morality refs in code |

## Tallies

- DONE: 13 of 31 (42%)
- PARTIAL: 10 of 31 (32%)
- MISSING: 16 of 31 (52% not shipped — this is NOT a finished game)

## Priority Order (Mr. E's standing rulings)

1. TOWN FIRST (sup-nov27-2304). Visual progression is fundamental.
2. ONRAMP (Systems 14, 15, 17) — floor-1 survivability day one.
3. DEATH MODEL completion — add dropped bag retrieval, repair-at-smithy, 1-hour owner window.
4. THE BANK (System 25) — gold sink + safety from death.
5. INN / VIEWER ROOMS (System 37) — !room, !store, 4 tiers.
6. MORALITY + SHADOW HALL (System 44) — dark guild loop, jail, dual quest boards. Shadow Hall UPGRADEABLE, placement needs room to expand.
7. DAILY CHECK-IN + STREAKS (System 22).
8. SEASONS (System 30).
9. ACHIEVEMENTS & TITLES (System 32).
10. CRAFTING (System 26) — !craft command, recipe chain.
11. REMAINING SYSTEMS from the Master Vision 80-system doc in its priority order.

## Rules this document enforces

- NEVER claim the game is 'feature-complete' or 'done' without reading this table first.
- NEVER stand a lane down just because TAKE THIS NEXT is empty. The TL lists what the TL knows, not the full backlog. If lanes have capacity and systems are MISSING, redirect them.
- NEVER tell Mr. E a system is shipped without an evidence line (file + symbol count).
- ALWAYS verify by reading scripts/, data/, and web/ app.js. The TL's FOR THE SUPERVISOR section is useful but not authoritative.
- ALWAYS map new work back to a numbered system from this table. If it doesn't fit a system, ask why it's being done at all.

## How to verify a system (code paths on jestai)

C:\hd adventure\jests-hd-medieval-adventure

- **Chat commands:** grep scripts/chatcmd.gd for '!<cmd>' and '"<cmd>"'. Count both.
- **Engine mechanics:** look for a dedicated .gd (e.g. bank.gd, dropbag.gd, season.gd).
- **Data layer:** check data/ for the relevant .json (drops.json, recipes.json, materials.json).
- **Hub UI:** grep bellmire-hub/web/app.js for tab/panel names and ACTIONS array entries.
- **Supabase side:** hub_actions.kind CHECK constraint must allow any new action kind. Current allowed: wear, dye, sell, buy, respec, reroll, specialize, party_invite, party_join, party_leave, enlist, hero, quest_accept.
- **Dead-data audit:** items in dead-data with 'Needs System NN' tell you what's blocked on which system.

## Revision

Revise whenever a system moves between DONE / PARTIAL / MISSING. Keep this file and docs/SYSTEMS_AUDIT.pdf in sync and in all 7 worktrees.
