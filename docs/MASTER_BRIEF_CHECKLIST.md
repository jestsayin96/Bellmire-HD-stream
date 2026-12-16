# Master brief checklist (Dec 15-16 2026)

The full brief is in `docs/MASTER_BRIEF.md`. Resume at the first item not marked done. One commit per item, never push.
Verified: **eye** = seen in a screenshot, **log** = log or numbers only, **none** = not verified.

| Item | Status | Result | Commit | Screenshot |
|---|---|---|---|---|
| A1 villager close-up | done | eye: face, skin, cloth texture and hands read well front and side; Mr E still judges the look | 6e16c307 | renders/ubc/1_front_game_angle.png, 2_side_game_angle.png, 3_front_face.png, 4_side_face.png |
| A2 male/female variation | done | eye: man and woman, two hairstyles, three Peasant colourways; a small undershirt sliver shows at the man's neck | d55aeb68 | 5_male_female.png, 5b_third_colour.png |
| A3 idle/walk in motion | done | eye + log: both clips play, no T-pose, stance matches the source mannequin; walk 1.02 m/s (m) 1.07 (f), planted-foot slip 0.16-0.21 m/s when moved at that speed. In-game gait speed is wired with A4 | d003f146 | 10_mannequin_*.png, 11_walk_sheet.png, 11_*_walk.gif, 11_*_idle.gif |
| A4 roles, recolour, props | done | eye + log: 8 trades, man and woman; in the live town 25 people switch and work (chop, dig, pickaxe seen); walking matches KayKit behaviour | d003f146 | 12_roles_m.png, 12_roles_f.png, 12_role_sheet.png, 16_work_sheet.png |
| A5 beside hero, FPS | needs-Mr-E | log: 10 villagers 75 fps (KayKit 82), 130 villagers 53 (KayKit 66), none 82; live town 25 switched 84 vs 86. eye: villager reads small and slight beside the chibi hero: keep 1.0 or scale up? | b93fcbe6 | 6_hero_game_camera.png, 7_hero_zoomed.png, 7b_hero_zoomed_villager_x125.png, 8_crowd_*.png |
| A6 flag (stays off) | done | log: normal launch gives 0 realistic bodies, UBC_ON=1 gives 25. Flipping it is Mr E's call | 647364cb | 14_game_square.png |
| B7 hero held gear clipping | done | eye: knight, barbarian, rogue, ranger, mage at tiers 1/3/5 in 5 poses, front and back; shields clear capes, staff clears hat in idle/walk/cast | b5a84bda | renders/gear/sheet_*.png, mage_t5_staff.png |
| B8 lantern and mug grip | done | eye: miner, innkeeper, crier in idle, walk, drink, cheer; lanterns hang, mugs level and tip when drinking. Left-hand lanterns had been upside down | f9fc1182 | renders/gear/grip_sheet.png, grip_drink.png |
| B9 armourer rack | done | eye: rack moved from inside the price rack to a clear spot; swords blade-up and shields boss-out, no overlap | 1f9757e9 | renders/gear/rack_front.png, rack_quarter.png |
| C10 hero animations | done | eye: 5 classes, every clip at 5 moments, no T-pose or wrong weapon; log: no missing clips, max 0.12 m per-frame jump at transitions; fixed jog skate (Running_B played as 2.1 m/s, is ~3.3). Jog fix not judged by eye in motion | bb515430 | renders/anim/sheet_*.png |
| C11 monsters | done | eye + log: all 78 types spawned in idle/walk/attack/death; fixed most Quaternius monsters rendering one flat family colour. No type lacks a death (14 unrigged keel over and sink). Sizes sound; nothing proposed for removal | 05a7e052 | renders/mon/sheet_00..09.png, colour_a.png |
| C12 townsfolk/wildlife poses | done | log + eye: arms-up was Cheer on every trade bark (388 of 7500 samples, now 12, crier only); KayKit bodies had none of the trade clips and stood idle, now work; 3 animals with no death clip roll over | 395d829b | renders/anim/jobs_sheet.png, reindeer_sheet.png |
| D13 spells and effects | done | eye: 9 spells and 32 effect scenes; critical hit, energy hit, ground slam, parry flash, water impact etc had never shown on their target; now do. log: nothing left behind, about 0-5 ms average, first use up to 210 ms (shader compile) | 07728235 | renders/fx/sheet_0..6.png, early_sheet.png |
| D14 white hex flash | done | eye: old order bursts at the town centre when centre and target are both on screen; new order does not. The ward's hex look itself is unchanged | 9d22114e | renders/fx/origin_sheet.png |
| D15 weather, events, floor 30 | done | eye: day/night, 5 weathers, festival, fire, shockwave, lava, portcullis, loot, floor-30 pad and flash; fixed invisible snow/storm, dead shockwave, pad on the wall, dark coins, missing flash | e2bb0f8c | renders/events/sky_sheet.png, town_sheet.png, wave_sheet.png, dun_sheet.png, dun_fixed.png |
| E16 world labels and UI | done | eye: town bubbles down from 39 live to at most 4, spaced; corpses clean; numbers stepped. Status words in a very tight party can still touch | 943b7340 | renders/labels/before.png, after.png, numbers_status.png |
| F17 water texture | done | eye: ripples that run downstream, shallow margin; animals that stood submerged are moved out. The foam line is faint | d9a26577 | renders/ground/water_compare.png, water_after.png |
| F18 toon grass | done | log: median frame 21.6 ms off, 22.0 on at spacing 0.22, 21.2 at 0.30: under 3 ms, unchanged. eye: looks right; removed blades from swamp pools | 16a1d85c | renders/ground/sheet.png, fixed.png |
| G19 layout audit | done | log + eye: 125 buildings, no overlaps with each other or bad ground; town and 24 sites filmed. Gates and wall judged by eye only | 56583197 | renders/layout/sheet_town.png, sheet_sites_0..2.png |
| G20 specific layout checks | done | log: archery lane clear; b031 1.2 m and b035 0.3 m into road_006 (footprint). eye: Gaol, tower guards, hub fine | 61d85b8b | renders/layout/sheet_spots.png, sheet_fixed.png |
| G21 fix in scripts / list for Fixer | done | 3 trees cleared from roads, hub grass removed; 2 houses listed for data change | 61d85b8b, 9bf4b2b4 | docs/LAYOUT_AUDIT_FOR_FIXER.md |
| H22 soak, report, notify | done | log: 8 min, no script errors, median 63 fps | (this commit) | - |

