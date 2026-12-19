# Full pass, 19 Dec (master prompt 3)

Work is committed locally on `laptop`, one or more commits per phase. Hub work is on `hub` (not deployed). Nothing
was pushed, no Twitch action was taken, and every test run used the test data folder with saving off.

**Verdict: every phase was worked and none meets the whole brief.** Movement, world, dungeon, colour and the exe are
in good shape. Armour, animation and combat are better but short of the bar.

| phase | verdict | key numbers |
|---|---|---|
| 1 movement | mostly pass | level 12: wall crossings 0, stuck 0, road share 89%; 0.12% of samples inside geometry; 2 raid leaders jitter |
| 2 world | pass | biome ring and moving fountain; about 22 extra draws, 4 fps at full overview |
| 3 dungeon | pass | way down goes down; all 10 floor-trap types fired |
| 4 colour | pass for creatures | 12 creatures, 83 minibosses, drake and grey blobs recoloured; props not audited one by one |
| 4b armour | partial | textured tiers with own outlines; see "still wrong" |
| 4c animation | partial (audit) | one wrong clip name fixed; stand-ins listed; state loops not recorded |
| 5 pets | partial | 20 pets: 0 stuck, 0 over 25 m, mean 2.2 m; 1.4% of samples inside geometry |
| 6 combat | partial | see `COMBAT_PLAN.md` |
| 7 skills | pass | 30 abilities, 30 fired with effect, data matches code; hub Skills tab |
| 8 graphics | partial | shadows, rim light, grade, quality switch; fps unchanged within noise |
| 9 executable | pass | `C:\hd adventure\builds\BellmireHD\BellmireHD.exe`, 1.45 GB, clean start, exit 0 |
| 10 full test | partial | see below |

## Phase 1. Movement
Measured with `tools/_p1_move.gd`, which builds its own solid map from the meshes, not the game's footprint list.
- **Before** (level 1, 1 min): 990 of 47,146 samples inside geometry, 2 wall crossings, road share 63%, 4 jitterers.
- **Causes:** gate towers and Menagerie pens had no footprint; routing cost grass and road the same; the enlarged inn
  and the level 12 market did not match their footprints (20 heroes trapped in the square); raid code and walk code both
  moved the same guards.
- **After:** level 1 (10 min): 186 of 446,831 inside, 0 crossings, 87.5% road, 0 jitter, 0 stuck. Level 12 (4 min, final
  code for walking): 235 of 189,052 inside, 0 crossings, 88.7% road, 2 jitter, 0 stuck.
- **Open:** not zero inside (wagons, a few code-built props). The final level 12 run was 4 minutes, not 10.
- **Benches:** one sitter a seat and facing were already in the code; I did not check the sit pose by eye.

## Phase 2. World
Fountain water flows, ripples and jets. New: snowy pine edge, flower meadow with standing stones, rocky hills, broken
watchtower, wayshrine, lone cabin, climbers' camp, animals in each; taller, more varied trees. Existing forest and marsh
kept. Screenshots were reviewed; no new water sound.

## Phase 3. Dungeon
A real stairwell with steps going down and a walk-down before the next floor (a dark slab under every floor had hidden
it). Traps existed but were thin dark plates: now each has a glowing ring, a warning click, a burst and "TRAP!"; added
poison vent and collapsing floor. Teleporters on 30/50/70/90 were already there and were not re-tested. No bet code
refers to traps.

## Phase 4. Colour
Sheets and table: `docs/colour_sheets/`. The "material is null" error from gear clearing is fixed; a few such lines
still appear in headless runs.

## Phase 4b. Armour and weapons
Sheets: `docs/gear_19dec/` (every calling, tiers 0-5, male and female, front, side, stream distance, idle pose).
Leather, mail, plate, engraved and scale surfaces; gorget, layered shoulders, chest gem, plume and shoulder blades by
tier; rarity is now a rim instead of painting the whole body; the great helm is rounded.
**Still wrong:** the helm still reads large and plain from the side; shoulder domes look ball-like side on; robe skirts
are smooth cones; the breastplate has a sculpted "muscle" shape; the new pieces were checked in idle only (not walk,
attack, sit or death); weapons, shields, cloaks and hats were not re-rendered in new sheets. Weapon fit test: 104 of 106
pass; the golden dagger's swing angle fails (86 degrees). No new cosmetics were put on sale.

## Phase 4c. Animation
`docs/ANIMATION_19DEC.md`, `docs/MIXAMO_SHOPPING_LIST.md`. No files were in `mixamo_in`.

## Phase 5. Pets
Both pet systems now follow the owner's own trail, rest when the owner sits and jump to them when left behind.
Catch-up jumps were frequent (91 in 4 min) before I made pets wait longer; the figure after that change was not
re-measured. Frame rate with 20 pets was not measured in this pass.

## Phase 6. Combat
`docs/COMBAT_PLAN.md` has the table and the per-floor numbers. Two decisions to check:
- **Mana was still on in the code** (`MANA_ON := true`) although cancelled. It is now off.
- **Paths now open at level 10, gifts at 10/15/20** (your brief). The code had 5/10/15, lowered on 13 Dec so abilities
  would show up. Heroes of level 5-9 who had chosen a path lose its gifts until 10. Two constants in `roster.gd` and
  `spec_levels` in `data/abilities.json` undo it.

