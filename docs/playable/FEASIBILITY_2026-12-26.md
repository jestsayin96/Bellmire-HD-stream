# Playable mode: feasibility audit, 26 Dec

Audit only. No game code, asset or save was changed. Line numbers are as of commit `c65e9ad2` on `laptop`.

## Summary

| stage | answer | rough size (Claude Code sessions) | confidence |
|---|---|---|---|
| 1. You walk, talk, shop and fight in the town | **Yes** | 17 to 24, every building walk-in (your choice, 26 Dec) | walking: fairly good; interiors: low until the first one is built |
| 2. A few viewers join you | **Maybe** | 14 to 22 more | low until a spike is done |
| 3. Rented dedicated server | **Maybe, later** | 6 to 10 more | low |
| Playing in a web browser | **No** | | the game is far too big for it |

**The good news**
- Your hero, their body, armour tiers, weapons and gold can be used as they are. No save format change for stage 1.
- Shops, bank, inn, jobs and quests already work as "hero X does Y". A player can call the same code.
- At street level the town looks good, and one player camera is cheaper to draw than your stream layout.

**The biggest problems**
1. **Buildings have no insides.** Behind every door is a bare box (see `ground_views.png`, "inside"). Doors are welded into the walls and do not open.
2. **There are no physics colliders.** Walking is stopped by flat rectangles on a map. Good enough to walk; not enough for jumping, stairs or arrows hitting walls.
3. **Combat is dice, not timing.** Blocking, dodging and aiming have to be built new.
4. **The world code is not split into "run the world" and "draw the world".** That split is most of the work for co-op.
5. **Video memory.** About 6 GB at full quality, on your PC and on every viewer's.

**Your decision (26 Dec): every building gets an inside.** See "Every building walk-in" below. It roughly doubles stage 1.

**Recommended order**
1. Stage 1, third person, fighting only in the town and meadow (not the dungeon).
2. Play it on stream and decide whether it is fun.
3. A two-week-style spike for co-op (one friend, walking only) before committing to stage 2.
4. Stage 3 only if stage 2 is popular.

## The eight questions

### 1. Player character

**Is there a player controller?** No. There is no `CharacterBody3D`, no physics body and no input map in `project.godot`. The only input is the flying camera, which reads W A S D, Q E, R T directly (`scripts/rts_camera.gd:214-226`). Play mode has to switch that off.

**Movement.** People are plain `Node3D`s. Useful pieces:
- ground height: `town.gd:1552` `height_at()`
- bridge decks as floor: `town.gd:123` `_decks`
- what is solid: `town.gd:2998` `add_solid()`, `:11191` `solid_at()`, then `keep_walkable()` which pushes a point out of a rectangle
- streets for AI only: `town.gd:10662` `route()`

**Collision.** Houses, walls, fences and props are flat rectangles. Recommendation: move the player against those rectangles, do not add a physics world yet. Consequences:
- A house is one box, so you cannot walk into porches or alcoves.
- **The front-door step is inside the house box** for some houses (found in round five). A player stopped by the box may not reach the door. Door prompts must work from a short distance.
- Fences became solid in round five. Gate openings need walking through by hand.
- The river is not in the solid list as far as I can see. AI stays out because its paths do. The player needs a "no walking into water" rule.

**Stairs, jumping, falling, swimming.** None exist. There is one jump clip and no swim clip. Stage 1 should have none of these.

**Body and animations.** Reuse the hero body: `universal_body.gd:162` `hero()` builds it, `dress()` (about line 310) puts on armour and weapons, so **yes, the same tiers as other heroes**. Clip names are mapped at `universal_body.gd:17-44`; the Mixamo-baked set loads at `:1413` (kept out of git, packed into the exe). I saw **no strafe or walk-backwards clips** in the list the code asks for, so the character should turn to face the way it moves.

### 2. Cameras

