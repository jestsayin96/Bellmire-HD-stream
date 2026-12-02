# THE WINDMILL LADDER, TIERS 1-3 - AND THE SAILS ARE NOT IN THE MESH

**28-29 Nov 2026, 23:34-00:3x CST. Art lane.** Row: plan `TAKE THIS NEXT`, ART
(23:34) - *"THE WINDMILL LADDER... the families that have words and no mesh
ladder are windmill, workshop and market_hall. Take the windmill first, because
`town.gd:190` says Bellmire's mill district fits only the windmill... Same
discipline as the watermill: street wall pinned, door span held on every tier,
three tiers side by side with the knight for scale, and ship the siblings."*

Generator: `tools/art/windmillgen.py`. Report:
`renders/art/town/windmill/_report.json`. Sheets:
`renders/art/town/windmill/_tiers_side_by_side.png` and
`renders/art/town/windmill/_engine_sails_sheet.png`.

---

## WHAT I CHECKED FOR FIRST, MEASURED RATHER THAN REMEMBERED

`assets/buildings/` holds `town_{barracks,chapel,granary,hall,inn,market,
sawmill,watermill,well}_t*.glb` - **nine families** - and **no
`town_windmill_t*`**. The ladder genuinely did not exist. `lm_windmill.glb`
**does** exist and is the model these tiers replace, so every contract number
below is its own, read off `renders/art/town/_glbprobe_all_buildings.json`, not
carried from the watermill.

I also read content's words off **origin/main**, not off this worktree:
`data/lore_lines.json` in W5 has `town_buildings.landmarks` **empty**. A stale
working copy does not error, it just answers nothing - the watermill run hit
the same thing and said so, and I would have built to no spec if I had trusted
the file in front of me.

---

## 1. *** THE FINDING THAT SHAPED THE WHOLE ITEM: THE SAILS ARE GDSCRIPT ***

`town.gd:1984-2041` builds them after instancing the glb, for key
`lm_windmill` and no other: a hub at `p + f * 2.55`, **`ground + 8.2 m`**,
four arms on `rotation.z = i * PI/2`, each with a `0.22 x 7.2 x 0.18` BoxMesh
spar, a `1.4 x 5.0 x 0.03` cloth, six lattice bars and a rail, plus a
`0.35 r x 0.9` hub cap, spinning at `0.45 rad/s` in `_spinners`.

**(a) No tier mesh contains a sail.** They are built from the plot and the
ground, not the mesh. Sails in the mesh would be a second set inside the
engine's. The mesh is the mill *tower*.

**(b) THE HUB HEIGHT IS A HARD 8.2 m AT EVERY TIER, AND THAT IS A DEFECT.**
This is the watermill's wheel problem and it is **worse**, because content's
t1 is not a short windmill - **it is not a windmill at all**. Measured, per
tier, in `_report.json` under `hub_supported`:

| tier | top | hub needs | supported | air under the hub |
|---|---|---|---|---|
| t1 | 4.515 m | 8.55 m | **false** | **4.035 m** |
| t2 | 11.688 m | 8.55 m | true | - |
| t3 | 17.107 m | 8.55 m | true | - |

So at tier 1 the engine hangs four 7.2 m sails in the sky over a hand mill.
**It is a picture, not an assertion:** `_engine_sails_sheet.png` draws
town.gd's own sails, from town.gd's own constants, on all three tiers.
**The fix is a `town.gd` change and `town.gd` is the GAME BUILD lane's file.
I did not reach for it.**

**(c) THE SWEPT DISC IS A HAZARD NO RENDER OF MY MESH CAN SHOW.** The sails
sweep radius **7.25 m** about `(x 0, z 8.2)` in the plane **y -3.03..-2.81**
(Godot z +2.81..+3.03) - just in front of the street face. No picture of my
mesh can show a collision with a part that is not in my mesh, so it is gated
numerically per evaluated vertex in `sail_gate()`.
**The margin is 96.5 mm.** lm_windmill's own plot box stops at -2.7135, so a
tier that respects the plot clears the sails by that and no more. Measured:
t1 **0.0965**, t2 **0.2750**, t3 **0.0965**.

**(d) WHY town.gd SKIPS THIS LANDMARK'S BANNERS.** `town.gd:1917` reads
`if key != "lm_windmill":`. The reason is (c) - a banner in the forecourt
stands in the disc. So this file puts nothing in front of the tower either,
and content's t2 "sacks stacked at the door" sit **inside** the plane, gated.

**AND ONE THING THE SHEET SHOWS THAT NOBODY ASKED ABOUT:** the blades sweep
down to **z 0.95 m directly in front of the door** on *every* tier, t2 and t3
included. That is the engine's geometry, not a fault in these meshes, but it
is the reason the forecourt must stay empty and it is worth a look.

