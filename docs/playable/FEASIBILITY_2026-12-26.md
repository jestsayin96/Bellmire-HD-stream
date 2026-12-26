# Playable mode, World of Warcraft style: feasibility audit, 26 Dec

Audit only. No game code, asset or save was changed. Line numbers are as of commit `c65e9ad2` on `laptop`. This replaces the earlier first-person / Elder Scrolls version (still in git history).

Your decisions so far: third-person WoW style, no first person; every building gets a walk-in inside; cooldowns only, no rage or mana bar.

## One page

| stage | answer | rough size (Claude Code sessions) | how sure |
|---|---|---|---|
| 1. You play: town first | **Yes** | 10 to 13 | fairly good |
| 1b. then the dungeon | **Yes** | 2 to 4 | medium |
| 1c. then the rest of the building insides | **Yes** | 7 to 10 | low until the tavern is built |
| 2. A few viewers join you | **Maybe** | 14 to 22 | low until a two-PC test |
| 3. Server on your spare laptop (or rented) | **Maybe** | 5 to 10 | low; laptop not seen |
| Playing in a web browser | **No** | | |

**Good news, and a correction.** WoW style suits this game much better than hand-aimed combat, and much of it exists. This morning's audit said combat was only dice and that blocking and dodging had to be built. That was wrong: `scripts/combat.gd` already has class abilities with cooldowns, a 2 second global cooldown, threat, tanks, stuns and burns, telegraphed slams, block and dodge, and arrows with travel time. It only runs in the dungeon today.

**Biggest risks**
1. That fight code is tied to the dungeon run. The town needs an adapter so it can use the same code.
2. Each class has only **2** abilities. A hotbar of 4 to 6 needs new ones.
3. The code that builds the world also runs it. Separating the two is most of the co-op work.
4. Buildings are empty shells with doors that do not open.
5. Video memory: about 5 to 6 GB, on your PC and on every viewer's.

**Recommended order**
1. Stage 1 in the town: walk, target, fight, talk, shop, one tavern. Play it on stream and decide if it is fun.
2. Dungeon.
3. Two-PC walking test for co-op.
4. Remaining interiors, then co-op, then the laptop server.

## Progress

26 Dec: Stage 1 steps 1 to 3 are in (play-mode switch, WASD walking with walls, fences and water, orbit camera). Start with `PLAY.bat`. It runs on a copy of the live saves with Twitch and the hub off, and saves nothing. Not yet at that point: talking, shops, doors.

26 Dec, afternoon: step 7 is in (`scripts/player/services.gd`). E talks to townsfolk or uses the shop yards, the inn, a bank post and a job board post by the square; prices and rules are the town's own. Jobs are done by standing at the WORK HERE sign (about 25 seconds). Key 5 drinks a potion, kills pay first-floor gold and XP. The town automation now leaves the played hero alone. Nothing is kept after closing. Not yet at that point: doors and interiors, dungeon.

26 Dec, step 8: E at either tavern door goes into one furnished common room (`scripts/player/interiors.gd`, picture in `tavern_view.png`), waiting for your approval of the look before the other buildings. Check: `tools/_play_tavern_test.gd`. Check: `tools/_play_town_test.gd`.

26 Dec, later: steps 4 and 5 are in, and the fighting part of step 6. Four training creatures wait south of town. Tab or click to target, right click to auto-attack, keys 1 to 4 for the two class abilities, Second Wind and Sprint. Knocked out means waking by the square. Player-only numbers live in `scripts/player/arena.gd`; the stream game is unchanged. No XP, gold or loot yet. Checks: `tools/_play_fight_test.gd` and `tools/_play_test.gd`.

## The eight questions

### 1. Player character

**Is there a controller today?** No. No physics body, no input map in `project.godot`. The only input is the flying camera (`scripts/rts_camera.gd:214-226`), which play mode must switch off.

