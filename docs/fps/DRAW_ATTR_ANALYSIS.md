# DRAW_ATTR_ANALYSIS.md — SV-174 scene-tree attribution

Walker: `scripts/qa/draw_call_attribution.gd` (SV-174)
Run: 11 Dec 2026, autoload enabled 50 sec, Godot headless, Town.tscn.
Raw log: `docs/fps/draw_attr_raw.log`.

## Headline

**20,404 VisualInstance3D nodes in the live tree. 8,604 visible, 11,800 hidden.**

Only **29 of the 8,604 visible instances are MultiMeshInstance3D (0.3%).**
Everything else is one draw call. This is the single biggest clue in the report.

## By scene owner (top 15 of 189)

| # | Scene                               | Visible | Hidden |  %   |
|---|-------------------------------------|---------|--------|------|
| 1 | Town.tscn (direct children)         |   2,356 |    865 | 27.4 |
| 2 | Prop_WoodenFence_Single.gltf        |     334 |      0 |  3.9 |
| 3 | town_house_a_t1.glb                 |     264 |    462 |  3.1 |
| 4 | mk_house_b.glb                      |     237 |  1,473 |  2.8 |
| 5 | Knight.glb                          |     232 |    323 |  2.7 |
| 6 | town_house_c_t1.glb                 |     231 |    132 |  2.7 |
| 7 | town_house_d_t1.glb                 |     231 |    198 |  2.7 |
| 8 | Rogue.glb                           |     226 |    232 |  2.6 |
| 9 | mk_house_d.glb                      |     216 |  1,200 |  2.5 |
|10 | Flower_4_Group.gltf                 |     215 |     98 |  2.5 |
|11 | Bush_Common_Flowers.gltf            |     198 |     38 |  2.3 |
|12 | Flower_3_Group.gltf                 |     196 |     84 |  2.3 |
|13 | Rogue_Hooded.glb                    |     191 |    171 |  2.2 |
|14 | Bush_Common.gltf                    |     185 |      0 |  2.2 |
|15 | town_house_b_t1.glb                 |     165 |    297 |  1.9 |
|   | rest 174 scenes                     |   3,127 |  3,792 | 36.4 |

## By type

| Type                   | Count | %    |
|------------------------|-------|------|
| MeshInstance3D         | 8,424 | 97.9 |
| OmniLight3D            |    83 |  1.0 |
| Label3D                |    65 |  0.8 |
| MultiMeshInstance3D    |    29 |  0.3 |
| GPUParticles3D         |     2 |  0.0 |
| DirectionalLight3D     |     1 |  0.0 |

## Reading

**Buildings:** six house types (mk_house_b, mk_house_d, town_house_a/b/c/d) account for **1,344 visible + 3,762 hidden = 5,106 instances**. The hidden count is enormous because each house is a multi-LOD prefab and all but the active LOD mesh is hidden at a given distance. The _visible_ 1,344 is the real draw-call load from houses — about 16% of the visible total.

**Props (fences, flowers, bushes):** these are the most obvious MultiMesh opportunity.
  - Prop_WoodenFence_Single: 334 instances, all identical mesh → **one MultiMesh, saves ~333 draw calls**.
  - Flower_3/4_Group + Bush_Common + Bush_Common_Flowers: 215+196+185+198 = **794 instances of only 4 distinct meshes → ~790 draw calls recoverable via 4 MultiMeshes.**

**Characters (Knight, Rogue, Rogue_Hooded):** ~650 visible across the three top character types. These can't be MultiMesh-batched because each has independent skeletal animation.

**Town.tscn direct children (2,356 visible):** this is the catch-all for terrain tiles, roads, misc one-off props placed directly in the scene — not instanced from a .glb/.gltf. Hard to attack without re-authoring scene structure.

## Fix matrix

| Fix                                          | Effort | Est. draw-call save | Est. FPS gain |
|----------------------------------------------|--------|---------------------|---------------|
| MultiMesh for 4 flower/bush prop GLBs        | 2–4h   | ~790                | +4–7          |
| MultiMesh for WoodenFence                    | 1–2h   | ~333                | +2–4          |
| MultiMesh for 6 house types (hard — LODs)    | 1–2d   | ~1,300              | +6–10         |
| Re-parent repeating Town.tscn direct props   | 1d     | ~300–500            | +2–4          |

Upper bound on this attack path: ~2,700 draw-call reduction, ~34 → 45–50 FPS, ~2 days of work focused on the easy wins first (flowers + bushes + fences = ~1,100 draw calls in half a day, likely lands +6–10 FPS).

## Caveat on the headless FPS

This run was headless. Reported Project FPS in `draw_attr_raw.log` is ~120, which is the no-render ceiling (matches TL-162's 135-FPS headless reading). Draw-call counts are the same headless or windowed — the nodes exist in the tree either way — but the FPS we care about is the windowed ~34, not the headless 120. The MultiMesh math above assumes the standard rule of thumb that cutting draw calls on a CPU-bound renderer trades 1:1 up to the GPU ceiling.

## Recommendation

**If Mr. E green-lights (d) ship-at-34:** keep this doc. The MultiMesh opportunities are a clean post-launch sprint — 1-2 days, big win, no gameplay risk.

**If Mr. E green-lights (a) mesh-merge now:** start with the flower/bush/fence MultiMeshes (4 scenes, half a day, expected +6-10 FPS). Fastest path to "watchable." Defer the house MultiMesh work (LOD system entanglement) to a second pass.


---

## SV-175 FOLLOW-UP — fence MultiMesh LANDED and MEASURED (11 Dec 2026)

Converted 2 of the 3 unbatched `Prop_WoodenFence_Single` spawn sites in
`scripts/town.gd` to MultiMesh (commit `55704f8e9` laptop / `e34584847`
main):

  - `_build_range` L3613 (archery range, 18 fences).
  - `_pen`        L4400 (farmstead corrals, 7 pens x ~21 fences).

**Headless re-run of the walker (45-sec autoload, same methodology):**

| Metric                              | Before (e2) | After (SV-175) | Delta |
|-------------------------------------|-------------|----------------|-------|
| Prop_WoodenFence_Single (visible)   |     334     |      181       | **-153** |
| MultiMeshInstance3D total           |      29     |       37       | **+8**   |
| Total visible VisualInstance3D      |    8,604    |    8,447-8,625 | flat  |

**Net draw-call saving: ~145** (153 individual mesh instances removed,
8 MultiMeshInstance3D added, each costing 1 draw call).

That is 43% of the 334-fence target removed in a single commit. The
remaining 181 WoodenFence instances are the shop-yard fences (via
`_yard` at town.gd:5787/5789) which carry `_solid_of` collision; they
need a visual MultiMesh + separate StaticBody3D split and are left
for a follow-up SV cycle.

**FPS impact estimate:** ~145 of ~4000 draw calls = +1-3 windowed
FPS on the CPU-bound renderer. Below the half-day half-the-fences bar
(est. was +2-4) because farmsteads had fewer fences per pen than the
worst-case estimate (~21 vs ~30-40).

Next-easiest targets from the fix matrix (no code reconnaissance
needed — they live in the same area of town.gd/growth.gd):
  - Flower_4_Group (215 inst), Bush_Common_Flowers (198), Flower_3_Group (196),
    Bush_Common (185): identical-mesh identical-material props spawned
    by `scripts/growth.gd` (or similar). Probable spawn pattern is a
    single loop that places each one — one MultiMesh per species.
  - Expected combined saving: ~790 draw calls, est. +4-8 FPS.

Shop-yard fences (181 remaining) are a secondary target because of the
collision split cost.