---

## 2. THE CONTRACT - EVERY NUMBER lm_windmill's OWN

probe: 53 nodes, 50,284 tris, 10 meshes, 8 materials; bounds x +-2.8253,
y -0.0071..16.1578, z +-2.7135; dims 5.6505 x 16.1649 x 5.4271; centre
x **0.0 exactly** (unlike lm_hall, which needed re-centring).

| thing | value | where it comes from |
|---|---|---|
| body | **4.0 x 4.0 m** (`W_MODS`/`D_MODS` 2) | 2 x 2 modules on the 2.0 m grid |
| storeys | **three**, 3.1227 each | wall bands at y_lo 0.0 / 3.123 / 6.246 |
| wall top | 9.3681 | corners 0..3.0085, 3.1159..6.1315, 6.2389..9.2545 |
| street wall | y **-2.0**, all three tiers | the door module's own plane |
| door bay | x **-1.0** - *not* the watermill's 0.0 | `Wall_UnevenBrick_Door_Round.014` spans x -2.0..0.0 |
| door bay index | **0** | `bay_loc('S', 0, 4, 4)` -> -1.0 |
| leaf module | **`Door_8_Round`** - *not* `Door_4_Round` | lm_windmill uses Door_8 |
| authored leaf | x -1.0632..0.0884, y -2.0918..-1.8923 | `Door_8_Round.007`, both axes gated |
| overhang | **0.7135** | 2.7135 - 2.0, lm_windmill's own |
| cap | `Roof_Tower_RoundTiles` | the pack's **only** tower cap; y 8.797..16.1578 |
| plot | x +-2.8253, y +-2.7135 | lm_windmill's own box; **no exemptions** |
| model top | 16.1578 | already a three-storey tower |
| town.gd depth | 6.0 | **generous padding** over the 4.19 m body |

**Depth is less load-bearing here than the watermill's 8.0.** It feeds only the
forecourt and the prop exclusion radius; the sail hub does **not** read it (a
hard `f * 2.55`). The number that must not move is the **street face**.

---

## 3. THE TIERS, BUILT TO CONTENT'S WORDS

`town_buildings.landmarks.windmill`, off origin/main:

- **t1 "The Hand Mill"** - *"A hand mill under a lean-to, a mule walking the
  circle."* Not a shabby windmill: **not a windmill**. A roofed horse-mill
  walk - six posts outside a trodden ring, a mono-pitch board roof, two stones
  with an eye at the centre, the sweep beam the mule pushes. No door, no walls,
  no storeys, no cap. **4.52 m.**
- **t2 "The Windmill"** - *"A timber windmill, sails turning slowly, sacks
  stacked at the door."* Three storeys so the hub is carried, a board skirt,
  four corner posts, a railed **reefing stage**, a boarded cap, sacks at the
  door. **11.69 m.**
- **t3 "The Great Mill"** - *"A tall stone-based mill, full sails..."* The same
  tower in stone on a 0.95 m cut-stone plinth under the pack's tiled tower cap.
  **17.11 m** = lm_windmill's own 16.1578 plus exactly its plinth.

Monotonic in height **and** richness.

### THE TIMBER OF t2 IS AUTHORED, AND HERE IS WHY

The MegaKit's 176 modules carry exactly **two** wall families, `Wall_Plaster_*`
and `Wall_UnevenBrick_*`. **There is no timber or plank wall module at all.**
Its one wood-faced wall, `Wall_Plaster_WoodGrid`, is one of the **unbacked
lattice** openings `docs/art/TOWN_OPENING_LIST.md` tracks (hole 0.2157-0.3153),
so cladding t2 in it would ship the very defect this lane is holding open.
t2's timber is therefore procedural - and therefore original.

---

## 4. WHAT MY OWN INSTRUMENTS GOT WRONG, IN ORDER

Four of them, and **every one was found by a gate going red on a clean build
or by looking at a picture that all the numbers had passed.**

1. **The sail clearance metric was a subtraction, not a distance.** Pass 1
   computed `SAIL_Y_LO - y`, so a vertex on the **back** wall at y +2.7135
   scored **-5.74** and was reported as a 5.74 m intrusion into a disc 5.5 m
   in front of it. All three tiers failed. The *zone* test beside it was right
   and found nothing - **the two halves of the same gate disagreed**, and the
   number was the suspect. Distance to a slab is not a subtraction.
2. **The sail proxy was double-transformed.** `L.xform(loc=...)` bakes the
   offset into the mesh; setting `o.location` applied it again, and
   `o.rotation_euler` then spun already-offset vertices about the wrong point.
   The sails rendered as **debris scattered across the sheet**, panels below
   the ground plane. Every number was green: the proxy is render-only, and
   `sail_proxy_px` happily counted debris. **A gate that asks "are there
   pixels" cannot ask "are they in the right place".** Found by looking.
