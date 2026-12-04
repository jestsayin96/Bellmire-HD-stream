# AUDIO GAPS — 4 Dec 2026 18:30 CT (SV-132)

Sounds the engine could play if the file existed, listed so Mr. E can
generate them in Music Studio (desktop app at
C:\Users\Jestsayin96\AppData\Local\Programs\Music Studio).

## WIRING-FIX CANDIDATES (optional, nice-to-have)

### portcullis_crash  (NEW)

- Suggested filename: `assets/audio/rpg/portcullis_crash_0.ogg`, `_1.ogg`
- Description: a heavy iron portcullis dropping in a stone frame — the
  low whine of chain, then a stone-shaking BOOM as iron teeth bite flag-
  stone. 2-3 s. One voice.
- Currently used by: `delve.gd:3390` TRAP_DEFS Portcullis — plays "hit"
  (impactPlate_light) instead, which sounds like a light slap.
- Priority: nice-to-have; `sword_clash` is a serviceable stand-in.

### spikes_snap  (NEW, optional)

- Suggested filename: `assets/audio/rpg/spikes_snap_0.ogg`, `_1.ogg`
- Description: iron spikes bursting up through a flagstone plate — a
  metallic snap + stone crack + heavy thud. 1 s. One voice.
- Currently used by: `delve.gd:3383` TRAP_DEFS SpikeTrap — plays "swing"
  (knifeSlice) which sounds like a kitchen knife.
- Priority: optional; `sword_swing` works.

### wood_crack  (NEW, optional)

- Suggested filename: `assets/audio/rpg/wood_crack_0.ogg`, `_1.ogg`
- Description: rotten floor-boards giving way — a tearing, splintering
  crack followed by a short fall. 1 s.
- Currently used by: `delve.gd:3388` TRAP_DEFS PitTrap — plays "hit"
  which sounds like a muffled thud.
- Priority: optional.

## FILE-CONTENT AUDIT (Mr. E's EAR — may require regeneration)

Below are files whose WIRING is correct but whose on-disk CONTENTS Mr. E
has flagged as wrong. The fleet cannot judge audio by ear; Mr. E is the
only one who can. Each line gives the file path + the expected sound +
the current symptom per Mr. E's 17:26 CT call.

### wolves — "don't sound like wolves"

- `assets/audio/rpg/wolf_growl_0.ogg`
- `assets/audio/rpg/wolf_growl_1.ogg`
- `assets/audio/rpg/wolf_howl_0.ogg`
- `assets/audio/rpg/wolf_howl_1.ogg`
- Expected: a 0.5-2 s low throaty growl; a 2-4 s mournful howl.
- Called by: `animal.gd` via voice table (wild wolves in dungeons and
  town outskirts) and by raid flavour.

### magic — "generic buzz" (spell files)

If the 9 spell kinds below don't sound like what they are, regenerate.
Each should be 0.5-1.5 s, mono, with the per-spell colour named below.

- `rpg/fireball_[0-1].ogg` — crackling whoosh + muffled BOOM. (fire spell + FireTrap in §4a once rewired)
- `rpg/ice_shard_[0-1].ogg` — glass-shard tinkling + a cold whistle. (frost spell)
- `rpg/lightning_[0-1].ogg` — a sharp electric CRACK + rolling decay. (bolt + chain spells)
- `rpg/heal_[0-1].ogg` — a warm, rising chime. (heal + renew)
- `rpg/buff_[0-1].ogg` — a soft upward swell. (mend)
- `rpg/shield_[0-1].ogg` — a short metallic hum + bloom. (ward)
- `rpg/summon_[0-1].ogg` — a low chord + a ringing stab. (smite)
- `rpg/mana_charge_[0-1].ogg` — a short rising hum. (prefix to every cast; also new spell fallback once wired)
- `rpg/curse_[0-1].ogg`, `rpg/debuff_[0-1].ogg`, `rpg/teleport_[0-1].ogg` — not currently called by engine, but exist for future hooks.

### swords — "don't clash"

- `rpg/sword_clash_[0-1].ogg` — steel on steel, a sharp ring + decay. Called by delve.gd on heavy hits against armour/undead and by raids.gd:642.
- `rpg/sword_swing_[0-1].ogg` — a whoosh. Called by delve.gd _swing_snd (default weapon) and trap rewires in §4a.
- `rpg/hit_impact_[0-1].ogg` — flesh+leather thud on a hit landing. Called by delve.gd, raids.gd, and delve monster return-hits in §4b.
- `rpg/dagger_stab_[0-1].ogg` — a short, wet, close-range stab. Called by rogue/duelist/dagger-wielders.
- `rpg/bow_draw_[0-1].ogg` — creak + hold. Called by rangers in delve.gd and once rewired, the raid crossbow (§4d).
- `rpg/arrow_shot_[0-1].ogg` — the loose, the hiss, the strike. Called by rangers + DartTrap/PoisonDart once rewired.
- `rpg/shield_bash_[0-1].ogg` — metal boss on metal or wood. Called occasionally by shielded delvers on return defence.

### other monster voices (if any sound wrong, flag here next)

All 15 monster voice files from bestiary.gd:853-864:
dragon_roar, dragon_fire_breath, minotaur_bellow, troll_roar,
giant_footstep, orc_roar, goblin_screech, goblin_cackle, demon_growl,
wraith_whisper, ghost_wail, zombie_moan, skeleton_rattle, slime_squish,
spider_skitter, bat_screech.

### animal voices

dog_bark/whine, cat_meow/hiss, boar_grunt, bird_chirp, horse_neigh/whinny,
frog_ribbit, crow_caw, owl_hoot, cricket_chirp, lion_roar, bear_roar,
snake_hiss, eagle_cry, insect_buzz, bat_screech (shared).

### townsfolk voices

16 kinds: male_/female_ × attack_yell/death/effort/gasp/grunt/hurt/jump/laugh.

## HOW TO USE THIS LIST IN MUSIC STUDIO

1. Open Music Studio (desktop app on jestai). It has no CLI from here.
2. For each file above:
   - Use the per-sound description as the prompt / style input.
   - Generate at the rpg library's naming convention: `<thing>_<action>_N.ogg`.
   - Overwrite in place at `C:\hd adventure\bellmire-sup\assets\audio\rpg\`.
3. Godot will re-import on next editor open.
4. Run `tools/_d22a_test.gd` or `tools/_sfx_test.gd` in the editor to
   smoke-test playback (or just open the town scene and attack a wolf).

**DO NOT** regenerate anything already licensed in `assets/audio/LICENSE.txt`
without changing that license line — the Kenney/RandomMind files are CC0
upstream and should stay as-is unless Mr. E deliberately replaces one.

Ship Date: 4 Dec 2026 18:30 CT  |  SV-132
