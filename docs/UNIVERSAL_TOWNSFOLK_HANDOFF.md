# Handoff: realistic townsfolk on the Quaternius Universal Base (Dec 15, 2026)

Mr E's decision: **realistic townsfolk only. Heroes stay on the KayKit chibi bodies.** Run locally (Godot and the assets are on his PC).

## Goal
Replace the walking townsfolk (roster walkers in `scripts/townsfolk.gd`) with realistic ~1.8 m male and female humans built from the Universal Base Characters, wearing the free Peasant and Ranger outfits, animated with the Universal Animation Libraries. The old KayKit path stays the default behind one flag until Mr E approves the look.

## Files (on his PC, git-ignored)
`assets/local_only/ubc/`
- `base/Superhero_Male_FullBody.gltf`, `Superhero_Female_FullBody.gltf` (+ .bin, textures; 8 hairstyles, eyes)
- `outfits/Male_Peasant`, `Female_Peasant`, `Male_Ranger`, `Female_Ranger` (.gltf, .bin, textures halved to 2048)
- `anim/UAL1_Standard.glb`, `UAL2_Standard.glb` (43 clips each)
- `License.txt`

## Verified rig facts (checked from the files)
- Base, outfits and both animation libraries each have ONE skin of **65 joints**, same names: root, pelvis, spine_01..03, neck_01, Head, clavicle_l/r, upperarm_l/r, lowerarm_l/r, hand_l/r, 4 bones per finger (index/middle/ring/pinky/thumb _01.._04_leaf), thigh_l/r, calf_l/r, foot_l/r, ball_l/r, ball_leaf_l/r.
- Outfit glTFs carry their own 65-joint skin; reparent or retarget them under the base character's Skeleton3D so one skeleton drives body, outfit and hair.
- Ranger meshes: Acc_Pauldron, body, Arms_Bracer, Body, Belt, Boots, Hood, Legs. Peasant: Arms, Body, Feet, Legs.
- Clips: UAL1: Idle_Loop, Walk_Loop, Jog_Fwd_Loop, Sprint_Loop, Sword_Attack, Sword_Idle, Hit_Chest, Death01, Spell_Simple_*. UAL2: Sword_Regular_*, Idle_Shield_Loop, Idle_Lantern_Loop, Walk_Carry_Loop, TreeChopping_Loop, Farm_*, Chest_Open. Scan for the real names. No bow or two-handed-axe clips.
- Attach tools and weapons at `hand_r` / `hand_l` (BoneAttachment3D), not KayKit's `handslot.r`.

## History (do not repeat)
- `townsfolk.gd` already tried Quaternius "UACP" bodies (`UACP_ON := false`, `UACP_ROLE`, `body_for()`). Mr E turned them off Dec 14: flat colour, blank faces, Fist.L/Fist.R bones. **Judge the new bodies on faces, skin and textures first.**
- Realistic bodies next to chibi heroes look very different (compared in Blender). Check scale and how it reads at the RTS camera distance.

## Plan
1. Prototype ONE villager (Male_Peasant on Superhero_Male) in a test scene: base + outfit under one Skeleton3D, hair, UAL Idle_Loop and Walk_Loop. Screenshot it; check texture, skin, face, scale (old UACP code used a head-bone scale `UACP_K`).
2. Map clips to the game's townsfolk clip names (`scripts/rig.gd`: `drive()`, `GAIT_MPS`, `UACP_CLIPS`, `SUBSTITUTES`, `alias_prefixed`); add a Universal alias table, don't edit KayKit behaviour.
3. Roles (farmer, miner, lumberjack, smith, merchant, trader, miller, innkeeper from `UACP_ROLE`): recolour Peasant/Ranger textures plus held props (hammer, ladle, mug, lantern, tools).
4. Flag `UNIVERSAL_TOWNSFOLK := false` next to `UACP_ON`. Mr E flips it after seeing screenshots.
5. Parse check, play a minute with the flag on, read `logs/godot.log` (user:// folder), report FPS from `[PROF]` lines (was ~46 FPS).

## Rules
- Repo is PUBLIC. Quaternius's site licence page now says "Quaternius Asset License (QAL) v1.0" (8/28/2026, no CC0 mention, no redistributing assets as assets). Pack pages and the zips' licence files still say CC0 1.0. Before committing any Quaternius file, put its licence file in `licenses/` and save a dated page copy. Until then everything stays in `assets/local_only/`.
- Only CC0/MIT/redistributable assets in the repo. Never push `laptop` to `main`; no force-push; Mr E pushes from PowerShell.
- Tabs: townsfolk.gd, delve.gd, raids.gd, rts_camera.gd, hero_autonomy.gd. 4 spaces: town.gd, hero_body.gd, rig.gd, gear.gd, bestiary.gd. Check `\r\n` before patching.
- Don't edit hub/data/lore files (`app.js`, `data/*.json`): they belong to The Fixer Upper.
- No `bpy.ops.wm.read_factory_settings` in Blender.

## Optional later
- Paid Modular Character Outfits Source ($15-20, 12 outfits); not bought. Own armour via Blender Data Transfer weights (untested). Rigid CC0 props: Grab3D basket, Polymech shields, System G6 weapons (save pages first).
