# The JestSayin96 Pantheon — Nemesis Characters

Character reference art for the Bellmire HD / JestSayin96 brand nemesis trio.
Mr. E's mascot (the Cyber-Jester) has three nemesis counterparts, each
embodying a different villain archetype.

---

## Jestiny — "The Inevitability"

**Archetype:** Fate / inevitability. The destiny that comes for the town.
**Pronouns:** she/her.
**Role:** Summon the Host raid leader (bits tier 4, 7,500 bits, 2-week global cooldown).

**Appearance:** Chibi girl, purple bob-cut hair, dark eyes, single fang.
Red-and-black harlequin outfit (zigzag hem), silver bell at collar, two-point
red-and-black jester hat with silver bells on tips. Fair skin, pink cheeks.

**Art files:**
- `jestiny.glb` — **LIVE** (SV-184). Game-ready 3D model: 28K faces, 1024 PBR
  textures, 2.4 MB. Generated via ComfyUI Pixal3D & TRELLIS.2 on morta PC from
  `jestiny_01_front.png`; raw output was 54 MB / 700K faces / 4K textures,
  decimated with gltfpack to shipping specs. Static (no armature) — Monster
  gives the body a procedural step-and-rock gait at runtime. Wired into
  `scripts/bestiary.gd` NEW_TYPES as `"jestiny"` and used by
  `scripts/raids.gd` `JESTINY_BODY` (ex-`JESTINY_PLACEHOLDER_BODY`).
- `jestiny_turnaround_4view.png` — first-pass 4-angle sheet (reference art)
- `jestiny_turnaround_8view.jpg` — full 8-angle rotation (2000 px, transparent)
- `jestiny_01_front.png` — isolated front view (used as TRELLIS.2 input)
- `jestiny_03_left.png` — isolated left profile
- `jestiny_05_back.png` — isolated back view
- `jestiny_07_front34_right.png` — isolated 3/4 front-right view

**Combat kit (per Mr. E, 2026-12-11 22:22 CT):**

Primary attack — Bomb throw:
- Arc trajectory projectile
- 1.5 sec lit fuse with spark particles
- AoE damage on impact
- ~2x normal miniboss damage

Secondary attack — Playing card throw:
- Straight-line projectile
- 3-card fan spread per cast
- Faster cast (~0.5 sec) than bomb
- Half-damage per card vs bomb

Ally buff — Red Luck (LAUNCH):
- +30% damage to allies (bandits, Host raiders) in 8m radius
- 10 sec duration, 25 sec cooldown

Hero debuff — Fool's Step (LAUNCH):
- -40% movement speed to heroes in 8m radius
- 6 sec duration, 20 sec cooldown

Post-launch additions (SV-181 or later):
- Last Bell — self-damage reduction buff (50% DR, 5s, 40s CD)
- Mirth's Mending — AoE ally heal (20% HP, 35s CD)
- Hollow Mirth — hero damage debuff (-25%, 8s, 30s CD)
- Bell-Blind — hero vision shortened (5s, 45s CD)

Rotation logic:
- Prioritize buff-on-cooldown > debuff-on-cooldown > bomb > card
- Lead with Red Luck when 3+ allies are near
- Use Mirth's Mending when any ally < 50% HP
- Use Last Bell when self < 40% HP

**Chat lines (BellmireBro posts via `announce()`):**
- Pre-raid: "Jestiny steps out of the laughter. The bells ring red."
- Post-raid (town wins): "Jestiny withdraws. Her bells fade into the dark."
- Post-raid (town loses): "Jestiny claims Bellmire. The laughter is hers tonight."

---

## Jest Mayhem — "The Chaos"

**Archetype:** Chaos / imp. The random bad thing that happens.
**Pronouns:** he/him.
**Role:** POST-LAUNCH. Potential random-event nemesis or specific floor miniboss.

**Appearance:** Chibi goblin, green skin, pointed ears, two fangs, glowing green
eyes. Black jester tunic with silver zigzag hem, silver bells on collar/wrists/
ankles/belt. Carries a loot sack. Bell-tipped tail.

**Art files:**
- `jest_mayhem_turnaround_4view.png` — 4-angle sheet
- `jest_mayhem_portrait.png` — hero shot

**Spec:** Not yet designed. Flagged in SV-180-F as pantheon reference only.

---

## Jest King — "The Control"

**Archetype:** Authority corrupted / schemer. The villain who plays the long game.
**Pronouns:** he/him.
**Role:** POST-LAUNCH. Potential floor boss at specific depth.

**Appearance:** Chibi adult male, dark hair, purple eyes, curled mustache.
Black and red robes with torn hem, silver trim. Red cape. Jester-point crown
with red and black points. Holds a playing card (diamond suit).

**Art files:**
- `jest_king_turnaround_4view.png` — 4-angle sheet
- `jest_king_portrait.png` — hero shot

**Spec:** Not yet designed. Flagged in SV-180-F as pantheon reference only.
Card-themed mechanics suggested (draw-a-card randomized attacks, stack-the-deck
buffs).

---

## Pipeline used for Jestiny (SV-184, shipped 2026-12-12 01:10 CT)

Jestiny's 3D model was generated with this workflow — same pipeline applies
when Jest Mayhem and Jest King are built post-launch:

1. Pick one isolated-angle reference PNG as the TRELLIS.2 input. For Jestiny,
   `jestiny_01_front.png` carried the strongest silhouette.
2. On morta (Radeon GPU, 24 GB VRAM, ComfyUI installed), run the Pixal3D &
   TRELLIS.2 workflow. Raw output: ~54 MB, ~700K faces, 4K textures.
3. Decimate with gltfpack to shipping specs: 28K faces, 1024 PBR textures,
   ~2.4 MB. Below ~3 MB a nemesis body loads without a visible hitch mid-raid.
4. Drop as `assets/characters/pantheon/<name>.glb`.
5. Add an entry to `scripts/bestiary.gd` `NEW_TYPES` with `path` pointing at
   the file, `anims: {}` (static body), `own_body: true`, `family: "pantheon"`,
   `homes: []` (never a random dungeon draw), and a stream-readable `h`.
6. Also append the .glb to `preload_all`'s explicit list — `NEW_TYPES` is NOT
   iterated by the preloader, so a first-spawn load during a paid raid would
   hitch without this.
7. For a raid-leader, point the spawning constant in `scripts/raids.gd` at the
   new bestiary key (see `JESTINY_BODY` for the pattern).

Rigging/animation is not required — Monster gives an unrigged body a
procedural gait, lunge and fall in `_process()` whenever `_ap == null`.

2.5D billboard fallback (kept here for future reference, not used for
Jestiny):
- Use the 8 isolated angle PNGs directly as billboard rotation facings.
- Hook into Godot's `BillboardSprite3D` or equivalent.
- Ships in ~1 hour vs ~1 day for full 3D.

---

Last updated: 2026-12-12, during SV-184 (Jestiny 3D model wiring).
Previous: 2026-12-11 22:22 CT, during SV-180-F launch-polish sprint.