## Notes and judgement calls
- Dec 15 23:30: the git index in this folder was stale (commits made elsewhere moved `laptop`), showing 129 false deletions. Every staged version was already in history. Backed the index up to the session scratchpad and ran `git reset` (index only).
- The user's Godot editor was already open and is left alone; test runs use a second instance, closed after each run. Frame rates are measured with the editor open.
- Renders under `renders/` are not committed.
- A2: the outfits are cut on different proportions from the Superhero base, so the villager runs on the outfit's skeleton; head, hands, eyes and hair bind to it. Ankle rotation is corrected.
- A3: Idle_Loop is a wide, fists-closed stance in the pack itself. Kept as specified; Mr E may prefer Idle_Talking_Loop (9_idles_0.png).
- A4: townsfolk.gd cannot be parse-checked alone (it needs the autoloads); verified by running the town with no script errors. UAL has no hoe/hammer clips, so smiths and woodcutters share TreeChopping.
- A4: townsfolk.gd cannot be parse-checked alone (it needs the autoloads); verified by running the town with no script errors. UAL has no hoe/hammer clips, so smiths and woodcutters share TreeChopping.
- A5: per villager about 0.05 ms of frame time at 130 on screen (KayKit about 0.023). Measured on synthetic walking crowds (no town AI), editor open, two runs plus a partial third. The town's [PROF] lines carry no FPS; FPS is the engine's frame count in the same log. Only the 8 trades switch (25 of about 130 people); guards, chief, healer and the rest stay KayKit.
- B7: in Cheer the tier-4/5 (custom model) staffs still turn head-down; see C10. Not checked: cosmetic hats, cloaks and banners bought from the shop.
- C10: walk clips measure ~0.67 m/s against the 0.8 the gait code assumes (about 16% slide, heroes and townsfolk). Left as is: the value was tuned earlier by its own tool and changing it alters every walker's cadence.
- C10: Cheer turns the custom-model staffs head-down for about a second. Left as is.
- C11: no hit clip on slime, risen bones, rat, spider, frog, snakes, wasp (the built-in flinch covers it). 'pink gel' is grey and purple in the source model. Posed stills, so walk/attack motion quality was not judged.
- C12: the KayKit trade motions are stand-ins (attack swings for hammer/chop/dig), as before 15 Dec. Sitting seen only as a pose, not on a bench. The newer KayKit rig cannot drive the townsfolk bodies (different bones).
- D13: the first-use hitch is not fixed (would need effects warmed up at load). laser_muzzle and pulse_impact are not used by the game. Sounds not checked.
- D15: stills, so stutter was not judged. Raid seen only through the chronicle and count (no heroes, so it ended at once). The Reeboo screen-effect pack is not installed where its files point; the shockwave is now the project's own shader. Town gate tier swap not filmed. Fallback lava (no local pack) is near-white.
- E16: judgement call: at most 4 town bubbles, 14 m apart, none beyond 75 m, crier exempt. Numbers are easy to change (townsfolk.gd BUBBLE_*). Stream-camera panes and flicker over time were not checked.