**Movement and collision.**
- Ground height: `town.gd:1552` `height_at()`. Bridge decks: `town.gd:123`.
- Solid things are flat rectangles: `town.gd:2998` `add_solid()`, `:11191` `solid_at()`, `keep_walkable()` pushes a point out.
- Recommendation: move the player against those rectangles. WoW-style walking needs no physics world.
- Fences are solid since round five. Gates need walking through by hand; the walk-through you saw was never reproduced.
- Some front-door steps are inside the house's rectangle, so door prompts must work from a short distance.
- The river does not appear to be in the solid list. The player needs a "no walking into water" rule.

**Stairs, jumping, swimming, falling:** none exist. Leave them out of stage 1 (one jump clip could be added for feel; there is no swim clip).

**Body and animations.** Reuse the hero body: `universal_body.gd:162` `hero()`, `dress()` about line 310. **Same armour tiers and weapons as other heroes.** Clip names: `universal_body.gd:17-44`; Mixamo-baked clips load at `:1413`. No strafe or walk-backwards clips are asked for, so those need adding, or the character turns to face its movement.

### 2. Camera

**Can it live beside the director and panes?** Yes, as a separate mode: suspend the pane layout (`spotlight.gd`) and make the player camera current, as the flying camera does (`rts_camera.gd:54`). Showing panes and your view together is possible later and costs frame rate.

