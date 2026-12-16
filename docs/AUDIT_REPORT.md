# Audit report (brief: docs/GAME_MECHANICS_BRIEF.md, Dec 16)

Screenshots are in `renders/audit/` (not committed). Realistic bodies are the default since 2ab65959, so
they are what the shots show; one chibi spot-check is at the end. Taken with `tools/_audit.gd` inside a
normal launch with `JESTS_NO_TWITCH=1` (no chat, no hub publish).

## Part A

| item | verdict | what the screenshot showed |
|---|---|---|
| A1 town at tiers 1 / 5 / 9 / 15 | PASS | a1_aerial_*, a1_*_lv*, a1_*_top: hall, chapel, workshop, barracks grow with the level; nothing floating or buried |
| A1 b031 / b035 and two other lots | FIXED | the lots were bare: houses reaching a road were deleted; they are now stepped back (a1_b031_plan, a1_b035_plan). The other 13 bare lots are shop yards, cleared on purpose |
| A2 stalls look empty | FIXED | a2_stall_*: counters were 1-3 items sunk into the wood, 9 of 12 had no keeper; now stocked by trade, goods at the corners, keeper at each (the market-row slot excepted) |
| A2 grass through the square | FIXED | toon grass grew through the cobbles (mask only covered the old circle) |
| A2 NPC stalls opening/closing | N/A | `shop_life.gd` returns early: `NPC_ADVENTURERS` is false (FX-56, viewers are the only adventurers) |
| bubbles from far up | FIXED | a1_aerial_*: full-size bubbles buried the town; they now end at 95 m |
| A3 arena and rally | FIXED | a3_rally_*: 15 heroes on the sand, the beast holds the ring. Grass grew across the sand; every rally beast was a skeleton tagged "marrow hewer" (now the named lord's body) |
| A3 ore rocks, groves, camp work | PASS | a3_ore*, a3_job_*: miners and woodcutters swing, hunters and camp fighters strike. Heroes mine and chop with their own weapon, not a pick or axe |
| A3 bandit camps | FIXED | a3_campclose*: tents were flat brown prisms; now canvas tents with flaps, poles and pegs |
| A3 raid from a camp | PASS | a3_raid_march*: bandits run from the camp toward town |
| A3 Mire, woods, Old Footing, Shadow Guild, bridge, ford | PASS | a3_the_*, a3_bridge, a3_ford: all built, seated on the ground, roads meet them |
| A4 hostile packs vs heroes | PASS | a4_wolf_fight, a4_bear_fight: wolves and a bear close and strike; boar/bear savaging lines in the Chronicle |
| A4 shy and fantasy animals | PASS | a4_deer, a4_mammoth, a4_rhino. The bog brute is a flat glowing green by design; it reads as a solid block of colour |
| A4 hunting job credit | PASS | a3_job_hunt and Chronicle: "... errand, pockets Ng" (jobs pay on their timer, not per kill) |
| A5 stray and gate guards | FIXED | a5_stray_out / _fight* / _after: strays stopped 40 m short and were "cut down" by nobody; now they walk in, both sides swing |
| A5 post guards | FIXED | a5_post: a raid on the square pulled the scar pair off the door; they now stay |
| A6 E3PO falls and is carried | FIXED | a6_e3po_down*, a6_e3po_carry*: he drops; two bearers carry him to a gaol cell (before: he got up and walked off) |
| A6 gaol and Harbinger | FIXED | a6_jail: a solid roof hid the cells; the cells are now barred overhead and the prisoner shows |
| A6 script error in a raid | FIXED | "cast a freed object" in `raids._musters` |
| A7 crowd, trades, raid, delve, rally | PASS | a7_crowd*, a7_trade_*, a7_raid*, a10_delve*: realistic bodies throughout, no chibis among people |
| A7 live cosmetic purchase | PASS | a7_cos_before/after/back: hat, cloak, banner, pet, gloves all appear once the body refreshes (as a chat or hub buy does) |
| A8 spells and slams | FIXED | a8_*: all nine spells and eight slam effects draw; Divine Smite read as solid beige pipes, now a thin shaft of light |
| A8 white hex at the origin | PASS | a8_origin*: none |
| A12 day, night, rain, snow, storm, river | FIXED | a12_*: weather and water read; the square was nearly black at night, now lamped |
| A9 teleporter pads (one way up) | PASS | a9_pad, a9_pad_flash on floor 30; the pad logic only ever sends a party home |
| A10 dungeon floors and traps | PASS | a10_f10_*, a10_f30_*: themed floors, spikes and plates, the Pale Duchess at the floor-10 stair |
| A10 minibosses | FIXED | a10_mini_*: 14 spot-checked. `broodglut` and `lastcuff` stood in a T-pose; they now use the shared clips. The other models have no skeleton by design and breathe, lumber and lunge |
| A10 Gravewyrm, Mourncoil | PASS | a10_wyrms*: both stand, fly and attack. Both are very pale at distance (see B1) |
| A11 four panes, paid and ambient | FIXED | a11_panes, a11_paid, a11_raid: each "Now watching" chip had grown into a dark slab down a quarter of its pane; a long paid reason is cut with "..." on one line |
| A9 festival, caravan cargo, tavern, inn | FIXED | a9_festival_*, a9_cargo, a9_tavern: bunting, crowd and wagons read; grass grew through the tavern yard (now masked). The inn is the market tavern; there is no separate inn building |
| A13 frame rate, 1920x1080, four panes, vsync off | PASS | idle 99 (level 1) / 103 (level 9), rally of 15 heroes 137, festival 91, raid with 25+ raiders 72. 95 bodies at most: the town does not reach 100+ townsfolk at level 9. OBS load was NOT simulated. Single hitches of 170-480 ms when a raid or festival spawns (OPEN) |

## Part B

| item | verdict | notes |
|---|---|---|
| B1 small wyrms | DONE | ember, frost, bog, ash whelps: floors 10+, own breath, a line the first time each shows (b1_small) |
| B1 big wyrms | DONE | Emberdrake, Bog Wyrm, Ashwing, Stormwyrm: greater lords and rally beasts, each with its own breath / nova / summon (b1_big, b1_big_far). No `Dragon_Evolved` in the pack: one body |
| B1 dragon attack event | DONE | `scripts/dragon_event.gd` (b1_attack_*): every 45-70 min from town level 3, about 90 s, 40g each; delvers and the scar pair stay; nobody can die. `JESTS_DRAGON=1` calls one at boot |
| B3 chat bubbles | DONE | stable mood, quirk, like and dislike from the name; friends greet, rivals snipe, gossips repeat a real Chronicle line, nervous folk react to strays, the Harbinger and wyrms; heroes answer in a class voice; 535 lines in `lore_lines.json` "chat_bubbles" (b3_talk*) |

## Fit pass (Mr E, Dec 16: "armour, headwear, hats not covering; weapons badly placed")

Checked with large close-ups (`tools/_fit.gd` sets `head`, `hats`, `body`, `kit`, `walk`, `attack`, `cos` in `renders/fit/`).

| what was wrong | now |
|---|---|
| all 11 hat shapes floated; hair stood through; circlets were halos | `scripts/headwear.gd` measures each head with its hair and turns every hat to it |
| great helm rode high; horned helm perched with a bald nape | closed helm brow-to-chin with sight and breaths; horned helm covers skull and nape |
| hoods let the scalp and long hair through | hoods stood out 14 mm; hair hidden under shop hoods and coifs; heroes no longer get buns |
| mage/warlock cone floated | replaced by the fitted wizard hat |
| plate showed black under-cloth at hips, thighs and knees | hip tassets and knee wraps in the armour's metal (dye follows) |
| robe skirts read as a loose pale cone | darker skirt, belted at the waist |
| swords, axes, daggers jutted forward from the hip | hang point-down at the side; follow the hand in attacks |
| staffs and sceptres cut across the body | upright beside it |
| shields floated over the groin | out on the left side, face turned front-left |

Still imperfect: dark slivers can show behind the knee and at the collar; the crossbow is one-handed (no two-handed clip).
| B2 door guards | DONE | b2_post_12/23/relief: three at the post day and night, two braziers and a bench, the warm place rotates every 7 minutes; strays are fought there; delvers are never pulled up |
| B4 the Exchange | DONE (game) | `scripts/exchange.gd`: Factor's stall (b4_exchange), 6 listings, 7-day return, 10% tax, seller's share to their bank, `!exchange` chat command. `tools/_exchange_test.gd`: 21/21 pass. Gear is only a tier per slot, so a tradeable piece is an entry on `forged`; listing the piece that raised a tier gives the rise back |
| B4 hub rows | NOTE | the live `hub_actions` table only admits a fixed list of kinds, so the Exchange rides `shop_stock` / `shop_buy` / `shop_unstock` with `"at":"exchange"`; no database change needed |

## B5 (the Fixer Upper's list), checked against git log before doing anything

| item | state |
|---|---|
| hub map pins | already done (hub v93-v103) |
| creatures in hub bestiary and Bellmirebro | done (hub v97-v101); added wyrms (hub v106) and bot answers for wyrms, the dragon attack and the Exchange |
| location answers, place lore | already done (commits 05438d8f, 39df3546, 01f5e130, 853afc68) |
| hunting, mining, lumber, camp jobs credit | checked in A4 |
| hub buttons (stall, bounty, training, notices, retreat, shadow) | all present in hub app.js (not clicked against the live game) |
| hub phone layout | already done (hub v88, v90) |
| FX-9 B-E, FX-12 B, FX-13 B | names clamp, bunching reads 0 in the log, shops dressed, tiers rendered; miniboss poses fixed; frame rate needs no chunking |
| FX-11 C-E (loot, personality) | personality done in B3; the loot half was NOT revisited |
| hub lint | no lint tool in the hub worktree; `node --check app.js` passes |
| chibi spot-check (flags off, temporarily) | PASS | z_chibi_*: 97 of 97 KayKit, no script errors; flags put back to true |
