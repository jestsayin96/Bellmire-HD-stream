# THE BOW HANDS OUT ONE MESH AT FOUR TIERS - AND MY FIRST LADDER FAILED ON MY OWN EYES
ART LANE, 29 NOV 2026, 07:34 CT FIRING. Row: HERO GEAR (sup-nov27-1323, "art cap 70 then hero gear").

## 1. THE DEFECT, MEASURED IN SOURCE AND NOT REMEMBERED
`origin/main:scripts/gear.gd` `KINDS["bow"]["kit"]`:

    [KIT+bow_A_withString.gltf, KIT+bow_A_withString.gltf,
     KIT+bow_A_withString.gltf, KIT+bow_A_withString.gltf,
     ART+bow_golden.glb]

**The same string four times.** A viewer who spends four tiers of points on a
bow is handed the tier-1 mesh. Every other kind in `KINDS` carries 3+ distinct
bodies (sword/dagger/axe/mace/greataxe/staff/crossbow all take the dungeon
pack's common/uncommon/rare); the bow carries **2 distinct looks across 5
tiers**. This is Mr. E's receipt rule failing in shipped code.

I checked the packs before proposing to model anything. `tools/art/_bowmeasure.py`
measured **every bow on disk**: there is no bow in the KayKit dungeon pack, so
the tiered-weapon route that served sword/axe/dagger/staff/crossbow **does not
exist for the bow**. That is why this one was left behind.

## 2. THE SHIPPED TIER-5 BOW'S PROVENANCE, ESTABLISHED BY IDENTITY
`assets/gear/artifact/bow_golden.glb` has span `[0.6319, 0.0973, 2.1743]` and
min/max identical, to four decimals, to
`_packs/quaternius_ultimate_rpg_items_CC0/.../FBX/Bow_Golden.fbx`.
**The shipped artifact bow IS that file, unscaled and unmoved.** Its sibling
`Bow_Wooden.fbx` shares the convention (long axis +Z, thin axis Y) and the
scale family (`1.9737` against `2.1743`), so a body from that pack inherits a
carry **already proven on a shipped piece** rather than one I would guess.

## 3. WHAT I BUILT, AND WHY I AM NOT SHIPPING IT
Pass 1: four tiers from one stave, differing by cumulative procedural fittings
(grip wrap, limb bands, horn nock tips) and tier-driven wood colour. The
generator's own ladder gate read **fitting counts 0 / 1 / 3 / 5 - monotonic,
green**.

**IT FAILED, AND IT FAILED ON THE PICTURE, NOT ON A NUMBER.** I rendered all
four plus both shipped controls on a posed hero through one rig and looked at
the side-by-side sheets:

- **FRONT: t1, t2, t3 and t4 are indistinguishable.** The fittings (grip radius
  `0.0344` on a bow `1.97` long) are far too small to read. The count ladder was
  green the entire time it was telling me nothing. *A count is not a silhouette.*
- **SIDE: the bow is edge-on and effectively invisible** at the inherited carry
  - the same lath fault S95 found on the crossbow prod. The `blind` gate
  **passed** it, because a few pixels of the thin edge do move. **A gate that
  asks "did anything move" cannot ask "can it be read."**
- The cell that reads best as a bow is the **currently shipped** mesh at its
  shipped carry - it is longer (`1.801` in hand against `1.184`).

So the ladder is **carried to the next firing, not shipped**. `assets/gear/`
gets nothing this run; the pass-2 bodies sit outside the tree in
`_bow_pass2_unshipped/` and are in no commit. A mesh I have judged unreadable
is slop, and Mr. E has said twice that viewers will not spend points on slop.

## 4. THE GATES WENT RED THREE TIMES AND EVERY RED WAS EARNED
1. Pass 1's grip wrap came out radius `0.2508` on a stave `0.0884` thick - a
   dinner plate. **Cause: this pack's bow mesh includes the STRING**, so a slab
   at the grip holds two clusters. The final Y span `0.0884 -> 0.5016` gave it
   away. Fixed by clustering the slab on X and sizing from the densest cluster,
   plus a stave-derived cap gate.
2. That cap gate then **caught the pass-2 regression on a different body**
   (`0.5315` against cap `0.4802`) - the string again, on the Medieval Weapons
   stave whose separation is under the gap threshold. Fixed properly by sizing
   every fitting from the stave's **thin axis**, a number no string offset can
   inflate; clustering now only CENTRES a ring, never sizes one.
3. The ladder span gate then went red on tier 3 - and **the fault was in the
   gate**, not the geometry: it compared every tier against TIER 1's span,
   correct when all four shared a stave and nonsense once each tier had its own
   body. Re-baselined to each tier's own stave.

**A FOURTH RED IS STILL OPEN, AND IT IS THE FIRST THING THE NEXT FIRING PICKS
UP.** After that fix tier 3 still reports `stave_span[1] = 0.0973` - the
Medieval Weapons value - where the normalised `Ranger_Bow` should give
`0.2183`. Either `BODIES[3]` is not the body actually being imported, or the
normalisation is not landing on it. **I ran out of run to measure it and I am
not guessing at it here.**

## 5. THE REDPROOF IS A GENUINE NEGATIVE
`_bowcarry.py --redproof` hides every bow and **requires** the blind gate to go
red. It did: `gate_went_red: true`, `moved 0` on front, side and back for all
six bodies, **with the hero still rendered in frame**. A real negative, not an
empty canvas. Report: `renders/art/bows/_carry_report_redproof.json`.

## 6. TWO FAULTS IN SHIPPED ART, MEASURED, NEITHER OF THEM MINE
At the carry `gear.gd` gives them today, on a hero whose sole is at z 0:
- `bow_A_withString.gltf` (tiers 1-4): **157 vertices below the floor.** Held at
  `held_rot` ZERO its long axis maps onto the slot's +X, which is world DOWN,
  so the lower limb is driven into the ground.
- `artifact/bow_golden.glb` (tier 5): **31 vertices below the floor.**
Both in `renders/art/bows/_carry_report.json`. Reported, not patched - the fix
is a carry change in `scripts/gear.gd`, which is not this lane's file.

## 7. TWO SHIPPED ARTIFACT MESHES THAT NOTHING REFERENCES
`git grep` over `scripts/` finds **zero** references to
`assets/gear/artifact/spear_golden.glb` or `assets/gear/artifact/sceptre_golden.glb`.
Both are committed, both have `.glb.import` siblings, and `KINDS` hands out
`halberd.gltf` at spear tiers 3/4/5 and `hammer_B.gltf` at sceptre tiers 3/4/5
instead. The tier-5 spear was ticked on 27 Nov; **the mesh exists and the game
never asks for it.** Named here for the game build lane, not touched by me.
