# Bellmire HD: port plan, Godot to Unity

Written 29 December 2026. The Godot game (`jests-hd-medieval-adventure`, branch `laptop`) stays live and
untouched until Mr E says Unity has caught up. Target: MMO-level third-person feel with **the dungeon as the
core** and the town as the hub.

**Not yet in hand:** `Unity_Free_Assets_Verified_28Dec.md` (the 72 claimed packs) was not on this PC. The
shortlist in section 4 was built from the store pages directly; merge the two when the file arrives.

## 1. Systems inventory

Godot today: 149 scripts, about 90,700 lines. "Ports as data" means the file moves over unchanged; everything in
the code columns is rewritten in C#. "Works" means it runs in the live game or passes its test; it does not
mean a person has played it in third person.

### Core rules and records

| System | Godot files (scripts/) | Lines | Ports as data | State |
|---|---|---|---|---|
| Heroes, classes, stats, levelling | roster.gd | 2,301 | classes.json, ranks.json, origins.json | works |
| Gear, rarity, shop stock | gear.gd, rarity.gd, starter_kit.gd, fit_flag.gd | 2,399 | items.json, item_plain.json, fit_verified.json | works |
| Abilities (15 callings) | combat.gd, spells.gd | 1,440 | abilities.json | works; 30 newest unproven by hand |
| Economy, town levels | economy.gd, growth.gd, town_tiers.gd | 2,875 | town/*.json, world.json | works |
| Bestiary and bosses | bestiary.gd, monster.gd | 2,875 | bosses.json, strains.json, new_monsters.json, biomes.json | works |
| Chat command rules | chatcmd.gd | 5,713 | commands.json | works |
| Lore and chronicle text | lore.gd, lore_pool.gd, feed_hud.gd | 935 | lore_lines.json | works |

### Dungeon

| System | Godot files (scripts/) | Lines | Ports as data | State |
|---|---|---|---|---|
| Floor generation (100 floors) | floorgen.gd | 2,065 | nothing: all code | works |
| Delve run, fights, loot | delve.gd | 6,027 | drops.json | works |
| Floor dressing | dungeon_hd.gd, dungeon_parts.gd | 1,925 | nothing: all code | works |
| Retreat, scouting, death bags, training floor | retreat.gd, scout.gd, dropbag.gd, training_ground.gd | 930 | nothing: all code | works; bag owner window unproven |
| Boss bar, party frames | boss_bar.gd, party_frames.gd | 451 | nothing: all code | works |

### Town activities

| System | Godot files (scripts/) | Lines | Ports as data | State |
|---|---|---|---|---|
| Jobs board and errands | errand.gd | 466 | nothing: all code | works |
| Bounties (town and shadow) | bounty.gd, shadow_board.gd | 583 | nothing: all code | works |
| Crafting and encyclopedia | crafting.gd, encyclopedia.gd | 444 | recipes.json, materials.json, potions.json | works; encyclopedia display unproven |
| Fishing | fishing.gd, angler.gd | 549 | fishing.json | works |
| Bank, inn, exchange, viewer shops, gold sinks | bank.gd, inn.gd, exchange.gd, viewer_shop.gd, shop_life.gd, gold_sinks.gd | 1,125 | nothing: all code | works |
| Dice and bets | dice.gd, dice_table.gd, bets.gd, bet_life.gd | 512 | nothing: all code | works |
| Daily check-in, seasons, achievements, notifications | daily.gd, season.gd, achievements.gd, notifications.gd | 653 | nothing: all code | works |

### Factions and events

| System | Godot files (scripts/) | Lines | Ports as data | State |
|---|---|---|---|---|
| Guilds, morality, Shadow Hall, orders | guilds.gd, morality.gd, shadow_hall.gd, shadow_life.gd, orders.gd, harbinger.gd, grave_keeper.gd | 1,711 | nothing: all code | works |
| NPC reputation | reputation.gd | 118 | nothing: all code | unproven (barely wired) |
| Town raids, rally, dragon, strays, festivals | raids.gd, rally.gd, dragon_event.gd, strays.gd, festival_show.gd, events_pub.gd | 4,914 | nothing: all code | works on stream |

### Twitch and web

| System | Godot files (scripts/) | Lines | Ports as data | State |
|---|---|---|---|---|
| EventSub: follows, subs, bits, points, raids | twitch_eventsub.gd | 2,397 | nothing: all code | works; Power-up payload partly unproven |
| Anonymous chat reader | twitch_chat.gd | 186 | nothing: all code | works |
| Point rewards and bit shows | point_shows.gd, supporters.gd, menagerie.gd, wardrobe.gd | 2,252 | credits.json | built; newest rewards not created on the channel |
| Hub actions (web page orders) | hub_actions.gd | 774 | nothing: all code | works |
| Supabase snapshot and map picture | snapshot_pub.gd, map_live.gd | 1,975 | nothing: all code | works |
| Saves | safe_file.gd | 63 | roster.json and friends | works |

### People, bodies and world

| System | Godot files (scripts/) | Lines | Ports as data | State |
|---|---|---|---|---|
| Townsfolk, notables, small talk, walking | townsfolk.gd, notables.gd, chatter.gd, crowd.gd, town_nav.gd, road_routes.gd, adventurers.gd, hero_autonomy.gd | 4,718 | nothing: all code | works; walking was flaky, much fixed |
| Bodies, armour, hats, fit | universal_body.gd, rig.gd, hero_body.gd, armour_kit.gd, armour_style.gd, headwear.gd, staff_grip.gd, cape.gd | 3,464 | gear/ | flaky: fit needed repeated passes |
| The town itself | town.gd | 13,200 | town/bellmire.json | works; 13,000 lines in one file |
| Valley, wildlife, pets | valley.gd, biomes.gd, wildlife.gd, animal.gd, familiars.gd, hero_pet.gd, heel.gd | 3,249 | nothing: all code | works |
| Light, weather, graphics, sound, music | daylight.gd, graphics.gd, sfx.gd, audio_bank.gd, music.gd, soundtrack.gd | 2,081 | nothing: all code | works |

### Presentation

| System | Godot files (scripts/) | Lines | Ports as data | State |
|---|---|---|---|---|
| Stream director and cameras | auto_director.gd, spotlight.gd, rts_camera.gd, hud_dock.gd, leaderboard_panel.gd, ui_theme.gd | 6,093 | nothing: all code | works |
| Playable mode (third person, HUD, menus, co-op) | player/arena.gd, player/player.gd, player/hud.gd, player/ui.gd, player/menu.gd, player/sheet.gd, player/services.gd, player/coop.gd, player/guide.gd, player/map.gd, player/interiors.gd, player/below.gd, player/zones.gd, player/title.gd | 5,604 | nothing: all code | unproven: no human has finished a session |

The design's 44-system list (`docs/SYSTEMS_AUDIT.md`) maps onto these rows. Its last count: 28 done, 5 partial
(shield logic, quest board size, shared map, reputation discount, encyclopedia display).

## 2. Data plan

* **Move unchanged:** every file in `data/` (22 files; the largest are `lore_lines.json` 1.6 MB and
  `items.json` 360 KB) and `data/town/bellmire.json` (the wall, 14 roads, 141 buildings, in metres).
* **Load:** JSON read at start from `StreamingAssets/data/`, so Mr E can edit a table without a rebuild. A
  script (`tools/sync_data.py`) copies from the Godot repo so there is one source while both games live.
* **ScriptableObjects** are generated by an importer only where Unity needs an asset reference (an item's mesh
  and icon, a monster's prefab, an ability's effects). The JSON stays the truth for numbers.
* **Saves stay compatible:** same file names and field names (`roster.json`: `heroes`, `bags`, `fallen`,
  `patrons`). C# classes use Newtonsoft with extension data, so fields Unity does not know yet survive a
  round trip. Atomic writes as in `safe_file.gd`.
* **Snapshot and hub stay compatible:** the same one-row `snapshot` table with the same top-level keys
  (`heroes`, `town`, `guilds`, `shops`, `quest_board`, `bounty_board`, `map`, `weather`, `season` and the rest), the
  same `hub_actions` kinds and `reclaim_requests`. A contract test compares a Unity snapshot with a saved Godot one.
* **Never two writers:** until cutover, Unity runs against a test folder and test rows only. It does not read or
  write the live save, and does not publish a snapshot.

## 3. Asset inventory

| Have | Format | Into Unity | Private repo? | Notes |
|---|---|---|---|---|
| Quaternius Universal Base Characters | FBX (Unity folder in the zip) | directly, Humanoid | yes | Original zips are in Downloads. CC0 text in the zip |
| Quaternius Modular Outfits, Fantasy | FBX (Unity) | directly, same skeleton | yes | Peasant and Ranger sets |
| Quaternius Universal Animation Library 1 and 2 | FBX (Unity) | directly, Humanoid retarget | yes | Idle, walk, run, jump, combat |
| KayKit characters, dungeon, props, animations | glTF/FBX | FBX directly | yes | CC0 |
| Quaternius monsters, nature, props, weapons | glTF/FBX | FBX directly, or re-download FBX | yes | Older files CC0; downloads after 28 Aug 2026 are under QAL v1.0 (sell the game, never the files) |
| Kenney audio and kits | OGG/FBX | directly | yes | CC0 |
| RandomMind music, project sound effects | OGG/WAV | directly | yes (music via LFS or local) | CC0 |
| Binbun hit and electric effects | Godot particle scenes and shaders | textures only; effects rebuilt | yes | CC0 |
| Toon grass, screen and surface shaders (REEBOO) | Godot shaders | **stay Godot-only** | REEBOO: no | Rewrite in Shader Graph if wanted |
| Mixamo clips | FBX | directly | keep out of git | Not needed: UAL covers the set |
| Fonts Cinzel, Alegreya Sans, Gloock | TTF/WOFF2 | TTF directly (TextMesh Pro) | yes | OFL |
| `assets/gear/custom` (Mr E's Blender weapons) | GLB | export FBX | yes | needs Blender or the glTFast package |

**Godot-only:** `.tscn` scenes, `.gdshader` files, the navigation bake, `tools/*.gd`.

## 4. Asset shortlist

Asset Store rows: each page was read on 29 December 2026. Every one shows **Standard Unity Asset Store EULA**,
price **free**, and no Restricted Asset marker: **OK to ship inside a sold game, never to pass the files on.**
URP "no table" means the page lists no compatibility table (older pack; materials may need converting).
Open these as `https://assetstore.unity.com/packages/...-<id>`. None needs a paid pack.

### Core (CC0 or similar, downloadable without a Unity sign-in)

| Source | Use | Licence as read | Redistribution |
|---|---|---|---|
| [Quaternius](https://quaternius.com/license.html) | heroes, outfits, animations, monsters | QAL v1.0 (8/28/2026): commercial games allowed, no credit | not as standalone assets |
| [KayKit](https://kaylousberg.itch.io/kaykit-dungeon-remastered) | dungeon, skeletons, props | "Free for personal and commercial use... CC0" | free; do not resell unmodified |
| [Kenney](https://kenney.nl/assets/modular-dungeon-kit) | dungeon kit, UI audio | CC0 | free |
| [Poly Haven](https://polyhaven.com/license) | stone, wood, skies (realistic) | CC0 | free |
| [ambientCG](https://docs.ambientcg.com/license/) | PBR surfaces | CC0 (page opened; text not captured, treat as to confirm) | free |

### Mr E downloads these (Package Manager > My Assets, after "Add to My Assets")

| Group | Asset | id | URP | Note |
|---|---|---|---|---|
| Dungeon | Dungeon Modular Pack | 295430 | yes | |
| Dungeon | Decrepit Dungeon LITE | 33936 | no table | |
| Dungeon | Lite Dungeon Pack (Gridness) | 242692 | yes | low poly |
| Dungeon | Low Poly Dungeons Lite | 177937 | no table | low poly |
| Caves | Mines and Cave Set | 305701 | yes | |
| Town and castle | Free Medieval Village Pack Vol.1 | 374316 | yes | 800 MB |
| Town and castle | Medieval Castle - Modular | 282498 | yes | |
| Creatures | Fantasy Skeleton | 39866 | no table | |
| Creatures | Stylized Free Skeleton | 298650 | yes | |
| Creatures | Fantasy Monster 10 (PixeliusVita) | 351814 | yes | |
| Armour | GanzSe FREE Modular Character | 321521 | yes | own skeleton: retarget |
| Armour | Low Poly Modular Armors - Free | 199890 | yes | low poly |
| Weapons | Medieval Weapons Starter Kit | 271065 | yes | |
| Weapons | Low Poly Stylized Medieval Weapon Pack | 257450 | yes | low poly |
| Weapons | Free Low Poly Fantasy RPG Weapons | 248405 | yes | low poly |
| Spells | Real Spells Demo (10 effects with light and sound) | 429574 | yes | |
| Spells | Spells Pack 2 Free | 310764 | yes | needs Unity's Cinemachine (free) |
| Spells | Zap VFX - URP | 303479 | yes | |
| UI | Fantasy RPG UI Kit - Free | 385138 | yes | |
| UI | Fantastic UI Starter Pack | 123733 | yes | |
| Sky | Fantasy Skybox FREE | 18353 | yes | |
| Sky | AllSky Free | 146014 | yes | |
| Music | Bonfires, dark fantasy dungeon music | 314518 | n/a | keep out of git |
| Music | Caves and Dungeons | 292342 | n/a | 1.3 GB, keep out of git |
| Music | 10 Medieval Ambient Fantasy Tracks | 310781 | n/a | keep out of git |
| Sound | RPG Essentials Sound Effects | 227708 | n/a | |
| Sound | Basic RPG Sounds | 325670 | n/a | |
| Ambience | Endless Cave Ambience | 54032 | n/a | |

Not used: Unity Starter Assets (Unity Companion License; we write our own controller). Controller and camera:
our own code with Cinemachine 3 (a Unity package). Retargeting: Unity Humanoid, built in.

### What the free pool cannot deliver

* **Dungeon look.** The free kits are small and mostly low-poly. A dungeon that reads like a good MMO needs a
  detailed modular kit with PBR surfaces, or a lot of our own lighting and texture work on simple meshes.
* **Armour and weapons that change how you look.** No free set gives tiered, detailed armour on one skeleton.
* **Monsters and bosses.** Free creatures are few, mixed in style, and rarely have attack sets long enough to
  telegraph well. The Godot game's 390 named lords are mostly recolours; that stays true without paid art.
* **One style.** Mixing these packs looks mixed. Pick a style before buying anything (decision 1).

### Paid packs worth buying (never bought by me; prices as the page showed, a New Year sale was on)

| Priority | Pack | id | Price (USD) | Store rating | Why |
|---|---|---|---|---|---|
| 1 | Modular Castle and Dungeon (Medieval Stronghold, Dwarven Town) | 277180 | 30.00 | 5 (22) | the core of the game is the dungeon |
| 2 | Fantasy Monsters Animated [Bosses] | 300879 | 19.95 | 5 (13) | boss bodies with animation sets |
| 3 | RPG VFX Bundle | 133704 | 24.00 | 5 (53) | readable spell and impact effects |
| 4 | GUI Pro - Fantasy RPG | 170168 | 19.99 | 4 (72) | icons and frames |
| | **First tier** | | **93.94** | | |
| 5 | Fantasy RPG / FPS Complete 13 Pack Bundle | 175505 | 179.50 | 5 (61) | a broad monster roster in one style |
| 6 | Weapons and Armor PBR Pack 2 | 133055 | 60.00 | 5 (8) | visible loot tiers (fit to our skeleton is the risk) |
| 7 | RPG Dungeon Sounds Pack | 315452 | 15.00 | 5 (2) | dungeon audio |
| | **Second tier** | | **254.50** | | |

Alternatives for the dungeon: Modular Dungeon Catacombs (212016, $22.50, 3 stars), The Dungeons (353996,
$99.99, 5 stars, 4 ratings), Tobyfredson Fantasy Dungeon Collection (403380, $62.50, unrated). Look at the
screenshots before choosing; I judged by listing data, not by importing them.

### Money and licence limits (not legal advice)

* **Unity Personal:** only if revenue and funding in the last 12 months are at most **USD 200,000** (Unity
  Editor terms, read today). Above that you may not use Personal at all; Pro is required.
* **Asset Store EULA** (last updated 4 Dec 2024): assets may be used as part of a product with substantial
  original content; the files may not be passed on. So the Unity repo stays private, and a public mod kit or
  asset dump is out.
* Uncertain: whether any pack above contains generative-AI content (check the page's disclosure before
  buying), and whether a future "friend's pass" client counts for seat licences (it should not: it ships the
  built game).

## 5. Architecture

| Choice | Decision | Why |
|---|---|---|
| Engine | Unity **6.7 LTS** (6000.7.0f1, installed) | the current long-term release |
| Rendering | URP, Forward+ | many torches in a dungeon; scales to weaker viewer PCs |
| Code | C#, GameObjects and ScriptableObjects | the game has tens to hundreds of actors, not tens of thousands; DOTS would cost more than it returns |
| Layers | `Bellmire.Core` (rules, no UnityEngine), `.Game`, `.UI`, `.Net`, `.Twitch`, `.Editor`, `.Tests` as asmdefs | rules are testable without a scene; no 13,000-line file again |
| Input | Input System, one action map per context; glyphs follow the last device | keyboard, mouse, Xbox and PlayStation |
| Camera | Cinemachine 3 third person with obstacle avoidance and zoom | |
| Animation | Animator, Humanoid avatar, blend trees; animation events drive hit timing | retargets UAL and bought packs |
| Characters | one skeleton; armour as skinned meshes rebound to its bones; per-item masks hide the body underneath; blend shapes and per-body fit data | fit solved once, as data |
| Fit test | EditMode test poses the body through sample clips and counts body vertices outside the armour; a baseline file fails the build on regression | from day one |
| UI | UI Toolkit for screens and HUD with one theme stylesheet; world nameplates as meshes | one place to restyle |
| Content | Addressables, added at milestone 2 when the dungeon kits arrive | small downloads, a small friend's-pass client |
| Graphics | Low / Medium / High URP assets chosen at start, changeable in the menu | from the start |
| Dungeon | port `floorgen.gd` to `Core` as pure data, then a builder places modular kit pieces; baked nav per floor at load | same 100 floors, new looks |

## 6. Multiplayer (friend's pass: host owns the game, viewers join with an invite code, no solo)

| | Netcode for GameObjects | Fish-Net | Mirror |
|---|---|---|---|
| Licence | Unity Companion (fine inside a Unity game) | free, custom licence: read before adopting | MIT |
| Relay and join codes | first-class with Unity Relay and Sessions | community transport for Relay | community transport |
| Prediction | basic (more in newer releases) | strong, built in | limited |
| Maturity | supported by Unity | popular, one main maintainer | very mature |

**Recommendation: Netcode for GameObjects with Unity's Sessions and Relay.** The game is host-run co-op, not a
competitive shooter, so prediction matters less than first-party relay and join codes. Relay has a free
allowance; check current limits before relying on it.

**Designed in now:** the host owns all state; players send intents ("cast slot 3 at target"), never results;
`Core` rules run only on the host; every actor has a stable id; single player is a host with no one joined. The
client build is the same project with a define that removes host-only content. **Nothing listens on the
internet until Mr E says so**; development is loopback and LAN.

## 7. Twitch

* EventSub over WebSocket in C# (`ClientWebSocket`), the same subscriptions as today: follow, subscribe,
  resubscribe, gift, cheer, raid, hype train, channel-point redemption, custom Power-up, polls, predictions,
  goals. Anonymous chat reading stays anonymous.
* **Rewards:** the same reward ids and names are *read*, never created, renamed, re-priced or deleted by Unity.
  The mapping table lives in a JSON file (reward title to show), ported from `point_shows.gd`: the older rewards
  (Spotlight, Delving, Fishing, Join, Patch, Rally, Reclaim, Roll, Teleport) and the 18 December shows.
  "Jesters Village:" rewards are ignored by name. Refunds behave as today. `rewards_resync` has no equivalent
  until Mr E asks for one.
* **Bits:** the show ladder ports as data (1-49 Fireworks Pop up to Summon the Host). **BITS RULE:** bits are
  free only as JestSayin96 in his own chat; BellmireBro pays, so bits are never tested by cheering. Testing is
  `!testbits <n>`, local ids only.
* **Secrets:** tokens and `twitch.cfg` live in the user data folder, are ignored by git, and are never logged.
  Unity and Godot never connect at the same time.

## 8. Milestones

A "session" is one working block of a few hours of mine. Estimates are rough and exclude Mr E's review time.

| # | Milestone | Exit criteria | Sessions |
|---|---|---|---|
| 1 | Skeleton that runs | exe builds, 0 errors; third-person hero with animation; town layout from real data; one armour set with fit test; overlay, pause, tests | 1 |
| 2 | One dungeon floor that feels good | generated floor from kit pieces, torches and fog; 3 monster types and 1 boss with telegraphs; 4 abilities with effects and sound; loot that changes the look; a person plays 10 minutes | 4-6 |
| 3 | Character depth | 15 callings' abilities, gear and rarity tables loaded, inventory and character screens, fit data per body | 5-7 |
| 4 | The dungeon at length | 100 floors, biomes, lords and uniques, saves compatible with Godot | 4-6 |
| 5 | The hub | town services, jobs, crafting, guilds, interiors, economy | 6-9 |
| 6 | Twitch and web | EventSub, rewards map, bits, snapshot, hub actions, contract tests | 4-6 |
| 7 | Stream mode | director camera, spotlight, events, raids | 4-6 |
| 8 | Friend's pass | host-authoritative co-op over LAN, then Relay when allowed | 5-8 |
| 9 | Cutover | a week of parallel running, performance budget, Mr E signs off | 2-3 |

**Risks:** art quality depends on spending (biggest); fitting bought armour to our skeleton; two games to keep
in step while Godot stays live; no human playtest yet in either engine; one very large rewrite of `town.gd`
behaviour; Unity or pack licence changes.

### Decisions for Mr E

1. **Art style:** stylised low-poly (cheap, consistent with what is free) or realistic PBR (needs the paid
   dungeon, monster and armour packs)? My recommendation: stylised with strong lighting.
2. **Buy the first tier (about $94)?** Milestone 2 is much better with it; it does not block it.
3. **Stream features:** port the director and spotlight panes (milestone 7), or let playable mode replace them?
4. **Order:** dungeon first (recommended, per the 28 December target) or town first?
5. **Netcode:** accept Netcode for GameObjects and Unity Relay?
6. **Add the 72 claimed packs** and their list to `docs/unity/`.

## 9. Deliberately not ported

| Left behind | Why |
|---|---|
| The four-pane director view | made obsolete by playable mode (decision 3 can revive it) |
| Hex helpers (`hex.gd`), the old fallback bodies, `gear/armour` shells | unused today |
| `mesh_merge.gd`, `proc_timer.gd`, `draw_call_attribution.gd`, `body_census.gd` | Godot performance work; Unity has static batching, the SRP batcher and its profiler |
| `stall_roof.gd`, `fountain_fx.gd`, `upright.gd` and similar model repairs | fix the models or use new ones |
| The soak and playtest harnesses | replaced by Unity tests; runs are 10 minutes at most |
| `*.bak_*` files and run logs | history is in git |