**Can a player camera live beside the director and panes?** Yes, as a separate mode. In play mode, suspend the pane layout (`scripts/spotlight.gd`, `_relayout` at 1060) and make the player camera current, the same way the flying camera does (`rts_camera.gd:54`). Showing the panes *and* the player view at once is possible later (the player view takes the director's slot) and costs more.

Watch out: 14 places ask "where is the current camera" to decide what detail to draw and which labels to show. A player camera gets that for free, but AI far from you will be drawn and animated more cheaply while viewers may be watching them in a pane.

**Audio.** Each pane camera is in a group called `ear_cams` and its viewport listens (`spotlight.gd:1001`, `:1089`; distance logic in `sfx.gd:440`). The player camera joins that group. In play mode the pane listeners should be off, or you hear fights across town.

**First person.** Two ways:
- **A. Use the full body, hide its head, put the camera at eye height.** About 2 sessions. Arms move with the normal clips, so swings will look odd at times.
- **B. Separate first-person arms and weapons with their own animations.** 5 sessions or more, and the animations do not exist yet (art cost).

Start with third person. Try A later.

### 3. Interaction

| thing | how heroes do it now | can a player call it? |
|---|---|---|
| any chat command | `town.gd:9990` `chat_line(id, name, "!...")` | yes, but it has chat cooldowns |
| hub buttons (bank, room, errand, craft, train, rally, shop...) | `hub_actions.gd` `decide()` (about line 419), list of actions near line 38 | **yes, best route** |
| bank | `bank.gd:43` `deposit`, `:70` `withdraw` | yes |
| inn | `inn.gd:52` `rent`, `:93` `upgrade`, `:105` `store_item`, `:142` `take_item` | yes |
| buying and selling | `roster.gd:611` weapon, `:702` armour, `:723` potion, `:758` goods, `:777` `sell` | yes |
| quests | `town.gd:7202` `quest_accept` | yes |
| doors | positions only (`plot["door"]`, `town.gd:9505`, `:9511`, `:11223`) | nothing to open |
| talking to people | one-line speech bubbles (`townsfolk.gd:668` `say_once`) | **no dialogue system exists** |

**Locked into the AI:** walking somewhere and then acting (`hub_actions.gd:764` `_walk_then`), market life (`shop_life.gd`), and the whole dungeon delve. For a player, `_walk_then` should be told "cannot walk", which already makes it act at once.

### 4. Combat by hand

**How it works now.** There are **two separate fight systems**:
- **Dungeon** (`delve.gd`): pick a target (`:1565`), fight loop (`:1654`, `:2094`), roll a d20 (`:792`), land the blow a moment later (`_strike` `:4263`, `_impact` `:3870`), spells (`:4110`).
- **Town raids** (`raids.gd`): `_engage` (`:1563`), damage on the same frame the swing starts, raiders kept as plain records (`:680`), `_hurt_raider` (`:1759`).

Nothing has hit boxes. Arrows and spells are pictures that go to a target already chosen. Mana is off (`roster.gd:426`).

**Can be shared with a player:** hero numbers (health, attack bonus, armour class, weapon dice in `roster.gd:385-500`), `monster.gd:1369` `hurt()` and `:1545` `die()`, spell effects and hand positions (`spells.gd`), health bars, damage numbers, sounds.

**Must be new:** click to swing with a reach-and-angle check; block (clips exist); dodge with a short safe window; aiming arrows and spells along the camera; a simple "monster chases the player" brain, because monster movement is driven by the dungeon and raid code, not by the monster itself.

**Not in stage 1: fighting in the dungeon by hand.** It is one shared, tightly scripted run with a party. Fitting a player into it is its own project.

### 5. Identity and saves

**Same hero record?** Yes. Heroes are stored by Twitch user id in `user://roster.json` (`roster.gd:20`, `get_hero` `:350`). Name, class, inventory and gold come with it. Death is not permanent: the hero wakes in town with worn gear and a dropped bag (`roster.gd:1340`).

**Stopping the AI and you fighting over the hero.** One flag, "a person is driving this hero":
- the hero's own thinking is skipped (`hero_body.gd:139` onward: raid muster, wandering)
- walking orders are ignored (`hero_body.gd:121` `go()`): delve, festival, errands, rally
- `!delve` and similar answer "that hero is out walking"

**Save risks**
- **Never run two copies of the game on the same save folder.** Each writes the whole roster; the last one wins.
- A prototype must be tested with saving off (`JESTS_NO_PERSIST=1`).
- Keep the player's position in a new small file, not in the roster.
- Fighting by hand can earn gold and experience faster than the AI does. That changes the viewer economy.

### 6. Performance

A short run today, test folder, saving off, level 12 town, 1600x900, **no panes, no OBS**, 66 people:

| view | frames per second | draw calls |
|---|---|---|
| high director view | 97 | 3,815 |
| third person in the square | 114 | 2,894 |
| first person in the square | 110 | 2,756 |
| first person down a street | 120 | 2,462 |
| facing / inside a house | 135 / 137 | 2,100 |
| from the far bridge toward town | 87 | 4,930 |

Nodes 55,812. Video memory 6.05 GB. Game memory about 1.07 GB. One 259 ms stall on entering the first first-person view.

**Do not compare these with your 54 fps stream figure.** The stream draws several panes and runs OBS. Each view was measured for only 5 seconds, with few heroes.

**Looks up close** (`ground_views.png`): streets, stalls, doors and roofs hold up well. Interiors are empty boxes. Speech bubbles and name tags are large and overlap at eye level, and the yellow rings under heroes look like game markers. Both need a "play mode" setting.

**Biggest risks:** stutter when turning quickly at street level; a crowded stream with many heroes; video memory with OBS; meadow grass (a 32 m ring around the camera, `town.gd:589`) when walking outside the square, not measured.

### 7. Co-op networking

Godot 4.7 has built-in multiplayer (over UDP, WebSocket or WebRTC). The game uses none of it today.

**Host decides everything** (server-authoritative): AI heroes, monsters, dice, damage, gold, items, saves, chat. A viewer's program only sends what they want to do ("move this way", "swing", "buy").

**Sent to viewers:** positions and facing (10 to 20 times a second, nearby people only), which animation is playing, what each body wears, and one-off events (hit, damage number, spell, death, speech). My estimate is 100 to 200 kbit/s upload per viewer. Not measured.

**The real work:** `town.gd` is about 13,000 lines that build the town *and* run it. A viewer's copy needs to build and draw it **without** running it. Whether two PCs build the identical town from the same save is **unknown**; that is the first thing to test.

**How many players?** Plan for **4** at first, perhaps 8 after tuning, while you stream. Guesswork until the spike.

**Joining by link or code**

| way | money | notes |
|---|---|---|
| direct connect | free | needs a router port opened and **shows your home address**. Not for a streamer |
| small relay you rent | about $5 to $12 a month | the game connects out to it; your address stays hidden |
| Steam (through a Godot add-on) | about $100 once per game on Steam | invites and relay included; viewers need Steam |
| Epic's online services | free | relay and lobbies; needs an add-on |

Prices are from memory, not checked today.

**Browser play is not possible** at this size: the exe is 1.5 GB and the town needs about 6 GB of video memory.

**What a viewer downloads:** a Windows program of about 1.5 GB, and a graphics card with roughly 6 to 8 GB unless a low-quality setting is built. **Cost to you:** your PC runs the world, the stream and the sync; money only for a relay.

**Licences before handing anyone a build.** `assets/local_only/` holds packs marked "forbid redistribution" (tavern, demo props, buildings) plus FX Pro sounds. Putting art inside a game is usually allowed, but giving viewers the game is distribution. **Read each licence again first.**

### 8. Twitch and secrets

**Never in a viewer build or the public repo:**
- `user://twitch.cfg`, and the `local/` folder
- `twitch_token.json` and `twitch_bot_token.json` (`twitch_eventsub.gd:27-30`)
- `supabase.json`, which holds the hub's **service key** (`snapshot_pub.gd:24-27`)
- the roster, its backups, and the `runtime*_snapshot*.json` files at the top of the project

The `user://` files are not packed into the exe, and `export_presets.cfg` excludes `local/` and the snapshot files. A viewer build should still be a separate export with chat, events and hub code switched off, and should be opened and checked before release.

**Joining without any secret:** the viewer's program shows a short code. They type it in your chat (for example `!link 4821`). The host sees which Twitch account sent it and ties that connection to their hero. No Twitch login and no key on their side, and no new channel-point reward. The code should expire in a few minutes and work once.

## Stage 1: single-player prototype

**You should see at the end:** start the game in play mode; you stand in the square as JestSayin96 in your own armour; walk and run with the camera behind you; houses, walls, fences and water stop you; press E at a townsperson to talk, at a shop, bank or inn to use it; fight a few monsters outside the gate with swing, block, dodge, bow and one spell; quit and your gold is as you left it. The normal stream mode works as before.

| step | what | files | sessions |
|---|---|---|---|
| 1 | play-mode switch; your hero marked as driven | new `scripts/player/player.gd`; small hooks in `town.gd`, `hero_body.gd`, `project.godot` | 1 |
| 2 | walk, run, collision, water, bridges | `scripts/player/` | 1 to 2 |
| 3 | third-person camera that pulls in from walls; audio; panes off; clean screen (no bubbles clutter, no rings) | new `player_camera.gd`; `rts_camera.gd`, `spotlight.gd` | 1 |
| 4 | "press E" prompts, a talk box with a few choices, door prompts | new `interact.gd`, `talk_ui.gd` | 1 |
| 5 | shop, bank, inn and jobs panels | new `shop_ui.gd`; calls `bank.gd`, `inn.gd`, `roster.gd`, `hub_actions.gd` | 1 to 2 |
| 6 | hand combat and a meadow training ground | new `player_combat.gd`, `training.gd`; small additions to `monster.gd` | 2 to 3 |
| 7 | tests, stutter check, your feedback | `tools/` | 1 |

### Every building walk-in

**What there is.** A level 12 test town has 128 house plots with a door (76 of one shape, 47 of another, 5 landmarks), plus the named buildings. Nobody can hand-make 128 rooms, so interiors are built from a few layouts and reused.

**How.** Press E at a door, short fade, you are in a room; press E to come out. The room is built away from the town and loaded only when you go in. The outside models stay as they are (their doors are part of the wall). You cannot see in through windows, and viewers' panes will not show you indoors unless that is added.

**Layouts.** About 20 kinds of building:

| group | buildings | how many layouts |
|---|---|---|
| homes | four house shapes | 4 layouts, 3 furnishing variants each |
| public | inn, chief's hall, bank, smithy, apothecary, chapel, barracks, guild, bathhouse, mage tower | 1 each |
| work | granary, windmill, watermill, workshop, sawmill, stables, market hall | 1 each, simple |

Stalls, the well, bridges, walls, docks, farms, the mine and the range stay as they are.

**Extra work, on top of the table above**

| step | what | sessions |
|---|---|---|
| A | doors, fade, room builder, walls you cannot walk through | 1 to 2 |
| B | **one tavern as the sample. You look at it before the rest** | 1 |
| C | home layouts | 2 |
| D | public buildings, with shopkeepers and the shop panels inside | 3 to 5 |
| E | work buildings | 1 to 2 |
| F | tests, frame rate and memory check | 1 |
| | **total** | **9 to 13** |

**Art.** The tavern pack and the props in the project cover tables, chairs, hearths, rugs, barrels, chests, beds and a bookcase. Chapel, bathhouse, mage tower and mills have little of their own; expect plainer rooms or new free art. The tavern pack is marked no-redistribution, so it needs the licence check before viewers get a build.

## Stage 2: co-op with a few viewers

**You should see:** you host, a friend starts the viewer program, types a code in chat, appears in your town as their own hero, walks beside you, and you both fight the same monsters.

| step | what | sessions |
|---|---|---|
| 1 | **spike:** do two PCs build the same town? one friend walking, positions only, over a relay. **Stop or go here** | 2 |
| 2 | split "draw the world" from "run the world" (`town.gd`, `townsfolk.gd`, `monster.gd`, `raids.gd`) | 4 to 6 |
| 3 | sync people, clothes, animations, events | 2 to 3 |
| 4 | joining: relay, lobby, `!link` code (`chatcmd.gd`, new `scripts/net/`) | 2 to 3 |
| 5 | viewer fighting that feels quick on a slow connection | 2 to 4 |
| 6 | viewer build, low-quality setting, licence check, testing with friends | 2 to 4 |

## Stage 3: dedicated server

**You should see:** the town keeps running with your PC off; you and viewers both connect to it.

| step | what | sessions |
|---|---|---|
| 1 | run with no screen. **Today this saves nothing:** a run without a display is treated as a test and saves are refused (`safe_file.gd`, `locked()`) | 1 |
| 2 | remove the world's reliance on a camera (detail levels, directors, panes) | 2 to 3 |
| 3 | move Twitch chat, events and hub to the server, with secrets kept only there | 1 to 2 |
| 4 | install, restart after crashes, backups, updates | 2 to 4 |

Cost: perhaps $20 to $60 a month for a machine with 4 to 8 processor cores and 8 to 16 GB memory, no graphics card. A guess; server load has not been measured. Your stream would then need a viewer program running on your PC to show the world.

## What the round-five leftovers mean here

| leftover | effect on this plan | fix first? |
|---|---|---|
| fences | now solid, so they stop a player too. The walk-through you saw was never reproduced | walk the gates during step 2 |
| doors | lined up, but they do not open and there is nothing behind them | **decide** about interiors first |
| door step inside the house box | a player may be stopped short of the door | yes, inside step 2 |
| camera blanks in panes | does not affect the player camera | no |
| combat facing | fixed for the AI; the player does their own | no |
| raid damage with no wind-up | **you cannot block or dodge a hit that lands instantly** | yes, before raids are playable (1 session) |
| most test scripts not running clean | changes to `town.gd` and `hero_body.gd` are hard to check | worth 1 to 2 sessions of clean-up before stage 2 |

## Your decisions

1. Third person only for now, with first person later?
2. ~~Do you want to walk inside buildings?~~ Decided 26 Dec: all of them.
3. Is the dungeon out of stage 1?
4. While you play, do the viewer panes keep running on screen, or is it your view only?
5. Should your hand-fighting earn gold and experience like other heroes?
6. If you are knocked down while playing, same penalty as now?
7. For co-op: are you willing to pay for a relay, or for Steam?
8. How many viewers at once would make co-op worth building?
9. Are viewers on weaker PCs important? (That means building a low-quality setting.)

## What I could not tell without building something

- Whether walking feels good with flat-rectangle collision.
- Whether every gate and doorway can actually be walked through.
- Whether two PCs build the same town.
- Frame rate with OBS, panes and a player camera together.
- Network load, player count and server load: all estimates.
- Whether the asset licences allow giving viewers a build.
