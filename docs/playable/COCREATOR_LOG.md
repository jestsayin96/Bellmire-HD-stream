# Co-creator log (from 28 Dec)

What was added, why, how to switch it off, and what is unproven. Newest at the bottom.

| what | why | switch off | unproven |
|---|---|---|---|
| The dungeon as a one-person party (E at the scar mouth) | the game is now played, not watched | `JESTS_PLAY_DUNGEON=0` | a lord floor, traps on a lone hero, a real controller |
| Objective line below ground: floor, foes or loot left, which way | nothing told you where to go | goes with the dungeon switch | reading it at 1440p on stream |
| Farm tracks end short of the town wall | one ran into the wall | revert the commit | walk audit not re-run yet |
| A: guided start and standing bounties (tracker top right, marker in the world, distance and way) | a new player had no idea what to do | Settings, or `guide=false` in play_settings.cfg | a real person has not played it; a test player got its first kill at 38 s |
| A: pause and settings menu (Esc or Start): volumes, look speed, invert, field of view, clean view, keyboard and controller rebinding | there was none | do not press Esc | rebinding tried by test input only, no physical controller |
| F: play save (`user://play_save.json` in the play folder): your hero and quest progress, saved every 60 s, on quests and on quit | progress was lost on every restart | delete the file, or Settings > Start again from your stream hero | how it merges into the live roster at a reset is Mr E's call: nothing merges today |
| C: every third enemy swing at you is a heavy blow: red ring, 1.1 s, double damage, step out of it (town and scar) | nothing could be dodged | revert the commit | numbers not tuned by a person |
| C: view jolts and reddens when hit; critical hits pause 60 ms | blows had no weight | Settings: two switches | how it feels needs your hands |
| G: banners for a level up and a fallen lord | moments worth a clip | Settings > Clean view does not hide these | a lord was not killed in a test; only the banner was shown |
| B: two-player prototype (join by code), `docs/playable/COOP.md` | viewers will only play if they can join | do not press Host; nothing listens otherwise | one PC, test bots; never between two PCs |
| D: West Fields (level 4+) and East Reach (level 8+) camps, tougher and better paid, only loaded when near | one training patch is not a loop | Settings > "Field camps and field lords" | level bands not tuned by a person |
| D/G: a field lord every 8 minutes (first after 4, not during the guided start); heavy slam, banner, drops the next gear tier up to the smith's best | a reason to come back, visible new gear, a clip | same switch | test bot: 54 s fight, lowest health 47% at level 6 |
| D: three more bounties (west, east, field lord); quest arrow now goes by the nearest town gate | quests per zone | same switch removes the camps; bounties remain | |
| E: chat joins in: `!toast` (8% health), `!omen wild/calm` (next lord), `!christen <name>`; small feed | something for viewers to do that costs nothing | OFF already; Settings > "Let chat join in" turns it on | only made-up lines in a test, never live chat. `!christen` keeps letters only and has NO bad-word filter |
| Walk-in apothecary, store, smithy and armourer (10 doors), tavern style, with a keeper at the counter | the rule against interiors was lifted | revert the commit | furniture comes from `assets/local_only`; on another PC the rooms are barer |
| One shared theme (`scripts/player/ui.gd`): leather-and-iron frames drawn in code, Cinzel and Alegreya Sans (OFL), made-in-code interface sounds | the old look was flat boxes and default lettering | change the constants in `ui.gd`; Settings > Interface effects: reduced or off | no human has played with it |
| New HUD: framed player, target and field-lord panels, icon hotbar with cooldown sweep and tooltips, experience bar, low-health vignette, level on nameplates, lord skull and tough-creature mark | plain text slots and bars | Settings > Interface effects (vignette, motion); the frames have no separate switch | no human has played with it |
| New banners, damage-number lettering, parchment quest tracker with an animated tick | plain text | Settings > Interface effects | no human has played with it |
| Tabbed pause and settings menu with drawn key caps and controller buttons; LB/RB change tab | a single flat list before | no separate switch (git revert) | no human has played with it |
| Character and bags screen (C / I, View on a controller): 3D hero on a turntable, worn slots, bag grid, drag or click to wear, comparison arrows | there was no way to see or change what you carry | close it with Esc; to remove, the `KEY_C` lines in `player.gd` | dragging not tried by hand |
| Shop, inn, bank, job board and talk panel: keeper emblem, spoken-word typing, icon rows, before-and-after gear comparison, coin and refusal sounds; chat feed as fading cards | plain grey list before | Settings > Interface effects (typing and motion) | no human has played with it |
| Minimap with foes, quest point and zone name; zone-name banner; full chart of the valley drawn from the real town (M, D-pad left, pause menu) | no map at all | M / Esc closes; to remove, `_build_map()` in `player.gd` | no human has played with it |
| Title screen over the town at dusk (orbiting camera, embers, drawn wordmark) and a loading screen; `PLAY.bat` now starts `Boot.tscn` | the game dropped straight into the square with no front door | remove `res://Boot.tscn` from `PLAY.bat` | the bar rests while the town builds; no human has seen it |