## Phase 7. Skills
`data/abilities.json`, hub tab "Skills" (My Hero), bot answers ("what does a knight get"). Cooldown state for your own
hero is not shown live on the hub (the snapshot does not carry it); My Room has no separate ability list.

## Phase 8. Graphics
`docs/graphics_19dec/before_after.jpg`. High 99-117 fps against low 102-116 in those views. Weather particles did not
show in the comparison shots, so rain and snow looks are unjudged. Water foam, wind-moved trees, building weathering,
night windows and dungeon light shafts were not done.

## Phase 9. Executable
`docs/BUILD_EXE.md`. The build was checked for your Twitch and Supabase values: none are in it.

## Phase 10. Full test
| line | result | evidence |
|---|---|---|
| 1. town levels 1-12 | partial | all 12 built; 0 routed people inside walls (1 sample at level 6); fps 24 to 89 while stepping; 10 minute movement runs done at 1 and 12 only; NPCs and shops not clicked through |
| 2. rewards and Power-ups | partial | all 31 rewards and 18 Power-ups and follow, sub, resub, gift, raid, hype fed through the event handler; no script errors; surviving a reset and duplicates not tested |
| 3. hub | partial | Skills and Credits added and looked at; a full audit of every panel was not done |
| 4. dungeon | partial | floors 1, 10, 31, 50, 100 built with stairs and traps; fights on 1, 10, 25, 50; 30, 70 and 90 not run |
| 5. one-hour soak | pass on the bar; some jitter; frame rate low | level 12 held all hour: no crash, 0 script errors, 0 stuck, 19 people jittered at some point; see below |
| 6. fix and re-run | done for what failed | stuck heroes, footprints and fleeing-walker jitter re-run (the full hour was not repeated after the last fix) |
| exported exe | partial | start, town, quit, no script errors; the other lines were not run against the exe (it cannot be driven by the test scripts) |

### The one-hour soak
14 new test heroes plus those in the test folder, pets out, weather turning every 4 minutes, a reward or Power-up every
45 seconds (80 fired), windowed, town held at level 12 for all 60 minutes.
- No crash, 0 script errors, 0 stuck people.
- Frame rate: about 38 on average, falling from the low 40s early to low 30s late; worst single seconds 2.
- Memory 992 MB to 1101 MB, rising slowly as the town went from 80 to 97 people. Not proven to level off.
- 28 "material is null" lines and 97 "path abandoned" lines in the log.
- Jitter: 19 people shook about 1 m back and forth at some point, mostly fleeing during raids. Cause for those: a
  waypoint against a wall, where the step round the obstacle threw them past it. Fixed afterwards. On a raid-heavy
  5-6 minute run, jitterers went from 5 to 1 and stuck from 2 to 0; a 4 minute level 12 movement run then gave
  0 stuck, 0 wall crossings, 124 of 182,900 samples inside objects (was 235), 4 jitterers (was 2).
- **Still open:** a guard or the chief can shake during a raid fight; a far walker can briefly rock against a wall.
- A first hour run earlier only held level 12 for 19 minutes (the town was demoted at day change), so it is not counted.

Rewards in detail: most showed a Chronicle line or a reply. "Skip the queue", "Hero title", "Gift a cosmetic" and
"Merchant's ware" refunded, having been given no queue, title, name or merchant. Rename, coven, tavern, fetch, duel and
cry were held because that hero was busy. Offensive test text never appeared on screen, but the cry and rename attempts
were held rather than run, so the filter itself was not proven there. One Power-up was held.

## Hub files to deploy (branch `hub`)
`index.html`, `app.js`, `style.css`, `skills.js`, `data/abilities.js`, `data/credits.js`, `data/commands.json`.
Also fixed: a signed-in viewer was told they had no hero when sign-in finished before the town's data arrived.

## Not verified
- The exe's M panel and audio by hand; the exe with real Twitch config.
- Sound of anything new; trap click and burst were seen, not heard.
- Frame rate with OBS open.
- Anything against live Twitch.
- Whether the floor 25 and 50 wipes happen on the old code too.
- World reset keeping purchases (not run).
- A full hour after the last walking fix.
- Licences: `assets/gear/armour` origin unknown (left out of the exe); `assets/gear/custom` assumed your own.

## Gaps against the bar, worst first
1. Combat still reads as figures trading blows: no charge attacks or enemy families, no ragdoll, floating text does most
   of the work, and deep floors were not balanced.
2. Animation stand-ins (bow held like a pistol, one mining motion, one death); the 12 purpose-built creatures do not bend.
3. Armour is recoloured and decorated base clothing, not modelled sets; side views look weak.
4. Frame rate drops at the higher town levels (15,000 draw calls); building batching would be the first thing to try.
5. Buildings and ground look clean and flat: no weathering, window glow or wind in trees.
6. Town people stand or walk; little work, talk or trade is visible from stream distance.
7. The hub does not show your own hero's abilities in My Room or live cooldowns.
