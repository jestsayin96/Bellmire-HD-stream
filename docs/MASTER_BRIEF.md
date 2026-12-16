MASTER BRIEF: Bellmire HD, Dec 15-16 2026
Folder: C:\hd adventure\jests-hd-medieval-adventure (branch laptop).

HOW TO WORK
- Numbered items IN ORDER, one at a time. Finish (fix, test, screenshot, commit, tick the checklist) before the next. Never skip ahead or batch.
- Checklist docs/MASTER_BRIEF_CHECKLIST.md: per item status (todo / done / needs-Mr-E), one-line result, commit id, screenshot name. Update after every item. On restart read it first and resume.
- Cycle build -> run -> screenshot -> review -> improve until actually right. Do not stop midway to ask. Make judgement calls and note them. Ask only for Mr E's decisions: expensive to undo or truly ambiguous (removing a monster, changing spell damage/cooldown, flipping a feature flag).
- Separate "verified by eye", "verified by log only", "not verified".
- At the end write docs/MASTER_BRIEF_REPORT.md (done per item, verified how, what needs Mr E) and send Mr E a PushNotification.

READ FIRST: docs/UNIVERSAL_TOWNSFOLK_HANDOFF.md, licenses/INDEX.md, NOTES.md. Game lane docs, if Mr E pastes them: claude/game-dec15-2255-UNIVERSAL-RIG-VERIFIED-FOR-FU.md, claude/fu-dec15-outfit-candidates.md, claude/game-dec15-2230-MONSTER-RIGGING-FINDINGS.md.

HARD RULES
- Never push. Never push laptop to main. No force-push. Commit locally, one commit per item.
- One Godot instance at a time; close the one you start. After each run read logs/godot.log (user:// "Jests HD Medieval Adventure"); [FX], [PROF] and error lines matter.
- Parse-check every changed script: godot --headless --check-only --script res://scripts/X.gd. TABS in townsfolk.gd, delve.gd, raids.gd, rts_camera.gd, hero_autonomy.gd. 4 SPACES in town.gd, hero_body.gd, auto_director.gd, rig.gd, gear.gd, bestiary.gd. Check CRLF before patching.
- Do NOT edit app.js, style.css, index.html or data/*.json; no Twitch commands or Supabase snapshot (Fixer Upper's lane). Data changes go in docs/LAYOUT_AUDIT_FOR_FIXER.md: id, current position, problem, suggested position, screenshot name.
- Repo is PUBLIC: only CC0/MIT/redistributable. Restricted packs stay in assets/local_only/. Before committing ANY Quaternius file, copy its licence into licenses/ and save a dated copy of its download page. Until then Universal Base/Outfits/UAL stay in assets/local_only/ubc/.
- Dragon / Dragon_Evolved stay OUT until Mr E decides boss vs scenery.
- No bpy.ops.wm.read_factory_settings in Blender.

ITEMS (in order)
A. REALISTIC TOWNSFOLK (realistic townsfolk only; heroes stay KayKit chibi)
1. One villager close-up: front and side at game camera height. Judge face, skin, textures (old UACP bodies rejected Dec 14 for flat colour, blank faces).
2. Variation: male and female side by side, two hairstyles, two outfit colours.
3. Idle_Loop and Walk_Loop play in motion (no T-pose, no sliding).
4. Roles (farmer, miner, lumberjack, smith, merchant, trader, miller, innkeeper): recolour plus held props at hand_r/hand_l.
5. Realistic villager next to a chibi hero at RTS camera distance; FPS from [PROF] with 10 and with a full crowd.
6. Behind UNIVERSAL_TOWNSFOLK := false. Leave it OFF for Mr E.
B. HERO AND NPC GEAR
7. Held weapons/gear clipping on heroes (staff through hat, armour through cape).
8. Lanterns held "like bread"; NPC mug grip.
9. Armourer rack item orientation (gear hangs on the rack, faces outward).
C. ANIMATIONS
10. Heroes, each class (Knight, Barbarian, Rogue, Ranger, Mage): idle, walk, run, attack, cast, hit, death, transitions. T-poses, sliding, snapping, wrong weapon. rig.gd drive() and clip aliases.
11. Monsters: spawn one of every type in bestiary.gd, incl. the 37 new Quaternius (orc, skullorc, fiend, bluefiend, tribal, wraith, q_*) and unrigged ones with procedural breathe/lumber (monster.gd). Idle/walk/attack/death/hit. Fix size and stats if wrong; list any to remove; list any with no death animation.
12. Townsfolk, wildlife, NPC work poses: walking, working (chop, farm, hammer, carry), sitting, idle. Fix idle hands-up pose and wildlife Death clip.
D. SPELLS AND EFFECTS
13. Every spell/effect in scripts/spells.gd (heal, ward, tidal_nova, claw_swipe, water_impact, implosion, lightning_strike, all the rest) on a test hero and monster: appears, scale, follows, cleans up, FPS cost. Use [FX] lines. Fix missing, oversized, stuck, invisible.
14. White hexagonal shield flash over town: find it (suspect ward energy_shield, spells.gd _ward), fix or tone down.
15. Weather (JESTS_WEATHER), day/night, raids, festival, fires, shockwave, lava (Reeboo), teleporter flash and pad floor 30, loot drops, door/gate animations. Fix anything wrong or stuttering.
E. LABELS AND UI IN THE WORLD
16. Name tags, rank/level tags, health bars, speech bubbles, damage numbers, status icons: readability at RTS and stream cameras, overlap, flicker, wrong text, tags left after death/despawn, tags on wrong entity.
F. LOOK AND PERFORMANCE
17. Water texture.
18. Toon grass (town.gd _build_toon_grass): look and FPS. [PROF] on and off; raise spacing if it costs more than ~3 ms.
G. WORLD LAYOUT AUDIT
19. Fly town and outworks (sawmill, mine, archery range, Gaol, Logistics Hub), valley sites, forests, bandit camps, with screenshots; layout dump too. Underground/floating, overlaps with road/wall/gate/each other, trees/rocks in lanes/yards, doors facing away from street, blocked gates.
20. Stray tree in archery lane (_clear_range_lane in town.gd; verify); houses b031, b035 against road_006; Gaol, tower guards, Logistics Hub contents.
21. Fix what lives in game scripts. Data changes to docs/LAYOUT_AUDIT_FOR_FIXER.md.
H. FINISH
22. Run several minutes; read log for errors; report FPS. Write docs/MASTER_BRIEF_REPORT.md. List what needs Mr E: flag flip, Outfits Source purchase, Dragon boss vs scenery, design choices, which commits to push. PushNotification.