3. **t2's cap ribs rendered as a starburst of spikes.** A 44.5-degree rotation
   about a tilted axis written as a two-component Euler is not that rotation.
   The cap's `seen` test passed at full marks - **spikes are extremely
   visible, and visible is not correct.** Replaced with horizontal battens,
   which rotate about z only and cannot leave the cone's silhouette.
4. **`reads_as` was true and misleading.** It compared the lowest sail *tip*
   to the tier top and so said *"the sails overlap the tier"* for t1 - correct
   about the blades, silent about the hub floating 4.035 m up, and flatly
   contradicting the sheet it shipped beside. It reports the hub now.

Two more reds were real faults in the art, not the instruments: a brace on the
front post reached **0.77 m past the plot front**, straight into the ground the
sails sweep (the plot gate caught it); and the sacks were placed **inside the
tower**, behind the wall skin, where `seen` correctly read **0 px moved**.

### AND ONE GATE I DID NOT LOOSEN

`ladder_gate`'s 0.16 sheet-height floor fired on pass 2: t1 measured 0.153.
The floor is derived in `townlib` from a known-bad and a known-good sheet and
**five other families depend on it**, so I did not touch it. Two causes, both
mine: the sail proxies were in the camera fit and pushed the frame out, and my
t1 was a 2.95 m shed. The honest fix was that **my reading of content was the
weak one** - *"a mule walking the circle"* means the mule walks it **under the
roof**, which is what a horse mill is. Roofing the whole walking circle took t1
to 4.52 m, narrowed the range from 5.66x to 3.79x, and the floor is cleared on
the merits. The sail proxies moved to a sheet of their own, which is a better
picture anyway.

---

## 5. THE FIT PROOF, AND THE FAULTS I CAN SEE

Verdict **GREEN**, errors `[]`. 0 blanks, 0 border clips, every view's subject
and hero seen. Pivots on the ground (-0.0023 / -0.0017 / 0.0). Front edges
-2.7135 / -2.535 / -2.7135. Solidity 0.486 / 0.0122 / 0.0007.

**I looked at both sheets. What I can see that the numbers do not say:**

1. **t1 still reads more like a frame than a shelter** - the grey board deck is
   legible now, but the six ring posts and the two long plates read as loose
   poles around it, and the deck's coverage of the circle is not obvious at
   the sheet's 24/11 camera. **t1 is the weak tier of the three.**
2. **t1's two stones read as one small pale disc.** The runner stood on the
   bedstone does not separate at this distance.
3. **t1's sweep beam is hard to pick out** against the posts behind it.
4. **t2's board skirt reads as a flat dark band**, not as individual boards.
5. **t2's reefing stage reads as a thin ledge**; the railing is legible only at
   the left and right edges.
6. **t2 and t3 share a silhouette family** (tower + conical cap). They separate
   by material and by the stage, not by shape.
7. t3's door ironwork reads slightly busy against the stone.

None of these is a clip, a float, a gap or a bad anchor. The progression reads
at a glance, which is the thing the ladder is for.

---

## 6. WHAT THIS MESH DOES NOT CARRY, SAID RATHER THAN LEFT TO BE FOUND

- **The sails, at every tier** - the engine's. The big one, and at t1 it is wrong.
- **The mule of content's t1.** A mule is a creature; `town.gd` already dresses
  landmarks with runtime animals via `_dress()`. A mule frozen into a building
  glb would be a second mule the moment the engine placed one - the watermill's
  wheel fault in a different coat. What **is** meshed is the evidence of the
  mule: the trodden circle.
- **The granary of content's t3.** `lm_granary` is its own landmark with its own
  shipped ladder, planted in this same mill district
  (`LANDMARKS["mill"] = ["lm_windmill", "lm_granary"]`).
- **The cart queue of t3.** `Prop_Wagon` is 1.95 x 4.02 m against a 2.8253 m
  plot half-width, and the forecourt is the one place nothing may stand.
- **The millstones inside the t2/t3 tower** - interior; this is an exterior
  ladder. t1's stones *are* meshed because t1 has no walls.

---

## LICENCE

Medieval Village MegaKit [Standard], Quaternius, **CC0 1.0** - walls, corners,
windows, shutters, door frame, `Door_8_Round`, `Roof_Tower_RoundTiles`. Hero
reference: KayKit Adventurers, CC0. Everything else here - the mule ring, the
hand mill and sweep, the lean-to, the board skirt, the corner posts, the
reefing stage, the boarded cap, the sacks, the plinth and the ironwork - is
**procedurally generated and therefore original**. Recorded in
`docs/art/ASSET_SOURCES.md`.