**Walls.** The game already keeps a list of solid things with heights for camera use (`rts_camera.gd:831` `_house_rects()`: houses, towers, wall, large props) and a dungeon wall test (`:891` `_solid_at`). The player camera pulls in to the first solid thing between your head and itself, then eases back. It needs its own short minimum distance (the director's is 6 m, too far) and should fade your body when very close. Because it always looks at you, it cannot go blank the way a pane hunting for a subject can. The rectangles are coarse, so gatehouses and arches may pull it in too eagerly.

**Audio.** Panes listen through cameras in a group called `ear_cams` (`spotlight.gd:1001`, `:1089`; distances in `sfx.gd:442`). The player camera joins that group and pane listeners are switched off in play mode.

### 3. Interaction

| thing | how heroes do it | can a player trigger it? |
|---|---|---|
| hub actions (bank, room, errand, craft, train, shop) | `hub_actions.gd` `decide()` | **yes, best route** |
| jobs board, bounties | `hub_actions.gd:505-575`, `bounty.gd` | yes |
| quests | `town.gd:7202` `quest_accept` | yes |
| bank | `bank.gd:43`, `:70` | yes |
| inn | `inn.gd:52`, `:93`, `:105`, `:142` | yes |
| buy, sell | `roster.gd:611`, `:702`, `:723`, `:758`, `:777` | yes |
| chat commands | `town.gd:9990` `chat_line` | yes, but with chat cooldowns |
| doors | positions only (`plot["door"]`, `town.gd:9505`) | nothing to open yet |
| talking to people | one-line speech bubbles (`townsfolk.gd:668`) | **no dialogue window exists** |

**Locked into the AI:** walking somewhere and then acting (`hub_actions.gd:764` `_walk_then`), market life (`shop_life.gd`), and the dungeon party's decisions.

### 4. WoW-style combat

**Today there are two fight systems.** The dungeon (`delve.gd` with `combat.gd`) is rich. Town raids (`raids.gd:1563`, `:1759`) are simple and do not use `combat.gd`.

| WoW feature | what exists | what is needed |
|---|---|---|
| click or Tab targeting | nothing for a player | pick by click and nearest-in-front; ring under target |
| target frame, nameplates | name labels (`monster.gd:732`), health bars (`health_bar_3d.gd`), state tags (`combat.gd:337`) | a target frame; show plates by distance; hide clutter |
| hotbar 1 to 0 | nothing | new bar with cooldown sweeps and key bindings |
| ability cooldowns, global cooldown | yes (`combat.gd:58-76`, 2 s) | you press instead of "first one ready"; WoW is nearer 1.5 s |
| auto-attack | hero swing loop inside `delve.gd` (about line 2275) | a player version with a swing timer |
| cast bars | casters have cast times (`delve.gd:3939`) | show yours; moving cancels |
| range and facing | rough range only (`combat.gd:87`); heroes auto-turn | proper "out of range" and "not facing" checks |
| threat and aggro | threat with a tank bonus (`combat.gd:170-190`) | monsters outside the dungeon need a simple notice, chase and give-up brain |
| block, dodge | automatic on a miss (`combat.gd:193`) | nothing: that is how WoW does it |
| telegraphs | slams and charges (`combat.gd:294`, `:506`) | nothing for stage 1 |

**Resource.** Mana is off (`roster.gd:426`, your 19 Dec ruling). **Cooldowns only costs nothing extra** and is what I recommend. A resource bar for the player only (rage, energy or mana) is 1 to 2 more sessions plus tuning, and risks the AI and player classes feeling different.

**Can the hub's ability data drive the hotbar? Yes.** `data/abilities.json` is the source; the hub's `abilities.js` is generated from it. Each ability already has name, level, cooldown, kind, power, effect, sound, radius, status and text. Still missing: icon, range, cast time, facing. Extra fields should not disturb the hub.

**But there are only two abilities per class** (learned at levels 1 and 4). A six-slot bar could be: your 2 abilities, 2 new ones, a potion, and one utility such as a sprint. Casters can also use their spell list (mage: bolt, fire, chain, meteor). New abilities get written for your class first, not all sixteen.

**Shared with AI heroes and monsters:** hero numbers (`roster.gd`), `monster.gd` `hurt()` and `die()`, `spells.gd` effects, `combat.gd`. Changing numbers there changes the stream game too, so player-only tuning must be kept separate.

### 5. Identity and saves

**Same hero record? Yes.** Heroes are stored by Twitch ID in `user://roster.json` (`roster.gd:20`, `get_hero` `:350`): name, class, inventory, gold. Knock-out already wakes you in town (`roster.gd:1340`).

**Stopping the AI and you fighting over it:** one flag, "a person is driving this hero". The hero's own thinking is skipped (`hero_body.gd:139`), walking orders are ignored (`hero_body.gd:121`), and `!delve`, errands and the like answer "that hero is out walking".

**Save risks**
- Two running copies on one save folder: each writes the whole roster and the last one wins. Never allow it.
- Test with saving off (`JESTS_NO_PERSIST=1`).
- Keep your position and hotbar layout in a new small file, so the roster format does not change.
- Playing by hand may earn gold and experience faster than the AI, which changes the viewer economy.

### 6. Performance

Your stream figures: about 54 fps, 51,000 nodes, 5 GB video memory. A short test-folder run today without panes or OBS (level 12 town, 1600x900, 66 people, 5 seconds per view):

| view | frames per second |
|---|---|
| high director view | 97 |
| third person in the square | 114 |
| eye level down a street | 120 |
| from the far bridge toward town | 87 |

About 55,800 nodes and 6 GB video memory in that run. These are not comparable with your 54: no panes, no OBS. One view instead of several panes should be cheaper.

**Cost drivers at ground level:** long views (the far bridge was worst); shadows reach 80 m (`graphics.gd:17`); distant scenery is cut at 180 to 320 m; the grass ring around the camera (`town.gd:589`) was not measured while moving.

**Close up** (`ground_views.png`): streets, stalls, doors and roofs hold up. Interiors are empty. Bubbles and name tags are too large and overlap, and the yellow rings under heroes look like markers. First person is dropped, so fine detail at arm's length matters less.

**Biggest risks:** stutter when spinning the camera quickly; a busy stream with many heroes; video memory with OBS; interiors adding memory (load one only when you are in it).

### 7. Co-op

Godot 4.7 has multiplayer built in. The game uses none of it today.

**The host decides everything:** AI heroes, monsters, rolls, damage, gold, items, saves, chat. A viewer's program only says what they want ("move", "target", "use slot 3"). WoW-style combat copes with internet delay far better than aimed combat.

**Sent to viewers:** positions and facing 10 to 20 times a second for nearby people, animation, clothes, and events (hit, damage number, cast, death, speech). My estimate is 100 to 200 kbit/s of upload per viewer. Not measured.

**The real work:** `town.gd` (about 13,000 lines) builds the town and runs it in one. A viewer's copy must build and draw it **without** running it. Whether two PCs build the identical town from the same save is unknown, and is the first thing to test.

**Players:** plan for 4, perhaps 8 after tuning, while you stream. A guess until tested.

| joining by | money | notes |
|---|---|---|
| direct connect | free | needs a router port and **shows your home address**. Not for a streamer |
| small rented relay | about $5 to $12 a month | your address stays hidden |
| Steam (through a Godot add-on) | about $100 once per game | invites and relay; viewers need Steam |
| Epic's online services | free | relay and lobbies; needs an add-on |
| rented server running the world | about $20 to $60 a month | see stage 3 |

Prices are from memory, not checked.

**Browser play is not possible:** the program is about 1.5 GB and needs several GB of video memory.

**A "link":** a web page or `bellmire://` link that opens the already installed viewer program, carrying a join code. A link alone cannot run the game.

**Viewer downloads:** a Windows program of about 1.5 GB, and a graphics card with about 6 GB or more unless a low setting is built. **Your cost:** the host machine's load and upload; money only for a relay or server.

**Before giving anyone a build:** `assets/local_only/` holds packs marked "forbid redistribution" (tavern and others) plus sound packs. Read each licence again first.

### 8. Twitch and secrets

**Never in a viewer build or the public repo:** `user://twitch.cfg`, the `local/` folder, `twitch_token.json`, `twitch_bot_token.json` (`twitch_eventsub.gd:27-30`), `supabase.json` with the hub's **service key** (`snapshot_pub.gd:24-27`), the roster, its backups, and the `runtime*_snapshot*.json` files.

Make the viewer build a separate export with chat, events and hub code switched off, and open it to check before release.

**Joining with no secret:** the viewer's program shows a short code; they type `!link 4821` in your chat; the host sees which account sent it and ties that connection to their hero. The code works once and expires in minutes. No new channel-point reward.

## Stage 1: you play

**What you should see at the end:** start play mode and stand in the square as your own hero in your own armour. WASD moves, holding the right mouse button turns the camera, the wheel zooms, and walls pull the camera in. Tab picks a monster outside the gate and a target frame appears. You auto-attack and use 4 to 6 hotbar slots with cooldown sweeps. The monster notices you, chases and can knock you out. You talk to a townsperson, buy at a shop, open the tavern door and go in. Quit, and your gold is as you left it. The normal stream mode is unchanged.

| step | what | files | sessions |
|---|---|---|---|
| 1 | play-mode switch; your hero marked as driven | new `scripts/player/player.gd`; hooks in `town.gd`, `hero_body.gd`, `project.godot` | 1 |
| 2 | WASD, collision, water, bridges, gates | `scripts/player/` | 1 to 2 |
| 3 | orbit camera, wall pull-in, audio, panes off, clean screen | new `player_camera.gd`; `rts_camera.gd`, `spotlight.gd` | 1 |
| 4 | targeting, nameplates, target frame | new `targeting.gd`, `hud.gd`; `monster.gd` | 1 |
| 5 | hotbar, global cooldown, auto-attack, range and facing; reuse `combat.gd` in town | new `hotbar.gd`, `player_combat.gd`; `combat.gd`, `data/abilities.json` | 2 |
| 6 | monster brain and a training ground | new `monster_brain.gd`, `training.gd` | 1 |
| 7 | talk window, shop, bank, inn, jobs | new `interact.gd`, `talk_ui.gd`, `shop_ui.gd`; calls existing code | 1 to 2 |
| 8 | doors, fade, one furnished tavern **(you approve its look)** | new `interiors.gd`, `door.gd` | 1 to 2 |
| 9 | tests, stutter check, your feedback | `tools/` | 1 |

**1b. Dungeon** (2 to 4 sessions): you go down as a one-person party. Same floors and monsters; the game stops choosing your moves (`delve.gd` about line 2142). The floors are laid out on a grid, so walls are easy. Balance for one player needs tuning. Files: `delve.gd`, `dungeon_hd.gd`, `scripts/player/`. Unknown: whether your run and a viewer party's run can be open at once without trouble.

**1c. All other buildings** (7 to 10 sessions): a level 12 test town has 128 house plots with doors, plus named buildings. Nobody can hand-make that many rooms, so about 20 layouts are reused:

| what | sessions |
|---|---|
| 4 home layouts, 3 furnishings each | 2 |
| inn, hall, bank, smithy, apothecary, chapel, barracks, guild, bathhouse, mage tower | 3 to 5 |
| granary, windmill, watermill, workshop, sawmill, stables, market hall | 1 to 2 |
| checks, frame rate and memory | 1 |

Rooms are loaded when you enter; outsides stay as they are. Chapel, bathhouse, mage tower and mills have little furniture of their own.

## Stage 2: co-op with a few viewers

**What you should see:** you host; a friend starts the viewer program, types a code in chat, appears as their own hero, walks beside you, and you fight the same monsters with shared threat.

| step | what | files | sessions |
|---|---|---|---|
| 1 | **two-PC test:** same town? one friend walking over a relay. **Stop or go here** | new `scripts/net/` | 2 |
| 2 | split "draw the world" from "run the world" | `town.gd`, `townsfolk.gd`, `monster.gd`, `raids.gd`, `delve.gd` | 4 to 6 |
| 3 | sync people, clothes, animations, events | `scripts/net/` | 2 to 3 |
| 4 | joining: relay, lobby, `!link` | `chatcmd.gd`, `scripts/net/` | 2 to 3 |
| 5 | viewers' hotbar and targeting over the network; party frames, healing threat | `scripts/player/`, `combat.gd` | 2 to 4 |
| 6 | viewer build, low setting, licence check, friends test | `export_presets.cfg`, `graphics.gd` | 2 to 4 |

## Stage 3: server on the spare laptop or rented

**What you should see:** the world runs on the other machine; your main PC and viewers both join as players, and your stream shows your own view.

| step | what | files | sessions |
|---|---|---|---|
| 1 | run with no screen. **Today that saves nothing:** a run without a display is treated as a test and saves are refused | `safe_file.gd` `locked()` | 1 |
| 2 | remove the world's reliance on cameras (detail levels, directors, panes) | `town.gd`, `spotlight.gd` | 2 to 3 |
| 3 | move Twitch chat, events and hub to the server, secrets kept only there | `twitch_*.gd`, `snapshot_pub.gd` | 1 to 2 |
| 4 | move the save once, restart after crashes, backups, updates | new tools | 1 to 4 |

Only one machine may ever hold the live save. The laptop's memory and processor decide whether it can do this; I have not seen it. A server with no screen should not need a strong graphics card, but that is not tested.

## Round-five leftovers

| leftover | effect here | fix first? |
|---|---|---|
| fences | solid now, so they stop you too | walk every gate in step 2 |
| doors | lined up, but do not open and have nothing behind them | step 8 and 1c |
| door step inside the house rectangle | you may be stopped short of a door | yes, in step 2 |
| camera blanks and in-wall shots | the player camera has its own simpler rule; director panes are separate | no |
| combat facing | fixed for AI; the player needs a facing check | part of step 5 |
| raid hits with no wind-up | fine for WoW-style melee; matters only if raids get "move out of it" attacks | no |
| many test scripts not running clean | changes to `town.gd` and `delve.gd` are hard to check | 1 to 2 sessions of clean-up before stage 2 (not counted above) |

## Your decisions

1. ~~Rage or mana bar?~~ Decided 26 Dec: cooldowns only.
2. Shall I propose two new abilities for your class, or do you have ideas?
3. Hold the right mouse button to turn the camera, as in WoW?
4. Dungeon right after the town, before the other interiors?
5. While you play, do the viewer panes stay on screen, or only your view?
6. Should your own play earn gold and experience like other heroes?
7. Knocked out while playing: same penalty as now?
8. Pay for a relay or Steam for co-op?
9. How many viewers at once makes co-op worth it?
10. What processor, memory and graphics does the spare laptop have?
11. Do viewers on weak PCs matter enough to build a low setting?

## What I could not tell without building something

- Whether walking and camera pull-in feel good on flat rectangles.
- Whether every gate and doorway can be walked through.
- How cleanly `combat.gd` works outside the dungeon.
- Frame rate with OBS and your view together.
- Whether two PCs build the same town.
- Network load, player count, laptop or server load: all estimates.
- Whether the asset licences allow giving viewers a build.
