extends Node3D
## SV-214-C: launch gating flag. When false, the market auto-timer and the
## hero-return chance stop trying to open a festival; only viewer-triggered
## gift bits (which land through _fest_pending -> start_festival("gift"...))
## can start one. Flip to true in a later cycle once viewer-facing festival
## content has been tuned. See _festival_pass and the hero-return branch.
const ALLOW_AUTO_FESTIVAL := true   # Mr E 17 Dec: festivals are back on (the market one on its timer, the hero-return one at 40%); heroes below the scar are never called out

## Bellmire.
##
## ORDER MATTERS: roads are laid FIRST, then plots are derived from the roads.
## The previous version placed houses on hex centres at random yaw and it read
## as sheds in a field - nothing had a frontage because nothing had a street to
## face. A house must face a road, and must be positioned by its FACADE, not
## its centre, or its front wall ends up in the carriageway.
##
## Hexes are assigned to the NEAREST district centre, which gives irregular
## organic borders instead of radial sectors. Roof livery is the district
## signal, coloured by ADJACENCY: only four liveries for eight districts, so no
## two touching districts may share one.

## Four house shapes. DEPTH is measured from the imported glb (footprint +
## roof overhang) and sets how far the plot stands back from the road, so each
## model carries its own - one shared constant would put the deep ones in the
## carriageway, which is the bug that made the first town a canyon.
const HOUSES := {
    "a": {"path": "res://assets/buildings/mk_house_a.glb", "depth": 11.1},
    "b": {"path": "res://assets/buildings/mk_house_b.glb", "depth":  9.1},
    "c": {"path": "res://assets/buildings/mk_house_c.glb", "depth":  9.1},
    "d": {"path": "res://assets/buildings/mk_house_d.glb", "depth": 13.1},
    "lm_hall":      {"path": "res://assets/buildings/lm_hall.glb", "depth": 16.0},
    "lm_chapel":    {"path": "res://assets/buildings/lm_chapel.glb", "depth": 18.0},
    "lm_barracks":  {"path": "res://assets/buildings/lm_barracks.glb", "depth": 14.0},
    "lm_windmill":  {"path": "res://assets/buildings/lm_windmill.glb", "depth": 6.0},
    "lm_granary":   {"path": "res://assets/buildings/lm_granary.glb", "depth": 8.0},
    "lm_watermill": {"path": "res://assets/buildings/lm_watermill.glb", "depth": 8.0},
    "lm_workshop":  {"path": "res://assets/buildings/lm_workshop.glb", "depth": 12.0},
    "lm_sawmill":   {"path": "res://assets/buildings/lm_sawmill.glb", "depth": 12.0},
}
## Lore (world.json district_rules): "Each district has a centre hex; its
## landmark is planted first, its own trades nearest that heart."
const LANDMARKS := {"keep": ["lm_hall"], "temple": ["lm_chapel"], "garrison": ["lm_barracks"],
                    "mill": ["lm_windmill", "lm_granary"], "craft": ["lm_workshop"]}
## which shapes suit which district: trades get wide fronts, keep and garrison
## tall narrow blocks, homes the plainer two.
const DISTRICT_SHAPES := {
    "market":  ["c", "c", "a"], "craft":   ["c", "a", "d"],
    "keep":    ["b", "b", "a"], "garrison":["b", "a", "c"],
    "temple":  ["a", "b", "d"], "mill":    ["d", "a"],
    "homes_s": ["a", "d", "b"], "homes_w": ["a", "d", "b"],
}
const LIVERIES := ["blue", "green", "red", "yellow"]
const LIVERY_BANNER := {"blue": Color(0.16, 0.26, 0.62), "green": Color(0.18, 0.45, 0.20),
    "red": Color(0.62, 0.14, 0.12), "yellow": Color(0.85, 0.66, 0.16)}

const PROPS := "res://assets/props/"
const NATURE := "res://assets/nature/"
const MKPROPS := "res://assets/mkprops/"
## Quaternius props are modelled small; MegaKit houses are real-world size.
const PROP_SCALE := 1.45
## what stands on the market square, and what leans against a house front
const SQUARE_PROPS := ["Stall_Empty", "Stall_Cart_Empty", "Barrel_Apples",
                       "FarmCrate_Apple", "FarmCrate_Carrot", "Crate_Wooden",
                       "Bench", "Barrel"]
const STREET_PROPS := ["Barrel", "Crate_Wooden", "FarmCrate_Empty", "Bench",
                       "Anvil_Log", "Workbench"]
const TREES := ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4",
                "CommonTree_5", "Pine_1", "Pine_2", "Pine_3"]
const BUSHES := ["Bush_Common", "Bush_Common_Flowers"]

## SHARED MATERIALS. The house glb is exported with NO embedded textures
## (49.8 MB -> 0.75 MB). The kit's 26 textures live in the project ONCE, at
## 25.2 MB total, and every house points at the same StandardMaterial3D
## resources. Roof variants are built once at startup, not per instance.
const KIT_MATS := "res://assets/kit/materials/"
const KIT_MAT_NAMES := ["MI_Brick", "MI_UnevenBrick", "MI_Plaster", "MI_RockTrim",
                        "MI_RoundTiles", "MI_WoodTrim", "MI_WoodTrim_Wear",
                        "MI_WindowGlass", "MI_MetalOrnaments", "MI_Vine",
                        "MI_Cobble", "MI_Grass", "MI_Dirt"]

## roof tint per livery. red is left neutral - the kit's tiles are already
## terracotta, so tinting it red would just oversaturate.
const LIVERY_TINT := {
    "blue":   Color(0.58, 0.68, 0.95),
    "green":  Color(0.60, 0.65, 0.72),   # D27 (Mr. E 4 Dec): sage read as grass under sun and blended with the lawn; now muted slate so green district reads as slate-tile roof
    "red":    Color(1.00, 1.00, 1.00),
    "yellow": Color(1.00, 0.88, 0.52),
}

const SETBACK := 6.0          # road centreline -> facade
const ROAD_W := 9.0

## ---------------------------------------------------------------- terrain
## Bellmire is a valley market town, so the ground is a bowl: a FLAT floor
## under the built area and hills rising beyond it. Flat-in-the-middle is not
## laziness - it means streets stay walkable and houses never straddle a
## slope, without needing a separate flattening pass over road cells.
const VALLEY_R := 300.0        # radius of the flat floor (Mr E 15 Dec: bigger valley, fewer slopes; was 150)
const HILL_RISE := 26.0        # how high the rim gets
## the rally arena's flat plateau (valley.gd _arena builds the ring wall on it)
const ARENA_C := Vector2(88.0, -158.0)
const ARENA_R := 21.0
const ARENA_Y := 0.2
var _noise: FastNoiseLite
var _ridges: FastNoiseLite
const MOUNTAIN := Vector3(40.0, 175.0, -470.0)   # x, peak height, z
const MOUNTAIN_R := 120.0

## ---------------------------------------------------------------- river
## Bellmire is a valley MARKET town, so a river runs through the valley,
## south of the built core. It is a world-space polyline, not hex cells: it
## has to bend freely and cut a gorge where it leaves through the hills.
## Water sits at a fixed level; the ground is carved under it with a smooth
## bank so there is no cliff edge at the waterline.
const RIVER_W := 7.0           # half-width of open water
const RIVER_BANK := 9.0        # extra width over which the bank slopes in
const RIVER_BED := -2.6
const WATER_Y := -0.9
## D12: the ford west of the bridge (valley.gd) - a gravel bar just above the water
const FORD_X := -150.0
const FORD_Y := -0.75
## Mr E 16 Dec: people waded under the bridge - a walker's height came from the riverbed. These decks are floor.
var _decks: Array = []           # [x, half width, z0, z1, top y]
const DECK_RAMP := 2.5           # walked up to over this much ground at each end
var ford_x := FORD_X
var valley = null              # D12: Valley - the country beyond the wall
var biomes = null              # scripts/biomes.gd: the ring of places round it
var river_pts: PackedVector3Array = PackedVector3Array()
var _bridge_z := 0.0

var district_of := {}         # Vector2i -> district id
var centre_of := {}           # district id -> Vector2i
var livery_of := {}           # district id -> livery
var road_cells := {}          # Vector2i -> true
var plots := []               # {cell, pos, yaw, district}
var _mat := {}                # material name -> shared resource
var _roof := {}               # livery -> shared tinted roof material
var _scene := {}              # shape key -> PackedScene
var square := {}              # Vector2i -> true, the market square
var _props_made := 0
var _nature_made := 0
var _rejected := 0
var _overlap_dropped := 0
var _wall_info := {}
var wall_parts: Array = []     # wall blocks, merlons, towers, gate arches (D3: palisade -> stone)
var _gate_tower_nodes: Array = []  # S313: [{pos: Vector3, node: Node3D}]
var _gate_span_nodes: Array = []   # S313: [{pos: Vector3, yaw: float, xscale: float, node: Node3D}]
var _gate_tier := 1                # S313: decorative tier of gate art meshes
var _smithy_node: Node3D = null    # S314: current smithy yard GLB instance
var _smithy_pos := Vector3.ZERO    # S314: smithy GLB position (for swap)
var _smithy_yaw := 0.0             # S314: smithy GLB rotation (for swap)
var _smithy_tier := 1              # S314: decorative tier of smithy art mesh
var growth = null              # scripts/growth.gd - what the town level shows (D3)
var _sound_level := 0          # S1: the last level shown (the fanfare plays only going up)
var tiers = null               # S172: scripts/town_tiers.gd, the bellmire-town/2 reader (words only, for now)
var _tiers_level := 1          # S172: the last level the tier crier diffed from
const TIER_CRIES_PER_LEVEL := 3 # S172: at most this many building lines per level-up, so the feed is not flooded
var _crier_ref: Townsfolk       # S209: the town crier body, so hour_cries can swap its shout_lines
var _hour_cries: Dictionary = {} # S209: lore_lines town_buildings.hour_cries[tier][slot] -> Array
var _crier_slot := ""            # S209: last time-of-day slot set on the crier (dawn|noon|dusk|night)
## S173: the square's well wears art's tier meshes (assets/buildings/town_well_t1..t4.glb,
## docs/art/TOWN_WELL_TIERS.md). OFF until a gated seat has rendered it: flip to true only after
## LOOKING at the square at levels 1, 3 and 6+ against a hero. Off = the procedural well, unchanged.
const WELL_TIER_MESHES := true    # S177: flipped after the L1/L3/L6 render
const WELL_TIER_SCALE := 1.0   # art fit the meshes 1:1 to the Knight body; re-check at the render
var _well_parts: Array = []    # S173: the procedural well's nodes, hidden while a tier mesh stands
var _well_at := Vector3.ZERO   # S173: the well's ground point (ring on the pivot, per art's contract)
var _well_mesh: Node3D = null
var _well_path := ""
## S178: the Chief's Hall wears art's tier meshes (assets/buildings/town_hall_t1..t3.glb,
## docs/art/TOWN_HALL_LADDER.md - one shared pivot, so the swap happens at the lm_hall node's own
## origin, as a CHILD of it, and growth.gd's visibility on that node still governs). The tier is
## town_tiers.tier_of() on the layout's lm_hall entry. OFF = lm_hall.glb, unchanged.
const HALL_TIER_MESHES := true    # S178: flipped after the L1/L5/L9 render
## S178: tier 3's paved court runs ~4 m past lm_hall's plot and its iron railing lands ACROSS THE
## ROAD (renders/cycles/20261128_s178/hall_level9.png; docs/art/TOWN_TIER_FIT_SPEC.md predicted it).
## Art measured t3 at 13.802 x 15.706 against the 13.80 x 15.70 plot and fixed the gable winding.
## S182: flipped after an IN-GODOT render at L9 (renders/cycles/20261128_s182/hall_level9, wide_level9,
## top_level9): t3 stands on its own plot, nothing crosses the road, the gable reads textured.
const HALL_T3_FITS := true
var _hall_node: Node3D = null      # S178: the lm_hall.glb instance (its meshes hide under a tier)
var _hall_dress: Array = []        # S178: inscription, wall banners, lamps, flagpole sized to lm_hall
var _hall_mesh: Node3D = null
var _hall_path := ""
## S179: the inn wears art's tier meshes (assets/buildings/town_inn_t1..t3.glb, inngen.py; words
## landmarks.inn). The layout has no inn plot, so the inn is the MARKET TAVERN - the first
## SHOP_PLAN tavern, which already carries the tables and the seats. The tier mesh stands at that
## house's own pivot and yaw, as a CHILD with the house's variety scale undone (art is 1:1);
## the house hides under it. Tier = town_tiers.tier_of on a synthetic {level: 1} entry with
## family "inn" (the clock 1/5/9). OFF = the house, unchanged. A var so a shot tool can force it.
const INN_TIER_MESHES := true     # S179: flipped after the L1/L5/L9 render
var inn_tier_on := INN_TIER_MESHES
var _inn_plot: Dictionary = {}
var _inn_mesh: Node3D = null
var _inn_path := ""
## S180: the barracks wears art's tier meshes (assets/buildings/town_barracks_t1..t3.glb,
## barracksgen.py; one shared core-centre pivot, so - as the hall - the tier mesh is a CHILD of the
## lm_barracks node at its origin and growth.gd's visibility on that node still governs). Tier =
## tier_of() on the layout's lm_barracks entry. lm_barracks' own drill yard and wall liveries were
## placed for its 14 m block, and t2/t3 carry their own yard, dummies and flags, so that dressing
## stands only while lm_barracks does. OFF = lm_barracks.glb, unchanged. A var so a shot tool can force it.
const BARRACKS_TIER_MESHES := true     # S180: flipped after the L1/L5/L9 render
var barracks_tier_on := BARRACKS_TIER_MESHES
var _barracks_node: Node3D = null
var _barracks_dress: Array = []
var _barracks_mesh: Node3D = null
var _barracks_path := ""
## S187: the granary wears art's tier meshes (assets/buildings/town_granary_t1..t3.glb,
## granarygen.py; words landmarks.granary). Art's pivot is FRONT-ANCHORED on lm_granary's own
## front wall line and all three tiers fit inside its 8 m footprint, so - as the barracks - the
## tier mesh is a CHILD of the lm_granary node at its origin and growth.gd's visibility on that
## node still governs. The granary has no layout entry, so tier = tier_of on a synthetic
## {family: "granary", level: 1} entry (the shared 1/5/9 clock, as the inn). The forecourt sacks
## and crate stand outside the footprint and stay. OFF = lm_granary.glb, unchanged.
## Bellmire's mill district fits only the windmill (bellmire.json has no lm_granary), so the
## granary a viewer actually sees is the FARMSTEAD BARN - the same lm_granary.glb at its own
## pivot - and the ladder hangs there. A placed lm_granary landmark takes precedence.
const GRANARY_TIER_MESHES := true     # S187: ON - rendered at L1/L5/L9 and looked at
var granary_tier_on := GRANARY_TIER_MESHES
var _granary_node: Node3D = null
var _granary_mesh: Node3D = null
var _granary_path := ""
## S188: the chapel wears art's tier meshes (assets/buildings/town_chapel_t1..t3.glb, chapelgen.py,
## docs/art/TOWN_CHAPEL_LADDER.md). Art's pivot IS lm_chapel's own (t3's nave centre), the street
## wall and the door (model x -1.0) are fixed on all three tiers and the nave grows backwards, so -
## as the barracks - the tier mesh is a CHILD of the lm_chapel node at its origin and growth.gd's
## visibility on that node still governs. Tier = tier_of() on the layout's lm_chapel entry (b002).
## t2/t3 hang their own bell in their own belfry, and t1 has no tower, so the procedural bell
## (hung at g+11.4 for lm_chapel's tower) hides while a tier mesh stands. The door glow, reading
## stand, candle-stands and the grave garden stand outside the footprint and stay. OFF = lm_chapel.glb.
const CHAPEL_TIER_MESHES := true      # S188: ON - rendered at L1/L5/L9 and looked at
var chapel_tier_on := CHAPEL_TIER_MESHES
var _chapel_node: Node3D = null
var _chapel_dress: Array = []
var _chapel_mesh: Node3D = null
var _chapel_path := ""
## S189: the watermill wears art's tier meshes (assets/buildings/town_watermill_t1..t3.glb,
## watermillgen.py, docs/art/TOWN_WATERMILL_LADDER.md). Art's pivot IS lm_watermill's own (plot
## +-4.12 x +-4.85, the same box), the street wall is pinned and the door bay never moves, and all
## three hold the 8.0 m depth so the wheel stays on the back wall - so, as the granary, the tier
## mesh is a CHILD of the lm_watermill node at its origin. THE WHEEL IS NOT IN ANY MESH: it is
## built by _watermill_at as a SIBLING of the mill node (parented to the town root), so hiding the
## node's own children never touches it. T1 has no door and no walls by spec - not a fault.
## Tier = tier_of on a synthetic {family: "watermill", level: 1} entry (the shared 1/5/9 clock).
## Only the town's own mill (_build_watermill) wears it; the valley's Ford Mill keeps lm_watermill.
const WATERMILL_TIER_MESHES := true   # S189: ON - rendered at L1/L5/L9 with the wheel turning
var watermill_tier_on := WATERMILL_TIER_MESHES
var _watermill_node: Node3D = null
var _watermill_wheel: Node3D = null
var _watermill_mesh: Node3D = null
var _watermill_path := ""
var _watermill_last: Array = []       # [house, wheel] of the most recent _watermill_at
## S190: the windmill wears art's tier meshes (assets/buildings/town_windmill_t1..t3.glb,
## windmillgen.py, docs/art/TOWN_WINDMILL_LADDER.md). Art's pivot IS lm_windmill's own (plot
## x +-2.8253, y +-2.7135, street wall pinned), so - as the granary - the tier mesh is a CHILD of
## the lm_windmill node at its origin and growth.gd's visibility on that node still governs.
## THE SAILS ARE NOT IN ANY MESH: _dress_landmarks builds the hub as a SIBLING of the mill node
## (parented to the town root) at ground + 8.2 m. Art measured t2 (top 11.688) and t3 (17.107)
## carry that hub and t1 (a roofed horse mill, top 4.515) does NOT - 4.035 m of air under it - so
## the hub HIDES while t1 stands and shows on t2/t3. Tier = tier_of on a synthetic
## {family: "windmill", level: 1} entry (the shared 1/5/9 clock). OFF = lm_windmill.glb + sails.
const WINDMILL_TIER_MESHES := true    # S190: ON - rendered at L1/L5/L9 and looked at
var windmill_tier_on := WINDMILL_TIER_MESHES
var _windmill_node: Node3D = null
var _windmill_hub: Node3D = null
var _windmill_mesh: Node3D = null
var _windmill_path := ""
## S191: the ordinary shape-"a" house wears art's tier ladder (assets/buildings/town_house_a_t1..t3.glb,
## housegen.py, docs/art/TOWN_HOUSE_A_LADDER.md; shared footprint-centre pivot, base at z 0, no tier
## deeper than mk_house_a, so HOUSES.a.depth stands). On every plain shape-"a" plot (no landmark, not
## the inn's tavern) the tier mesh is a CHILD of the house node at its own origin - growth.gd's
## visibility on the house still governs, and the variety scale is KEPT (an ordinary house, not a 1:1
## landmark). _dress(mesh, livery) runs on each tier, so the district roof tint lands on t1's salvaged
## tile ridge too. Tier = tier_of on a synthetic {family: "house_a", level: 1} (the shared 1/5/9
## clock). Shapes b, c and d got their own ladders at S192/S193. OFF = mk_house_a.glb on every plot.
const HOUSE_A_TIER_MESHES := true     # S191: ON - rendered at L1/L5/L9 and looked at
var house_a_tier_on := HOUSE_A_TIER_MESHES
var _house_a_path := ""               # the tier every plain shape-a plot wears now
var house_a_swapped := 0              # how many plots wear it (read by the S191 shot)
## S192: shape "b" wears art's ladder the same way (assets/buildings/town_house_b_t1..t3.glb,
## housegen.py shape b, renders/art/town/house_b/_report.json: footprint 5.51 x 7.59 = mk_house_b's own,
## base at z 0, so HOUSES.b.depth 9.1 stands). Same shared 1/5/9 clock, same child-at-own-origin,
## same _dress per tier, through the same swap as shape a. OFF = mk_house_b.glb on every plot.
const HOUSE_B_TIER_MESHES := true     # S192: ON - rendered at L1/L5/L9 and looked at
var house_b_tier_on := HOUSE_B_TIER_MESHES
var _house_b_path := ""
var house_b_swapped := 0
## S193: shapes "c" and "d" wear art's ladder the same way (town_house_c_t1..t3.glb, town_house_d_t1..t3.glb,
## housegen.py; renders/art/town/house_c|d/_report.json: t2/t3 footprints equal mk_house_c's 9.95 x 10.33
## and mk_house_d's 8.25 x 11.85, t1 smaller, every tier base at z 0, so HOUSES.c/d depth stand).
## Same shared 1/5/9 clock, same child-at-own-origin, same _dress, same _swap_house_shape().
## With these all four ordinary shapes grow. OFF = the shape's mk_house_<x>.glb on every plot.
const HOUSE_C_TIER_MESHES := true     # S193: ON - rendered at L1/L5/L9 and looked at
var house_c_tier_on := HOUSE_C_TIER_MESHES
var _house_c_path := ""
var house_c_swapped := 0
const HOUSE_D_TIER_MESHES := true     # S193: ON - rendered at L1/L5/L9 and looked at
var house_d_tier_on := HOUSE_D_TIER_MESHES
var _house_d_path := ""
var house_d_swapped := 0
## S194: the sawmill wears art's tier meshes (assets/buildings/town_sawmill_t1..t3.glb,
## sawmillgen.py; words town_buildings.sites.sawmill). Art FRONT-ANCHORED the ladder on lm_sawmill's
## own pivot (street wall fixed on all three tiers, the shed grows backwards, t3 lands on lm_sawmill's
## 8.013 m), so the lumberjack's work site - derived from the door in _build_sawmill - never moves.
## As the granary: the tier mesh is a CHILD of the lm_sawmill node at its origin, the lm children hide,
## and the yard's log piles and stumps (siblings, not children) stay. No layout entry, so tier =
## tier_of on a synthetic {family: "sawmill", level: 1} (the shared 1/5/9 clock). OFF = lm_sawmill.glb.
const SAWMILL_TIER_MESHES := true     # S194: ON - rendered at L1/L5/L9 and looked at
var sawmill_tier_on := SAWMILL_TIER_MESHES
var _sawmill_node: Node3D = null
var _sawmill_mesh: Node3D = null
var _sawmill_path := ""
## S196: the workshop wears art's tier meshes (assets/buildings/town_workshop_t1..t3.glb,
## workshopgen.py; words town_buildings.landmarks.workshop). Art authored the ladder 1:1 on
## lm_workshop's own pivot (front line -6.0, door x +1.0 on every tier), so the smith's work spot and
## the yard (workbench, drawers, crate, barrel, timber stack, livery banner - siblings, not children)
## never move. Same recipe as the granary: the tier mesh is a CHILD of the plot's lm_workshop node,
## the lm children hide. Tier = tier_of on a synthetic {family: "workshop", level: 1}. OFF = lm_workshop.glb.
const WORKSHOP_TIER_MESHES := true    # S196: ON - rendered at L1/L5/L9 and looked at
var workshop_tier_on := WORKSHOP_TIER_MESHES
var _workshop_node: Node3D = null
var _workshop_mesh: Node3D = null
var _workshop_path := ""
## S197: the mine wears art's tier ladder (assets/buildings/town_mine_t1..t3.glb, tools/art/minegen.py;
## words town_buildings.sites.mine). Art built it on _build_mine's own anchor `best` (the mouth, fixed
## on all three tiers; front +Z = face; portal face at +0.30 = the engine's own frame line) and the
## works grow BACKWARDS and up. _build_mine has no landmark node, so it makes one (_mine_node) at the
## anchor; the procedural mouth plug, two posts and lintel are the parts the mesh replaces and hide
## (_mine_proc). The rocks, rails, sleepers, wagon, pebbles and track are NOT in the mesh and stay.
## The mouth lamp shows only at t3 ("lit"; t1/t2 are unlit by art's spec) or with no mesh. OFF = boxes.
const MINE_TIER_MESHES := true        # S197: ON - rendered at L1/L5/L9 and looked at
var mine_tier_on := MINE_TIER_MESHES
var _mine_node: Node3D = null
var _mine_mesh: Node3D = null
var _mine_path := ""
## S200: the town wall wears art's tier ladder (assets/buildings/town_wall_t1..t3.glb,
## tools/art/wallgen.py, docs/art/TOWN_WALL_TIERS.md). Art authored each tier INSIDE _build_wall's
## own unit box (the default BoxMesh, AABB -0.5..0.5, measured 10:40 29 Nov), so the chord transforms
## are reused untouched: the tier Mesh replaces the BoxMesh on the block MultiMesh, the stone
## material_override is DROPPED for it (left on, it paints all three tiers one grey), and the
## procedural merlons hide (the tiers carry their own). OFF until art's .import siblings land and the
## wall is rendered and looked at - with no sidecar mesh_for returns "" and the box wall stands.
## KNOWN, NOT FIXED HERE: the block's height is hi - lo = 6.0 + |terrain delta| along the chord, so on
## a slope the tier stretches (1 m delta = 17% taller stakes). Measure it with height_at on the real
## ellipse when the wall goes ON.
## S201: RENDERED AND STILL OFF. The sidecars landed and the wall was looked at (renders/cycles/20261129_s201):
## t1 and t2 are SEVERAL meshes each (t1 earth + stakes, t2 hoard + patch + rubble) and _show_wall_tier
## puts only the FIRST on the MultiMesh - L1 drew a bare earth kerb, L5 a floating hoarding. t3 (one
## mesh) is right. Fix: one MultiMesh per mesh node, all sharing the chord transforms. Slope stretch
## measured: max terrain delta 0.12 m over 236 blocks, and _wall_tier_xf holds each tier at its own height (S202 WALL_TIER_H).
## S202: ON. Every mesh of every tier is drawn (_wall_extra), and the wall gains height per tier.
const WALL_TIER_MESHES := true        # S202: ON - all meshes drawn, rendered at L1/L5/L9 and looked at
var wall_tier_on := WALL_TIER_MESHES
var _wall_blocks_mmi: MultiMeshInstance3D = null
var _wall_merl_mmi: MultiMeshInstance3D = null
var _wall_bx: Array[Transform3D] = []
var _wall_stone: Material = null
var _wall_path := ""
var _wall_extra: Array[MultiMeshInstance3D] = []   # S202: meshes 2..n of a tier
var _mine_proc: Array = []
var _mine_rear: Array = []                       # S199: crag + inner rear shoulders that bury the t2/t3 works
var _mine_glow: Node3D = null
## S184: the market wears art's FOUR-stage ladder (assets/buildings/town_market_t1..t4.glb,
## marketbuild.py, docs/art/TOWN_MARKET_STAGES.md; one shared footprint-centre pivot). The stage
## is content's own clock, lore_lines town_buildings.market_growth, levels 1 / 4 / 8 / 12 - so the
## bands are L1-3 -> t1, L4-7 -> t2, L8-11 -> t3, L12+ -> t4, read off stage_index(), never a
## second copy. The well owns the square's centre, so the market stands on the stall ring slot
## with the most room to the nearest house, its front (+Z) to the well; that slot's stall prop
## hides under it (its nav carve and merchant post stay). OFF = the procedural stall ring, unchanged.
const MARKET_TIER_MESHES := true      # S186: ON - stage footprint carved into the nav (S185), founding carve before the one boot bake
var market_tier_on := MARKET_TIER_MESHES
const SPECIAL_TIER_MESHES := true    # S217: ON - tier meshes for stables/guild/bathhouse/mage_tower
var special_tier_on := SPECIAL_TIER_MESHES
var _market_slot := -1
var _market_slot_at := Vector3.ZERO
var _market_slot_yaw := 0.0
var _market_slot_prop: Node3D = null
var _market_mesh: Node3D = null
var _market_path := ""
var _market_rect: Array = []          # S185: the stage's footprint in _solid_rects (carved into the nav)
var market_rebakes := 0
var _stall_nodes: Array = []   # S184: the stall ring's prop nodes, in _stalls order
var _scar := Vector3.ZERO      # centre of the wild-magic scar (dungeon mouth beyond it)
var _north_from := Vector3.ZERO  # where the Delvers' Road leaves the ring
var _scar_info := {}
var _fields := []             # [centre, fwd, side, half_w, half_d]
var farms := []
var _farm_frames := []       # [hp, fw, sd, side sign]
var animals: Array = []
var roster: Roster
var chat: ChatCmd
var bank: Node  # Bank (System 25)
var inn: Node  # Inn (System 37)
var daily: Node  # Daily (System 22)
var errand: Node  # Errand (System 15)
var dropbag: Node  # Dropbag (S274)
var morality: Node  # Morality (System 44)
var season: Node  # Season (System 30)
var achievements: Node  # Achievements (System 32)
var crafting: Node  # Crafting (System 26)
var scout: Node  # Scout (System 27)
var bounty: Node  # Bounty Board (System 28)
var notifications: Node  # Notifications (System 36)
var training_ground: Node  # Training Ground (System 17)
var rally: Node  # Rally (System 23)
var bets: Node  # Spectator Bets (System 31)
var retreat: Node  # Retreat (System 24)
var viewer_shop: Node  # Viewer Shops (System 29)
var shadow_hall: Node  # Shadow Hall extras (System 43)
var orders: Node       # B2: the Witches' Coven and the Assassins' Guild (scripts/orders.gd)
var shadow_board: Node  # Dark Guild contract board (FX-6 E), members only
var reputation: Node  # Guild standing, Bellmire Guild / Dark Guild (FX-37)
var gold_sinks: Node  # Per-viewer gold-spend tracker (FX-38)
var events_pub: Node  # Town Events aggregator for the hub (FX-26)
var dice_table: Node  # The Dice Table, viewer vs house 2d6 (FX-39)
var encyclopedia: Node  # System 41 Encyclopedia tracker (FX-54)
var _rs_linked := false
var heroes := {}             # user_id -> HeroBody
var feed: Array = []
## D60: the hub's Chronicle wants WHO a line is about and WHAT KIND of event it is. town.feed
## stays plain text (feed_hud, the crier, the director and every raiser read strings), so a
## raiser that KNOWS its subject tags the line it has just appended: tag_feed(kind, [hero
## names]). Keyed by the exact text, bounded; snapshot_pub reads it when it stamps the line.
## Untagged lines simply carry no who/kind - never a guess.
var feed_tags: Dictionary = {}
## T5: the viewer rolls, newest first - TwitchEventSub.viewer_roll writes it, snapshot_pub
## publishes it as `rolls` for the hub's die (H9/H27). The hub only displays; the game rolls.
var viewer_rolls: Array = []
## SV-180-F-C: the live-law mirror. TwitchEventSub.laws_in_effect() keeps this
## in sync via _mirror_laws_to_town(); snapshot_pub publishes it as
## `laws_in_effect` for the hub.
var viewer_laws: Array = []
## SV-181-B: the AutoDirector lives under RtsCamera; twitch_eventsub.gd looks
## it up through director() to call its add_cut(). Cached once found.
var _director_cache: Node = null

func director() -> Node:
    if _director_cache != null and is_instance_valid(_director_cache):
        return _director_cache
    # SV-203-A: live verify (2026-12-12) showed town.director() returning a
    # dangling Object reference even after is_instance_valid cleared it -
    # `jestiny_intro add_cut SKIPPED  dir=<Object#null>`. The AutoDirector is
    # always a child of the RtsCamera that town itself added at _ready; go to
    # that rig directly and read its exported `director` property instead of
    # relying on find_child recursion through unowned nodes.
    _director_cache = null
    for c in get_children():
        if c is RtsCamera:
            var d = c.get("director")
            if d != null and is_instance_valid(d):
                _director_cache = d
                return _director_cache
    # Fallback: deep find_child when the rig isn't yet set up (first-frame
    # defer window) or the `director` field is still null.
    var found := find_child("AutoDirector", true, false)
    if found != null and is_instance_valid(found):
        _director_cache = found
    return _director_cache

## SV-181-B: pose lookup for the AutoDirector's Twitch-event cuts. Each key
## maps to an existing town landmark; unknown keys fall back to the market
## square (always set). twitch_eventsub.gd calls this via town.call so it
## works from any autoload context.
func director_pos(key: String) -> Vector3:
    match key:
        "gate", "town_gates":
            return call("_gate", -1.0) if has_method("_gate") else _market_pos
        "scar", "scar_mouth":
            if typeof(_scar_info) == TYPE_DICTIONARY and (_scar_info as Dictionary).has("mouth"):
                return (_scar_info as Dictionary)["mouth"]
            return _market_pos
        "inn":
            return tavern_at if tavern_at != Vector3.INF else _market_pos
        "well":
            return _well_at if _well_at != Vector3.ZERO else _market_pos
        "forge", "smithy":
            return _smithy_pos if _smithy_pos != Vector3.ZERO else _market_pos
        _:
            # square / town_square / guild_hall / quest_board / oracle /
            # dice_table and anything else: default to the market square.
            return _market_pos

const FEED_TAG_MAX := 256
# D20b: civic moods the townsfolk read. A raid clears the streets - ordinary
# folk flee indoors (is_raid_on reads raids._live); a festival gathers them in
# the market square. Market bustle is D20a's midday errands; the festival is new.
var festival := false
var festival_name := ""      # FX-26: what the running festival is called (set at start, cleared at the end)
const FEST_NAMES := {"market": "Market Day Festival", "raid": "Victory Festival", "level": "Town Level Festival", "hero": "Hero's Feast", "gift": "Gift Festival", "grand": "Grand Festival of Bellmire"}
var festival_at := Vector3.ZERO
var _fest_t := randf_range(150.0, 260.0)
var _fest_census_t := 5.0
var _bury_fixed := 0
var _bury_max := 0.0
var _bury_total := 0
var _fest_left := 0.0
static var fests := 0            # tools/_d20b_test.gd
## D29: the working town has a VOICE. D42 gave footfalls and folk their voices;
## a town also RINGS - the smith on his anvil, trade at the market. These fire
## from the work STATIONS (not per-NPC), daytime only, never under a raid or at
## night, and 3D so they carry only to a pane near the station like every other
## town sound. The silent-town complaint (D29) named "work" among the missing.
var _work_t := randf_range(1.5, 3.0)
var work_plays := 0              # tools/_d29_test.gd (smith + market work sounds)
## D6: Bellmire's named people and their days (scripts/notables.gd)
var notables: Notables
var harbinger_node = null
var strays_node = null
var dragon_event = null
const PointShows := preload("res://scripts/point_shows.gd")
var supporters: Node
var menagerie: Node3D
var soundtrack: Node          # 18 Dec: the music slot, voices, weather sound (scripts/soundtrack.gd)
var point_shows: Node = null
var exchange = null                 # B4: the consignment stall (scripts/exchange.gd)
var exchange_spot := Vector3.ZERO
var _exchange_goods: Node3D = null
var _exchange_seen := ""
var chatter_node = null
var wildlife_node = null
## the valley's stock (Economy: a port of the old Sim). Delves bring ore,
## stone, salvaged gear and potions home into it.
var economy: Economy
## the viewers' party goes in together: once nobody queued is still on the road
## to the scar (a few seconds after the last arrives), or 45 s after the first
## arrival with whoever is there - and never while their last delve is below
const MUSTER_HOLD := 20.0    # Mr. E: min seconds to gather a party before a cleared road launches it
var _muster_t := -1.0
var _since_last := 0.0

func _viewer_muster(delta: float) -> void:
    if _muster_t < 0.0 or _at_mouth.is_empty() or delve != null:
        return
    _muster_t += delta
    _since_last += delta
    var on_road := 0
    for uid in chat.away:
        if String(chat.away[uid]) == "on the road to the scar":
            on_road += 1
    # Mr. E: hold the mouth open a short while so others can !delve / "Join the delve"
    # and go in TOGETHER - a lone arrival no longer launches a party of one instantly.
    if _muster_t > MUSTER_CAP or (on_road == 0 and _since_last > 4.0 and _muster_t >= MUSTER_HOLD):
        _muster_t = -1.0
        _begin_delve()
var raids: Raids
var adventurers: Adventurers
var daylight: Daylight
var persist := false
var _save_t := 30.0
var _shop_frame := {}          # kind -> [yard, side, fwd]
var _piles := {}               # good -> [count, Node3D holder]

## Toon Grass (Francisco Cidade, CC0): blades laid around the camera in one MultiMesh. The free shader grows on flat
## ground only, so assets/toon_grass/toon_grass.gdshader was extended: it reads a baked height texture and keeps
## blades off the town's dirt, the scar and the water, using the same rules as ground.gdshader.
func _build_toon_grass() -> void:
    var gp := "res://assets/toon_grass/toon_grass.gd"
    var mp := "res://assets/toon_grass/toon_grass_material.tres"
    if not ResourceLoader.exists(gp) or not ResourceLoader.exists(mp):
        return
    var half := 380.0
    var n := 384
    var img := Image.create(n, n, false, Image.FORMAT_RF)
    for j in range(n):
        var z := (float(j) + 0.5) / float(n) * half * 2.0 - half
        for i in range(n):
            var x := (float(i) + 0.5) / float(n) * half * 2.0 - half
            img.set_pixel(i, j, Color(height_at(x, z), 0.0, 0.0, 1.0))
    var mat := (load(mp) as ShaderMaterial).duplicate() as ShaderMaterial
    mat.set_shader_parameter("use_height", true)
    mat.set_shader_parameter("height_tex", ImageTexture.create_from_image(img))
    mat.set_shader_parameter("height_half", half)
    mat.set_shader_parameter("town_mask", _town_mask())
    mat.set_shader_parameter("mask_half", MASK_HALF)
    mat.set_shader_parameter("water_y", WATER_Y)
    mat.set_shader_parameter("scar_c", _scar)
    mat.set_shader_parameter("scar_r", SCAR_R)
    if biomes != null:
        for z in ["snow", "rock"]:
            mat.set_shader_parameter(z + "_zone", biomes.zones[z])
    var g: Node3D = (load(gp) as GDScript).new()
    g.name = "ToonGrass"
    g.set("material", mat)
    g.set("radius", 32.0)
    g.set("fade_width", 10.0)
    g.set("spacing", 0.22)
    g.set("height_range", Vector2(-5.0, 150.0))
    add_child(g)
    print("[GRASS] toon grass on: radius 32, spacing 0.22")

## the armourer's display rack, in the yard's own frame (x along the street, y toward it). It stood at
## (3.0, -1.6), inside the tier price rack and behind a training dummy.
const ARMOR_RACK := Vector2(-2.0, 2.5)

## The stock you can SEE: an ore heap in the smithy yard, salvaged gear laid
## out at the armourer's, potions on the apothecary's shelf. Rebuilt only when
## a visible count changes.
func _stock_piles() -> void:
    if economy == null:
        return
    _pile("ore", clampi(int(economy.stock["ore"] / 3.0), 0, 14))
    _pile("gear", clampi(int(economy.stock["gear"]), 0, 8))
    _pile("potion", clampi(int(economy.stock["potion"]), 0, 10))

func _pile(good: String, n: int) -> void:
    var old: Array = _piles.get(good, [-1, null])
    if int(old[0]) == n:
        return
    if old[1] != null and is_instance_valid(old[1]):
        (old[1] as Node).queue_free()
    var holder := Node3D.new()
    holder.name = "pile_" + good
    add_child(holder)
    _piles[good] = [n, holder]
    match good:
        "ore":
            if not _shop_frame.has("blacksmith"):
                return
            var fr: Array = _shop_frame["blacksmith"]
            var c: Vector3 = fr[0] + fr[1] * -3.0 + fr[2] * -1.65   # between the whetstone and the metal crate, clear of the anvil
            var ore := StandardMaterial3D.new()
            ore.albedo_color = Color(0.30, 0.29, 0.33)
            ore.roughness = 0.55
            ore.metallic = 0.35
            var rust := StandardMaterial3D.new()
            rust.albedo_color = Color(0.52, 0.30, 0.18)
            rust.roughness = 0.8
            # a mound: a ring on the ground, the rest stacked toward the middle
            for i in n:
                var ring := 0 if i < 7 else 1
                var a := float(i) * 2.399
                var r := (0.6 if ring == 0 else 0.25) + 0.05 * float(i % 3)
                var q := c + Vector3(cos(a) * r, 0, sin(a) * r)
                var g := height_at(q.x, q.z) + (0.0 if ring == 0 else 0.32)
                _pile_item(holder, NATURE + ("Rock_Medium_%d.gltf" % (1 + i % 3)), Vector3(q.x, g, q.z), a, 0.32, ore if i % 4 != 3 else rust)
        "gear":
            if not _shop_frame.has("armorer"):
                return
            var fr: Array = _shop_frame["armorer"]
            # Mr E 15 Dec: they lay in the grass beside the armourer's, the racks stood empty. Now they hang ON
            # the armourer's weapon rack (placed in _dress_local at side 3.0, forward -1.6, yaw +PI): two rows of
            # four, blade up / shield upright, centred on the rack's depth so they show from either side.
            var rack_c: Vector3 = fr[0] + fr[1] * ARMOR_RACK.x + fr[2] * ARMOR_RACK.y
            var rack_yaw: float = atan2(fr[2].x, fr[2].z) + PI
            var rack_x: Vector3 = Basis(Vector3.UP, rack_yaw) * Vector3.RIGHT
            var street: Vector3 = fr[2]
            var ground := height_at(rack_c.x, rack_c.z)
            # Mr E 16 Dec: swords and shields ran through each other and the shields showed the street their
            # backs. Swords stand blade-up on one half, shields hang two by two on the other, bosses outward.
            for i in n:
                var k := i / 2
                if i % 2 == 0:
                    var q: Vector3 = rack_c + rack_x * (-0.75 + float(k) * 0.23) + street * 0.14
                    _pile_item(holder, PROPS + "Sword_Bronze.gltf", Vector3(q.x, ground + 0.45, q.z), rack_yaw, 0.9, null)
                else:
                    var q: Vector3 = rack_c + rack_x * (0.20 + float(k % 2) * 0.50) + street * 0.24
                    _pile_item(holder, PROPS + "Shield_Wooden.gltf", Vector3(q.x, ground + 0.55 + float(k / 2) * 0.50, q.z), rack_yaw + PI, 0.75, null)
        "potion":
            var sh = _shop_frame.get("apo_shelf")
            if sh == null or not is_instance_valid(sh):
                return
            var shelf: Node3D = sh
            var b := shelf.global_transform.basis
            var top := _top(shelf)
            var nms := ["Potion_1.gltf", "Potion_2.gltf", "Potion_4.gltf", "Bottle_1.gltf"]
            for i in n:
                var dx := -0.72 + float(i) * 0.16
                var q := shelf.global_position + b.x.normalized() * dx
                _pile_item(holder, PROPS + String(nms[i % 4]), Vector3(q.x, top - 0.02, q.z), shelf.rotation.y + float(i) * 0.7, PROP_SCALE * 0.8, null)

func _pile_item(holder: Node3D, path: String, at: Vector3, yaw: float, s: float, mat: Material) -> Node3D:
    if not ResourceLoader.exists(path):
        return null
    if not _scene.has(path):
        _scene[path] = load(path)
    var n: Node3D = _scene[path].instantiate()
    n.scale = Vector3.ONE * s
    n.position = at
    n.rotation.y = yaw
    holder.add_child(n)
    if mat:
        for m in n.find_children("*", "MeshInstance3D", true, false):
            (m as MeshInstance3D).material_override = mat
    return n
var stores: Dictionary:
    get: return economy.stock if economy else {}

func receive_haul(h: Dictionary) -> void:
    for k in h:
        economy.add(String(k), float(h[k]))
    _stock_piles()          # on-screen event lines (anonymous IRC is read-only)
var delve: Delve = null
var _at_mouth: Array = []
var _birds := []
var _herds := []             # D20c: Animal.HerdMind per grazing herd (drift + cohesion)
var _flocks := []            # D20c: bird-flock state dicts (wheel + migrate together)
var _pens := []
var _pulses := []             # [light, base energy, speed, phase]
var _furniture := {}
var docks := []               # [dock end Vector3, forward Vector3]
var anglers: Array = []
var fishing_log: Array = []     # every catch: {who, item, value}
var _sites := []             # workplaces outside the wall: {landmark, door, door_in}
var _spinners := []           # [node, axis Vector3, rad/s]
var landmarks := {}           # key -> [pos, fwd]
var _house_box := {}          # shape -> [half extents Vector2, centre offset Vector2]
var _house_door := {}         # shape -> local door position (street-most Door_* node)
var _road_segs := []          # [a, b, half_width] - every carriageway
var road_parts := []            # cobblestone road MeshInstance3Ds for material swap
var _objs := []               # [pos, radius] - structures nothing may overlap
var shops := []               # [type, pos, fwd]
var towers := []              # Vector3
var _stalls := []             # [stall pos, yaw the stall faces]
var people: Array[Townsfolk] = []
var _market_pos := Vector3.ZERO

## the licensed screen-effects pack is git-ignored: a fresh clone runs without it. Nothing in the game loads it.
const SCREEN_FX_DIR := "res://assets/local_only/reeboo_screen_fx/"
func _screen_fx_check() -> void:
    if not FileAccess.file_exists(SCREEN_FX_DIR + "shaders/screen_fx_common.gdshaderinc"):
        print("[SCREEN-FX] pack not installed (assets/local_only/reeboo_screen_fx) - skipped")

func _ready() -> void:
    _screen_fx_check()
    get_tree().node_added.connect(_on_node_added_doors)
    # SV-176 e13 / e14: warm the resource cache AND prime Godot's
    # material / shader / texture pipeline for every Bestiary monster
    # at boot by instantiating a throwaway copy of each .glb once.
    # e13's load()-only version wasn't enough - per-type instantiate
    # cost still showed up on the hot path at ~500-1000 ms per new
    # monster type. e14 passes `self` so Bestiary can briefly add each
    # throwaway to the tree, which forces _ready on child nodes and
    # triggers Godot's full prep chain. Costs ~3-8 s at boot, zero net
    # nodes after (every throwaway is queue_free'd inside the call),
    # mid-game Monster.new's _ready chain is warm at every layer.
    Bestiary.preload_all(self)
    get_tree().create_timer(12.0).timeout.connect(func() -> void: FloorGen.warm(self))
    get_tree().create_timer(20.0).timeout.connect(func() -> void: standing_spot_check())     # D1: every boot checks the NPC spots
    _settler = _TownSettler.new()           # D91c: after every walker's physics step
    _settler.t = self
    _settler.process_physics_priority = 1000
    _settler.process_priority = 1000
    add_child(_settler)
    economy = Economy.new()
    economy.town = self
    add_child(economy)
    economy.changed.connect(_stock_piles)
    bank = load("res://scripts/bank.gd").new()
    bank.name = "Bank"
    add_child(bank)
    bank.call_deferred("setup", self)
    inn = load("res://scripts/inn.gd").new()
    inn.name = "Inn"
    add_child(inn)
    inn.call_deferred("setup", self)
    daily = load("res://scripts/daily.gd").new()
    daily.name = "Daily"
    add_child(daily)
    daily.call_deferred("setup", self)
    errand = load("res://scripts/errand.gd").new()
    errand.name = "Errand"
    add_child(errand)
    errand.call_deferred("setup", self)
    dropbag = load("res://scripts/dropbag.gd").new()
    dropbag.name = "Dropbag"
    add_child(dropbag)
    dropbag.call_deferred("setup", self)
    morality = load("res://scripts/morality.gd").new()
    morality.name = "Morality"
    add_child(morality)
    morality.call_deferred("setup", self)
    var _SeasonScript = load("res://scripts/season.gd")
    season = _SeasonScript.new()
    season.name = "Season"
    add_child(season)
    season.call_deferred("setup", self)
    var _AchievementsScript = load("res://scripts/achievements.gd")
    achievements = _AchievementsScript.new()
    achievements.name = "Achievements"
    add_child(achievements)
    achievements.call_deferred("setup", self)
    var _CraftingScript = load("res://scripts/crafting.gd")
    crafting = _CraftingScript.new()
    crafting.name = "Crafting"
    add_child(crafting)
    crafting.call_deferred("setup", self)
    var _ScoutScript = load("res://scripts/scout.gd")
    scout = _ScoutScript.new()
    scout.name = "Scout"
    add_child(scout)
    scout.call_deferred("setup", self)
    var _BountyScript = load("res://scripts/bounty.gd")
    bounty = _BountyScript.new()
    bounty.name = "Bounty"
    add_child(bounty)
    bounty.call_deferred("setup", self)
    var _NotifyScript = load("res://scripts/notifications.gd")
    notifications = _NotifyScript.new()
    notifications.name = "Notifications"
    add_child(notifications)
    notifications.call_deferred("setup", self)
    var _TrainScript = load("res://scripts/training_ground.gd")
    training_ground = _TrainScript.new()
    training_ground.name = "TrainingGround"
    add_child(training_ground)
    training_ground.call_deferred("setup", self)
    var _RallyScript = load("res://scripts/rally.gd")
    rally = _RallyScript.new()
    rally.name = "Rally"
    add_child(rally)
    rally.call_deferred("setup", self)
    var _BetsScript = load("res://scripts/bets.gd")
    bets = _BetsScript.new()
    bets.name = "Bets"
    add_child(bets)
    bets.call_deferred("setup", self)
    var _RetreatScript = load("res://scripts/retreat.gd")
    retreat = _RetreatScript.new()
    retreat.name = "Retreat"
    add_child(retreat)
    retreat.call_deferred("setup", self)
    var _ViewerShopScript = load("res://scripts/viewer_shop.gd")
    exchange = preload("res://scripts/exchange.gd").new()
    exchange.name = "Exchange"
    add_child(exchange)
    exchange.call_deferred("setup", self)
    _build_exchange.call_deferred()
    viewer_shop = _ViewerShopScript.new()
    viewer_shop.name = "ViewerShop"
    add_child(viewer_shop)
    viewer_shop.call_deferred("setup", self)
    var _ShadowHallScript = load("res://scripts/shadow_hall.gd")
    shadow_hall = _ShadowHallScript.new()
    shadow_hall.name = "ShadowHall"
    add_child(shadow_hall)
    shadow_hall.call_deferred("setup", self)
    orders = load("res://scripts/orders.gd").new()
    orders.name = "Orders"
    add_child(orders)
    orders.call_deferred("setup", self)
    orders.call_deferred("build_places")
    shadow_board = load("res://scripts/shadow_board.gd").new()
    shadow_board.name = "ShadowBoard"
    add_child(shadow_board)
    shadow_board.call_deferred("setup", self)
    var _map_live: Node = load("res://scripts/map_live.gd").new()      # FIX-MAP: F7 photographs the town for the hub Map tab
    _map_live.name = "MapLive"
    add_child(_map_live)
    _map_live.call_deferred("setup", self)
    var _hero_auto: Node = load("res://scripts/hero_autonomy.gd").new()      # FIX-AUTONOMY: quiet viewer heroes act for themselves
    _hero_auto.name = "HeroAutonomy"
    add_child(_hero_auto)
    _hero_auto.call_deferred("setup", self)
    var _shadow_life: Node = load("res://scripts/shadow_life.gd").new()      # FX-22: town adventurers drift, join and work for the Dark Guild
    _shadow_life.name = "ShadowLife"
    add_child(_shadow_life)
    _shadow_life.call_deferred("setup", self)
    var _bet_life: Node = load("res://scripts/bet_life.gd").new()      # FX-23: town adventurers wager on live rounds
    _bet_life.name = "BetLife"
    add_child(_bet_life)
    _bet_life.call_deferred("setup", self)
    var _shop_life: Node = load("res://scripts/shop_life.gd").new()      # FX-24: town adventurers run and visit market stalls
    _shop_life.name = "ShopLife"
    add_child(_shop_life)
    _shop_life.call_deferred("setup", self)
    reputation = load("res://scripts/reputation.gd").new()      # FX-37: per-viewer standing with the Bellmire Guild and the Dark Guild
    reputation.name = "Reputation"
    add_child(reputation)
    guilds = load("res://scripts/guilds.gd").new()      # B-08: viewer-founded guilds
    guilds.name = "Guilds"
    add_child(guilds)
    guilds.setup(self)
    reputation.call_deferred("setup", self)
    gold_sinks = load("res://scripts/gold_sinks.gd").new()      # FX-38: where each viewer's gold goes
    gold_sinks.name = "GoldSinks"
    add_child(gold_sinks)
    gold_sinks.call_deferred("setup", self)
    events_pub = load("res://scripts/events_pub.gd").new()      # FX-26: festival, rally and raid in one list for the hub's Events tab
    events_pub.name = "EventsPub"
    add_child(events_pub)
    events_pub.call_deferred("setup", self)
    dice_table = load("res://scripts/dice_table.gd").new()      # FX-39: the Dice Table (hub action dice_throw)
    dice_table.name = "DiceTable"
    add_child(dice_table)
    dice_table.call_deferred("setup", self)
    encyclopedia = load("res://scripts/encyclopedia.gd").new()      # FX-54: the Ledger of Things
    encyclopedia.name = "Encyclopedia"
    add_child(encyclopedia)
    encyclopedia.call_deferred("setup", self)
    raids = Raids.new()
    raids.town = self
    raids.economy = economy
    add_child(raids)
    adventurers = Adventurers.new()
    adventurers.setup(self)
    add_child(adventurers)
    adventurers.call_deferred("found")
    daylight = Daylight.new()
    add_child(daylight)
    daylight.call_deferred("setup", self)
    # sound and music (assets/audio, CC0): world sounds, day/night/raid music, the bell
    # (test hook: JESTS_NO_SFX=1 leaves it out)
    if OS.get_environment("JESTS_NO_SFX") == "":
        var sfx := Sfx.new()
        sfx.name = "Sfx"
        add_child(sfx)
        sfx.setup(self)
        soundtrack = load("res://scripts/soundtrack.gd").new()
        soundtrack.name = "Soundtrack"
        add_child(soundtrack)
        soundtrack.setup(self)
    call_deferred("_prewarm_fit")
    if OS.get_environment("JESTS_SELFTEST").contains("delve"):
        call_deferred("_selftest_delve")
    if OS.get_environment("JESTS_AUDIT") == "mayo":
        get_tree().create_timer(15.0, true, false, true).timeout.connect(_audit_mayo)
    if OS.get_environment("JESTS_SELFTEST") == "festival":
        get_tree().create_timer(12.0, true, false, true).timeout.connect(func(): print("[SELFTEST] start_festival -> ", start_festival("gift", ["Tester"], "Tester")))
    if OS.get_environment("JESTS_SELFTEST").contains("errand"):
        call_deferred("_selftest_errand")
    if OS.get_environment("JESTS_SELFTEST").contains("shadow"):
        call_deferred("_selftest_shadow")
    if OS.get_environment("JESTS_SELFTEST").contains("bets"):
        call_deferred("_selftest_bets")
    if OS.get_environment("JESTS_SELFTEST").contains("shop"):
        call_deferred("_selftest_shop")
    if OS.get_environment("JESTS_SELFTEST").contains("repsink"):
        call_deferred("_selftest_repsink")
    if OS.get_environment("JESTS_SELFTEST").contains("events"):
        call_deferred("_selftest_events")
    if OS.get_environment("JESTS_SELFTEST").contains("bounty"):
        call_deferred("_selftest_bounty")
    if OS.get_environment("JESTS_SELFTEST").contains("ency"):
        call_deferred("_selftest_ency")
    if OS.get_environment("JESTS_SELFTEST").contains("bail"):
        call_deferred("_selftest_bail")
    if OS.get_environment("JESTS_SELFTEST").contains("goods"):
        call_deferred("_selftest_goods")
    if OS.get_environment("JESTS_SELFTEST").contains("recipe"):
        call_deferred("_selftest_recipe")
    if OS.get_environment("JESTS_SELFTEST").contains("ghost"):
        call_deferred("_selftest_ghost")
    if OS.get_environment("JESTS_SELFTEST").contains("dice"):
        call_deferred("_selftest_dice")
    if OS.get_environment("JESTS_SELFTEST").contains("reclaim"):
        get_tree().create_timer(40.0, true, false, true).timeout.connect(_selftest_reclaim)
    if OS.get_environment("JESTS_SELFTEST").contains("lineup"):
        get_tree().create_timer(70.0, true, false, true).timeout.connect(_selftest_lineup)
    if OS.get_environment("JESTS_SELFTEST").contains("dump"):
        get_tree().create_timer(60.0, true, false, true).timeout.connect(_selftest_dump)
    # who is on which body, once everyone has been built (scripts/body_census.gd)
    get_tree().create_timer(9.0, true, false, true).timeout.connect(func(): load("res://scripts/body_census.gd").run(self))
    if OS.get_environment("JESTS_FPS") != "":
        add_child(load("res://tools/_fps.gd").new())          # frame-cost measurement, then quits
    if OS.get_environment("JESTS_CAP") != "":
        add_child(load("res://tools/_audit.gd").new())        # audit screenshots on demand
    if OS.get_environment("JESTS_WEATHER") != "":
        get_tree().create_timer(8.0, true, false, true).timeout.connect(func(): _weather_state(OS.get_environment("JESTS_WEATHER"), 0.9))
    var _shot_dir := OS.get_environment("JESTS_SHOT")      # FX-18 K: windowed run saves screenshots here
    if _shot_dir == "" and FileAccess.file_exists("user://shots.on"):
        _shot_dir = ProjectSettings.globalize_path("user://shots")     # flag file: no env var needed from the editor
    if _shot_dir != "":
        for _st in [25.0, 50.0, 80.0, 200.0, 400.0, 700.0]:
            get_tree().create_timer(_st, true, false, true).timeout.connect(_save_shot.bind(_shot_dir, int(_st)))
    # the player's own eye (only when the game is played, not under a test tool)
    # playable mode (JESTS_PLAY) takes none of this: no stream camera or panes, no Twitch, no hub
    var play := OS.get_environment("JESTS_PLAY") != ""
    if not OS.get_cmdline_args().has("--script") and not play:
        var eye := RtsCamera.new()
        add_child(eye)
        eye.call_deferred("setup", self)
        # S44 parse-gate guard: JESTS_NO_TWITCH=1 skips both Twitch nodes AND the hub snapshot, so a bare
        # `--headless --quit-after` gate can never read or speak in Mr. E's channel
        if OS.has_feature("template"):          # the built game: a config set down beside the exe is taken in
            _adopt_beside("twitch.cfg")
            _adopt_beside("supabase.json")
        if OS.get_environment("JESTS_NO_TWITCH") == "":
            # live Twitch chat, read only (user://twitch.cfg: channel, enabled, ignore)
            var tw := TwitchChat.new()
            tw.name = "TwitchChat"
            add_child(tw)
            tw.call_deferred("setup", self)
            # Twitch phase 2 (T1): bits, subs, follows, channel points, chat replies as the bot
            # (tokens in user://; [twitch] eventsub=false in user://twitch.cfg turns it off)
            var es := TwitchEventSub.new()
            es.name = "TwitchEventSub"
            add_child(es)
            es.call_deferred("setup", self)
            # W1a: the viewer hub's snapshot - one Supabase row every 15 s since S168 (key in
            # user://supabase.json; no key = off, quietly). Under the same guard (S43 hazard e):
            # a gate must never post a 300-frame town to the live hub.
            var snap := SnapshotPublisher.new()
            snap.name = "SnapshotPublisher"
            add_child(snap)
            snap.call_deferred("setup", self)
            # S169: the hub's order desk (sup-nov27-2340) - polls public.hub_actions and runs each
            # request through chat_line, so it obeys every chat rule. Same key, same guard.
            var desk := HubActions.new()
            desk.name = "HubActions"
            add_child(desk)
            desk.call_deferred("setup", self)
        else:
            print("JESTS_NO_TWITCH set - Twitch chat, EventSub and the hub snapshot NOT started")
            if OS.get_environment("JESTS_SNAPSHOT_DRY") != "":
                # FX-19: the live hub row is single-row (id = 1), so a test run must never POST. Dry mode builds the
                # real payload every beat and feeds the publish bookkeeping a local 200 - nothing leaves the machine.
                var dsnap := SnapshotPublisher.new()
                dsnap.name = "SnapshotPublisher"
                dsnap.dry = true
                add_child(dsnap)
                dsnap.call_deferred("setup", self)
        var board := LeaderboardPanel.new()
        add_child(board)
        board.call_deferred("setup", roster)
    call_deferred("_stock_piles")
    call_deferred("_lay_sound_beds")
    roster.load_all() if roster and roster.has_method("load_all") else null
    var hud := FeedHUD.new()
    hud.source = feed
    add_child(hud)
    hud.visible = OS.get_environment("JESTS_PLAY") == ""
    _init_noise()
    _init_river()
    _find_scar()
    _load_materials()
    _pick_centres()
    _centre_the_keep()
    _assign_hexes()
    _colour_by_adjacency()
    _auth_on = _load_authored()      # v3: the authored grid town (data/town/bellmire.json) replaces the hex roads
    _lay_roads()
    _make_square()
    _measure_houses()
    _plant_landmarks()
    _plots_from_roads()
    if _auth_on:
        _authored_layout()
    _resolve_overlaps()
    _pick_north_road()
    _clear_gate_lanes()
    _collect_road_segs()
    if _north_from != Vector3.ZERO:
        _road_segs.append([_north_from, _scar, 3.6])
    # HD: the scar road and gate lanes are only known now - last sweep so no
    # house is left standing on any of them
    # (the south road to the bridge is laid later, in _build: count it now)
    _road_segs.append([Vector3(0, 0, 60.0), Vector3(0, 0, river_z_fast(0.0)), 3.4])
    var nudged := 0
    for pl in plots:
        if not pl.has("landmark") and _rect_on_road(_rect(pl)) and _nudge_off_road(pl):
            nudged += 1
    var before := plots.size()
    plots = plots.filter(func(pl) -> bool: return pl.has("landmark") or not _rect_on_road(_rect(pl)))
    print("HOUSES_ON_ROAD shifted=%d dropped=%d" % [nudged, before - plots.size()])
    _road_segs.pop_back()
    _pick_shops()
    _pick_towers()
    _build()
    _clear_ways()
    _close_crevices()                                 # D91d: before the navmesh sees the props
    _show_market_tier(1)                              # S186: carve the founding stage BEFORE the one bake
    if OS.get_environment("JESTS_NO_NAV") != "1":     # test hook: old street routing
        _bake_nav()
    _spawn_people()
    _spawn_animals()
    _spawn_garrison()
    _apply_l1_population()
    _start_guild()
    _link_rep_sinks()      # FX-37/38: roster hook + load saved standings (after persist is decided)
    if OS.get_environment("JESTS_PLAY") != "":
        var player: Node3D = load("res://scripts/player/player.gd").new()
        player.name = "Player"
        add_child(player)
        player.call_deferred("setup", self)
    # SV-206-D: after everything is spawned, sweep buildings for pure-white
    # untextured materials and apply the mayo fallback. Characters get their
    # own fallback at construction time (monster.gd / townsfolk.gd).
    call_deferred("_mayo_sweep_buildings")

## SV-206-D: one-shot mayo-material sweep across every non-character direct
## child of town. Runs once after _ready via call_deferred so any nested
## instantiation under us has landed. Townsfolk / Monster / HeroBody / Cavalry
## skipped - they handle their own at construction.
func _mayo_sweep_buildings() -> void:
    # SV-215-B: SCOPED to res://assets/buildings/ only. Before this fix,
    # every Node3D direct child of town was swept and classified as
    # kind="building_wall". That pulled in trees from /nature/, animals
    # from the animals pool (Llama, Alpaca, Corgi, ShibaInu), waterlilies,
    # potions, vases, grass clumps - all of them got the beige building
    # wall fallback tint applied. Cruzader retest showed CommonTree_1-5,
    # Fern_1, Plant_1, Llama, Alpaca, ShibaInu, Potion_1/2/4, waterlily_A/B,
    # Bush_Common_Flowers logged as (building_wall) with WIDE-FALLBACK
    # clobbering their real color. Buildings-only now. Characters still
    # skipped (they call apply_mayo_fallback themselves at construction).
    var swept := 0
    var skipped := 0
    for c in get_children():
        if c is Townsfolk or c is Monster or c is HeroBody or c is Cavalry:
            continue
        if not (c is Node3D):
            continue
        var _p := String((c as Node3D).scene_file_path)
        if not _p.begins_with("res://assets/buildings/"):
            skipped += 1
            continue
        Monster.apply_mayo_fallback(c, "building_wall")
        swept += 1
    print("[MAYO-SWEEP] SV-215-B scoped: ", swept, " buildings swept, ", skipped, " non-building children skipped")

func _districts() -> Array:
    var d = Lore.districts()
    if d.is_empty():
        d = [{"id": "keep"}, {"id": "market"}, {"id": "craft"}, {"id": "temple"},
             {"id": "homes_s"}, {"id": "homes_w"}, {"id": "garrison"}, {"id": "mill"}]
    return d

func _pick_centres() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261108
    var tries := 0
    for d in _districts():
        var id := String(d.get("id", "d%d" % centre_of.size()))
        while true:
            tries += 1
            var c := Vector2i(rng.randi_range(3, Hex.COLS - 4),
                              rng.randi_range(3, Hex.ROWS - 4))
            var ok := true
            for other in centre_of.values():
                if Hex.dist(c, other) < 4.0:
                    ok = false
                    break
            if ok or tries > 4000:
                centre_of[id] = c
                break

## Mr E 14 Dec: the Chief's Hall belongs in the very middle of Bellmire (it grows into a castle), not out
## on the east edge by the market. The keep district takes the hex nearest the middle of the town; if
## another district's centre already sits within 4 hexes of it, those two swap centres instead.
func _centre_the_keep() -> void:
    if not centre_of.has("keep"):
        return
    var mid := _cell_near(Vector3(0.0, 0.0, -3.0))
    var near_id := ""
    var nd := 1e9
    for id in centre_of:
        if id == "keep":
            continue
        var dd: float = Hex.dist(centre_of[id], mid)
        if dd < nd:
            nd = dd
            near_id = id
    if near_id == "" or nd >= 4.0:
        centre_of["keep"] = mid
    else:
        var tmp: Vector2i = centre_of["keep"]
        centre_of["keep"] = centre_of[near_id]
        centre_of[near_id] = tmp
    var kp := Hex.pos((centre_of["keep"] as Vector2i).x, (centre_of["keep"] as Vector2i).y)
    print("[KEEP-CENTRE] keep district centre hex ", centre_of["keep"], " at (", snappedf(kp.x, 0.1), ", ", snappedf(kp.z, 0.1), ") swapped_with=", near_id if nd < 4.0 else "none")

func _assign_hexes() -> void:
    for cell in Hex.all_cells():
        var best: String = ""
        var bestd := 1e9
        for id in centre_of:
            var dd := Hex.dist(cell, centre_of[id])
            if dd < bestd:
                bestd = dd
                best = id
        district_of[cell] = best

func _colour_by_adjacency() -> void:
    var adj := {}
    for id in centre_of:
        adj[id] = {}
    for cell in district_of:
        var a: String = district_of[cell]
        for n in Hex.neighbours(cell):
            var b = district_of.get(n, "")
            if b != "" and b != a:
                adj[a][b] = true
    var ids := centre_of.keys()
    ids.sort_custom(func(x, y): return adj[x].size() > adj[y].size())
    for id in ids:
        var taken := {}
        for nb in adj[id]:
            if livery_of.has(nb):
                taken[livery_of[nb]] = true
        var chosen: String = LIVERIES[0]
        for lv in LIVERIES:
            if not taken.has(lv):
                chosen = lv
                break
        livery_of[id] = chosen

## Walk a hex line by repeatedly stepping to whichever neighbour gets closest
## to the target. Cheap, always terminates, and the wander reads as organic.
func _walk(a: Vector2i, b: Vector2i) -> void:
    var cur := a
    var guard := 0
    while cur != b and guard < 400:
        guard += 1
        road_cells[cur] = true
        var best := cur
        var bestd := Hex.dist(cur, b)
        for n in Hex.neighbours(cur):
            var dd := Hex.dist(n, b)
            if dd < bestd:
                bestd = dd
                best = n
        if best == cur:
            break
        cur = best
    road_cells[b] = true

## Nearest hex cell to a world position. Cheap over 437 cells and saves
## converting world coords back into offset coords by hand.
func _cell_near(w: Vector3) -> Vector2i:
    var best := Vector2i(0, 0)
    var bestd := 1e20
    for cell in Hex.all_cells():
        var d: float = Hex.pos(cell.x, cell.y).distance_squared_to(w)
        if d < bestd:
            bestd = d
            best = cell
    return best

## ---------------------------------------------------------------- authored town (v3, Dec 15)
## Mr E: "the roads don't make sense ... make a whole new map". The hex-walk roads (a lattice of
## diamond ladders no house faced) are replaced by an AUTHORED grid town: tools/gen/gen_town_v3.py
## writes data/town/bellmire.json (format bellmire-town/1 + a `wall` block); this reads it. Roads, the
## big cobbled square, the plots (shape, yaw, district, landmark) and the gates all come from the file.
## With no `wall` block in the file the old hex generator runs unchanged.
var _auth := {}
var _auth_on := false
var _auth_roads: Array = []      # [{pts: Array[Vector3], width, kind}]
var _square_rect := Rect2()
const AUTH_PATH := "res://data/town/bellmire.json"

func _load_authored() -> bool:
    var f := FileAccess.open(AUTH_PATH, FileAccess.READ)
    if f == null:
        return false
    var d = JSON.parse_string(f.get_as_text())
    if not (d is Dictionary) or not (d as Dictionary).has("wall") or not (d as Dictionary).has("square"):
        return false
    _auth = d
    return true

func _authored_layout() -> void:
    var sq: Dictionary = _auth["square"]
    var x0 := 1e9
    var z0 := 1e9
    var x1 := -1e9
    var z1 := -1e9
    for p in sq["poly"]:
        x0 = minf(x0, float(p[0]))
        x1 = maxf(x1, float(p[0]))
        z0 = minf(z0, float(p[1]))
        z1 = maxf(z1, float(p[1]))
    _square_rect = Rect2(x0, z0, x1 - x0, z1 - z0)
    var sc: Array = sq["centre"]
    _market_pos = Vector3(float(sc[0]), 0.0, float(sc[1]))
    for r in _auth["roads"]:
        var pts: Array = []
        for p in r["pts"]:
            pts.append(Vector3(float(p[0]), 0.0, float(p[1])))
        var w := float(r["width"])
        _auth_roads.append({"pts": pts, "width": w, "kind": String(r.get("kind", "street"))})
        for i in range(pts.size() - 1):
            _road_segs.append([pts[i], pts[i + 1], w * 0.5])
    for b in _auth["buildings"]:
        var pa: Array = b["pos"]
        var pos := Vector3(float(pa[0]), 0.0, float(pa[1]))
        var yaw := deg_to_rad(float(b["yaw"]))
        var plot := {"cell": Vector2i(int(floor(pos.x / 14.0)), int(floor(pos.z / 14.0))), "pos": pos, "yaw": yaw,
                     "district": String(b["district"]), "shape": String(b["shape"])}
        if b.has("landmark"):
            plot["landmark"] = String(b["landmark"])
            landmarks[String(b["landmark"])] = [pos, Vector3(sin(yaw), 0.0, cos(yaw))]
        plots.append(plot)
    # hex cells that the authored streets, the square and the houses cover: the lawn scatter skips them
    var sq_grown := _square_rect.grow(7.0)
    for cell in Hex.all_cells():
        var cp := Hex.pos(cell.x, cell.y)
        var blocked := sq_grown.has_point(Vector2(cp.x, cp.z))
        if not blocked:
            for sg in _road_segs:
                if _seg_dist(cp, sg[0], sg[1]) < float(sg[2]) + 8.0:
                    blocked = true
                    break
        if not blocked:
            for pl in plots:
                if (pl["pos"] as Vector3).distance_to(cp) < 11.0:
                    blocked = true
                    break
        if blocked:
            square[cell] = true
    var wz := float((_auth["wall"] as Dictionary).get("az", 100.0))
    _north_from = Vector3(0.0, 0.0, -wz + 2.0)
    print("[AUTHORED] town v3: ", plots.size(), " plots, ", _auth_roads.size(), " roads, square ", _square_rect)

## the streets (one strip each, following the ground) and the paved square with a kerb
func _draw_authored_roads() -> void:
    for r in _auth_roads:
        var a: Array = r["pts"]
        var typed: Array[Vector3] = []
        for p in a:
            typed.append(p)
        _road_strip(typed, float(r["width"]), false, false)
    var rmat = _mat.get("MI_Cobble")
    if rmat == null:
        rmat = StandardMaterial3D.new()
        (rmat as StandardMaterial3D).albedo_color = Color(0.42, 0.40, 0.37)
    if rmat is StandardMaterial3D:
        rmat = (rmat as StandardMaterial3D).duplicate()
        (rmat as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
        (rmat as StandardMaterial3D).albedo_color = Color(0.86, 0.82, 0.76)
    _square_mat = rmat as StandardMaterial3D
    var step := 4.0
    var nx := int(ceil(_square_rect.size.x / step))
    var nz := int(ceil(_square_rect.size.y / step))
    var verts := PackedVector3Array()
    var norms := PackedVector3Array()
    var uvs := PackedVector2Array()
    var idx := PackedInt32Array()
    for j in range(nz + 1):
        for i in range(nx + 1):
            var x := _square_rect.position.x + _square_rect.size.x * float(i) / float(nx)
            var z := _square_rect.position.y + _square_rect.size.y * float(j) / float(nz)
            verts.append(Vector3(x, height_at(x, z) + 0.09, z))
            norms.append(Vector3.UP)
            uvs.append(Vector2(x * 0.18, z * 0.18))
    for j in range(nz):
        for i in range(nx):
            var a0 := j * (nx + 1) + i
            idx.append_array([a0, a0 + 1, a0 + nx + 1, a0 + 1, a0 + nx + 2, a0 + nx + 1])
    var arr := []
    arr.resize(Mesh.ARRAY_MAX)
    arr[Mesh.ARRAY_VERTEX] = verts
    arr[Mesh.ARRAY_NORMAL] = norms
    arr[Mesh.ARRAY_TEX_UV] = uvs
    arr[Mesh.ARRAY_INDEX] = idx
    var m := ArrayMesh.new()
    m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
    var mi := MeshInstance3D.new()
    mi.mesh = m
    mi.material_override = rmat
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(mi)
    road_parts.append(mi)
    # a low kerb stone round the square (four bars; the avenues and the ring street meet it, so none is solid)
    var kerb := _stone()
    var cx := _square_rect.position.x + _square_rect.size.x * 0.5
    var cz := _square_rect.position.y + _square_rect.size.y * 0.5
    for e in [[Vector3(cx, 0.0, _square_rect.position.y), Vector3(_square_rect.size.x + 0.6, 0.24, 0.6)],
              [Vector3(cx, 0.0, _square_rect.end.y), Vector3(_square_rect.size.x + 0.6, 0.24, 0.6)],
              [Vector3(_square_rect.position.x, 0.0, cz), Vector3(0.6, 0.24, _square_rect.size.y + 0.6)],
              [Vector3(_square_rect.end.x, 0.0, cz), Vector3(0.6, 0.24, _square_rect.size.y + 0.6)]]:
        var ep: Vector3 = e[0]
        _box(e[1], Vector3(ep.x, height_at(ep.x, ep.z) + 0.12, ep.z), kerb)

func _lay_roads() -> void:
    if _auth_on:
        return
    ## A spine alone left the town one frontage deep. Lay a spine, a ring
    ## around the core, cross streets between them, then a branch to each
    ## district centre. Blocks only appear where roads enclose something.
    var mid := int(Hex.ROWS / 2)
    _walk(Vector2i(1, mid), Vector2i(Hex.COLS - 2, mid))

    # ring: eight waypoints on a circle, walked consecutively
    var rx := Hex.COLS * Hex.COL_W * 0.30
    var rz := Hex.ROWS * Hex.ROW_H * 0.32
    var ring: Array[Vector2i] = []
    for i in range(8):
        var a := TAU * float(i) / 8.0
        ring.append(_cell_near(Vector3(cos(a) * rx, 0.0, sin(a) * rz)))
    for i in range(ring.size()):
        _walk(ring[i], ring[(i + 1) % ring.size()])

    # cross streets: a few verticals tying the ring to the spine
    for frac in [0.28, 0.5, 0.72]:
        var cx := int(round(float(Hex.COLS - 1) * frac))
        var top := _cell_near(Vector3(Hex.pos(cx, mid).x, 0.0, -rz))
        var bot := _cell_near(Vector3(Hex.pos(cx, mid).x, 0.0, rz))
        _walk(top, bot)

    for id in centre_of:
        var c: Vector2i = centre_of[id]
        _walk(Vector2i(clampi(c.x, 1, Hex.COLS - 2), mid), c)

## The market district's heart is cleared and paved. A town needs somewhere
## that is neither a street nor a house.
func _make_square() -> void:
    if _auth_on:
        return
    if not centre_of.has("market"):
        return
    var c: Vector2i = centre_of["market"]
    square[c] = true
    _market_pos = Hex.pos(c.x, c.y)
    _market_pos.y = 0.0
    for n in Hex.neighbours(c):
        square[n] = true

func _plots_from_roads() -> void:
    if _auth_on:
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = 7
    ## density per district: dense trades, looser homes, sparse mill
    var density := {"market": 0.95, "craft": 0.92, "keep": 0.85, "garrison": 0.85,
                    "temple": 0.75, "homes_s": 0.70, "homes_w": 0.70, "mill": 0.40}
    for cell in district_of:
        if road_cells.has(cell) or square.has(cell):
            continue
        # a plot must touch a road, and it faces that road
        var front := Vector2i(-999, -999)
        for n in Hex.neighbours(cell):
            if road_cells.has(n):
                front = n
                break
        if front.x == -999:
            continue
        var id: String = district_of[cell]
        if rng.randf() > float(density.get(id, 0.7)):
            continue
        var cp := Hex.pos(cell.x, cell.y)
        var rp := Hex.pos(front.x, front.y)
        var dir := (rp - cp)
        dir.y = 0.0
        if dir.length() < 0.001:
            continue
        dir = dir.normalized()
        # FACADE at SETBACK from the road centre, so the centre sits further back
        var shapes: Array = DISTRICT_SHAPES.get(id, ["a"])
        # SV-206-R: at town L1-L2, restrict the shape pool to a + b (the brown
        # thatched cottages Mr E picked as canonical in Screenshot_190959). The
        # taller / more decorative c + d variants (one of which Mr E rejected as
        # "green leaf Tarzan house") are kept for L3+ when town starts to look
        # exotic. economy.town_level may be null at _ready; default to L1.
        var _tl := int(economy.town_level) if economy != null else 1
        if _tl < 3:
            var _filtered: Array = []
            for s in shapes:
                if String(s) == "a" or String(s) == "b":
                    _filtered.append(s)
            if not _filtered.is_empty():
                shapes = _filtered
        var shape: String = String(shapes[rng.randi() % shapes.size()])
        var depth: float = float(HOUSES[shape]["depth"])
        var base := rp - dir * (SETBACK + depth * 0.5)
        if river_dist(base.x, base.z) < RIVER_W + RIVER_BANK + depth * 0.5:
            continue
        # the glb's street side faces +Z in local space
        var yaw := atan2(dir.x, dir.z)
        # along-street axis, so a frontage can carry a short terrace instead of
        # one lonely house per 14 m hex
        var along := Vector3(-dir.z, 0.0, dir.x)
        ## over-propose; _resolve_overlaps() keeps only what fits
        var n_here := 3
        for k in range(n_here):
            var hw: float = (_house_box[shape][0] as Vector2).x * 2.0 if _house_box.has(shape) else 8.0
            var off := (float(k) - (float(n_here) - 1.0) * 0.5) * (hw + 1.2)
            var pos := base + along * off
            pos += Vector3(rng.randf_range(-0.35, 0.35), 0.0,
                           rng.randf_range(-0.35, 0.35))
            plots.append({"cell": cell, "pos": pos,
                          "yaw": yaw + rng.randf_range(-0.03, 0.03),
                          "district": id, "shape": shape})
        # a back rank behind the frontage, so the blocks the ring encloses
        # actually fill in instead of leaving a hollow middle
        for bk in [-1.0, 1.0]:
            if rng.randf() > 0.8:
                continue
            var bshape := String(shapes[rng.randi() % shapes.size()])
            var back_pos := base - dir * (depth + 2.6)
            back_pos += along * (float(bk) * 5.2 + rng.randf_range(-0.8, 0.8))
            plots.append({"cell": cell, "pos": back_pos, "back": true,
                          "yaw": yaw + PI + rng.randf_range(-0.08, 0.08),
                          "district": id, "shape": bshape})

func _init_river() -> void:
    ## a gentle double-sine meander, kept clear of the plots (they reach about
    ## z = 95) so the river never runs through a house
    river_pts = PackedVector3Array()
    var x := -700.0
    while x <= 700.0:
        var z := 134.0 + 9.0 * sin(x * 0.017) + 5.0 * sin(x * 0.045 + 1.3)
        river_pts.append(Vector3(x, 0.0, z))
        x += 15.0

## Distance from a point to the river centreline, in the XZ plane.
## SV-176 e7: cache each river segment's (a, b-a, (b-a).length_squared())
## at generation time so river_dist does not rebuild Vector2s on every
## call. SV-175's proc_timer attribution put river_dist at ~6.54 ms / 173
## calls / frame; most of that cost was per-segment Vec2 allocation. The
## cache turns the inner loop into a few floats and a squared-distance
## compare, with one sqrt at the very end. Same public signature.
var _river_seg_cache_version := -1
var _river_seg_a: PackedVector2Array = PackedVector2Array()
var _river_seg_ab: PackedVector2Array = PackedVector2Array()
var _river_seg_abls: PackedFloat32Array = PackedFloat32Array()

func _river_seg_cache_refresh() -> void:
    _river_seg_a = PackedVector2Array()
    _river_seg_ab = PackedVector2Array()
    _river_seg_abls = PackedFloat32Array()
    var n := river_pts.size() - 1
    if n < 1:
        _river_seg_cache_version = river_pts.size()
        return
    _river_seg_a.resize(n)
    _river_seg_ab.resize(n)
    _river_seg_abls.resize(n)
    for i in range(n):
        var a := Vector2(river_pts[i].x, river_pts[i].z)
        var b := Vector2(river_pts[i + 1].x, river_pts[i + 1].z)
        var ab := b - a
        _river_seg_a[i] = a
        _river_seg_ab[i] = ab
        _river_seg_abls[i] = maxf(ab.length_squared(), 1e-9)
    _river_seg_cache_version = river_pts.size()

func river_dist(x: float, z: float) -> float:
    var rn := river_pts.size()
    if rn < 2:
        return 1e9
    if _river_seg_cache_version != rn:
        _river_seg_cache_refresh()
    var best_sq := 1e18
    var n := _river_seg_a.size()
    for i in range(n):
        var a: Vector2 = _river_seg_a[i]
        var ab: Vector2 = _river_seg_ab[i]
        var pax := x - a.x
        var paz := z - a.y
        var t := clampf((pax * ab.x + paz * ab.y) / _river_seg_abls[i], 0.0, 1.0)
        var dx := pax - ab.x * t
        var dz := paz - ab.y * t
        var dsq := dx * dx + dz * dz
        if dsq < best_sq:
            best_sq = dsq
    return sqrt(best_sq)

func _init_noise() -> void:
    _noise = FastNoiseLite.new()
    _noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    _noise.seed = 1108
    _noise.frequency = 0.0045
    _ridges = FastNoiseLite.new()
    _ridges.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    _ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
    _ridges.fractal_octaves = 4
    _ridges.seed = 2211
    _ridges.frequency = 0.0035

## Ground height at a world position. Everything placed on the map must use
## this - a prop that ignores it floats or sinks once the rim starts rising.
func height_at(x: float, z: float) -> float:
    var r := sqrt(x * x + z * z) / VALLEY_R
    var ripple := _noise.get_noise_2d(x, z)
    var h: float
    if r <= 1.0:
        # floor: essentially flat, a few cm of unevenness so it is not glass
        h = ripple * 0.35
    else:
        # foothills, then the ring of mountains the valley sits in
        var t: float = minf((r - 1.0), 3.4)
        h = HILL_RISE * pow(t, 1.55) * (0.75 + 0.45 * ripple) + ripple * 0.35
        h += _ridges.get_noise_2d(x, z) * 22.0 * smoothstep(1.8, 3.0, r)
    # Lore: "a meadow sits under a mountain." The mountain stands north of
    # Bellmire; the dungeon's scar opens at its foot.
    var md := Vector2(x - MOUNTAIN.x, z - MOUNTAIN.z).length()
    # Mr E 15 Dec: the north was one long climb (9 m at 180 out, 32 m at the dungeon). The floor stays FLAT out to
    # VALLEY_R and the mountain only rises beyond it: a meadow under a mountain, the scar at the foot of the wall.
    h += MOUNTAIN.y * exp(-(md * md) / (2.0 * MOUNTAIN_R * MOUNTAIN_R)) * smoothstep(0.95, 1.2, r)
    var _sp := Vector2(x - SCAR_PAD.x, z - SCAR_PAD.y).length()
    if _sp < 80.0:
        h = lerpf(h, 0.0, 1.0 - smoothstep(26.0, 80.0, _sp))
    # Mr E Dec 15: the mine was a black cube on flat grass. A rocky hill stands behind it now.
    var _mh := Vector2(x - 275.0, z + 75.0).length()
    if _mh < 90.0:
        h += 24.0 * exp(-(_mh * _mh) / (2.0 * 16.0 * 16.0)) + 9.0 * exp(-((x - 262.0) * (x - 262.0) + (z + 92.0) * (z + 92.0)) / (2.0 * 11.0 * 11.0))
    var _ad := Vector2(x - ARENA_C.x, z - ARENA_C.y).length()
    if _ad < ARENA_R + 14.0:
        h = lerpf(h, ARENA_Y, 1.0 - smoothstep(ARENA_R + 1.0, ARENA_R + 14.0, _ad))
    if river_pts.size() > 1:
        var d := river_dist(x, z)
        if d < RIVER_W + RIVER_BANK:
            # 1 in the channel, easing to 0 across the bank
            var k := 1.0 - smoothstep(RIVER_W * 0.6, RIVER_W + RIVER_BANK, d)
            h = lerpf(h, RIVER_BED, k)
            # D12: the ford - a gravel bar across the channel, just above the water
            var fd := absf(x - FORD_X)
            if fd < 7.5:
                h = lerpf(h, maxf(h, FORD_Y), 1.0 - smoothstep(4.0, 7.5, fd))
    for dk in _decks:
        if absf(x - float(dk[0])) < float(dk[1]):
            var out := maxf(float(dk[2]) - z, z - float(dk[3]))
            if out < DECK_RAMP:
                h = maxf(h, lerpf(float(dk[4]), h, clampf(out / DECK_RAMP, 0.0, 1.0)))
    return h

## in the open water (not on the bridge or the ford)
func in_river(p: Vector3) -> bool:
    return river_pts.size() > 1 and absf(p.z - 134.0) < 32.0 and absf(p.x) > 3.2 and absf(p.x - FORD_X) > 3.5 \
            and river_dist(p.x, p.z) < RIVER_W * 1.15

func _ground_mesh(extent: float, steps: int) -> ArrayMesh:
    var verts := PackedVector3Array()
    var uvs := PackedVector2Array()
    var idx := PackedInt32Array()
    var step := (extent * 2.0) / float(steps)
    for j in range(steps + 1):
        for i in range(steps + 1):
            var x := -extent + float(i) * step
            var z := -extent + float(j) * step
            verts.append(Vector3(x, height_at(x, z), z))
            uvs.append(Vector2(float(i) / float(steps), float(j) / float(steps)))
    for j in range(steps):
        for i in range(steps):
            var a := j * (steps + 1) + i
            var b := a + 1
            var c := a + steps + 1
            var d := c + 1
            # winding: Godot culls back faces, and the other order left the
            # ground invisible from above
            idx.append_array([a, b, c, b, d, c])
    var arr := []
    arr.resize(Mesh.ARRAY_MAX)
    arr[Mesh.ARRAY_VERTEX] = verts
    arr[Mesh.ARRAY_TEX_UV] = uvs
    arr[Mesh.ARRAY_INDEX] = idx
    var m := ArrayMesh.new()
    m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
    # normals from the geometry rather than hand-computed
    var st := SurfaceTool.new()
    st.create_from(m, 0)
    st.generate_normals()
    st.generate_tangents()
    return st.commit()

## A road runs south from the ring and crosses the river on a timber bridge.
## The hex grid stops short of the river, so this road is laid in world space.
## The bridge deck spans the whole carved channel and both banks, and stays
## level - the road never dips into the gorge.
func _build_bridge() -> void:
    var x0 := 0.0
    # where the river crosses x = 0
    var rz := 0.0
    var best := 1e9
    var z := 60.0
    while z < 200.0:
        var d := river_dist(x0, z)
        if d < best:
            best = d
            rz = z
        z += 0.5
    var half := RIVER_W + RIVER_BANK + 1.5
    var deck_y := 0.55
    ## MI_WoodTrim is a TRIM SHEET authored for the kit's own UVs; on a plain
    ## BoxMesh it samples the wrong strip and half the deck came out white.
    ## A triplanar copy tiles the grain in world space instead.
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    wood.uv1_scale = Vector3(0.35, 0.35, 0.35)
    wood.albedo_color = Color(0.62, 0.48, 0.36)
    var road = _mat.get("MI_Cobble")
    # approach roads, both sides
    var segs := [[(100.0 if _auth_on else 74.0), rz - half], [rz + half, rz + half + 34.0]]
    _road_segs.append([Vector3(x0, 0.0, 70.0), Vector3(x0, 0.0, rz + half + 34.0), 3.2])
    for sg in segs:
        var za: float = float(sg[0])
        var zb: float = float(sg[1])
        var zz := za
        while zz < zb:
            var z2: float = minf(zz + 6.0, zb)
            var q := MeshInstance3D.new()
            var qm := PlaneMesh.new()
            qm.size = Vector2(6.0, (z2 - zz) + 1.0)
            q.mesh = qm
            q.material_override = road
            var mz := (zz + z2) * 0.5
            q.position = Vector3(x0, maxf(height_at(x0, mz), 0.0) + 0.07, mz)
            add_child(q)
            zz = z2
    # deck
    var deck := MeshInstance3D.new()
    var dm := BoxMesh.new()
    dm.size = Vector3(6.4, 0.45, half * 2.0 + 1.0)
    deck.mesh = dm
    deck.material_override = wood
    deck.position = Vector3(x0, deck_y, rz)
    add_child(deck)
    # a plank ramp up to each end - the slope height_at walks
    var top := deck_y + 0.225
    for e in [-1.0, 1.0]:
        var lip: float = rz + float(e) * (half + 0.5)
        var foot: float = lip + float(e) * DECK_RAMP
        var drop := top - height_at(x0, foot)
        var ramp := MeshInstance3D.new()
        var rb := BoxMesh.new()
        rb.size = Vector3(6.4, 0.16, sqrt(DECK_RAMP * DECK_RAMP + drop * drop) + 0.2)
        ramp.mesh = rb
        ramp.material_override = wood
        ramp.position = Vector3(x0, top - drop * 0.5 - 0.08, (lip + foot) * 0.5)
        ramp.rotation.x = float(e) * atan2(drop, DECK_RAMP)
        add_child(ramp)
    # railings and posts
    for sx in [-1.0, 1.0]:
        var rail := MeshInstance3D.new()
        var rm := BoxMesh.new()
        rm.size = Vector3(0.18, 0.18, half * 2.0 + 1.0)
        rail.mesh = rm
        rail.material_override = wood
        rail.position = Vector3(x0 + sx * 3.0, deck_y + 1.05, rz)
        add_child(rail)
        var pz := rz - half
        while pz <= rz + half + 0.1:
            var post := MeshInstance3D.new()
            var pm2 := BoxMesh.new()
            pm2.size = Vector3(0.24, 1.1, 0.24)
            post.mesh = pm2
            post.material_override = wood
            post.position = Vector3(x0 + sx * 3.0, deck_y + 0.55, pz)
            add_child(post)
            pz += 2.4
    # piers down into the water
    for oz in [-RIVER_W * 0.55, RIVER_W * 0.55]:
        for sx in [-1.0, 1.0]:
            var pier := MeshInstance3D.new()
            var prm := BoxMesh.new()
            prm.size = Vector3(0.6, 3.6, 0.6)
            pier.mesh = prm
            pier.material_override = wood
            pier.position = Vector3(x0 + sx * 2.4, deck_y - 1.9, rz + float(oz))
            add_child(pier)
    _bridge_z = rz
    _decks.append([x0, 3.2, rz - half - 0.5, rz + half + 0.5, deck_y + 0.225])

func _build_water() -> void:
    ## ONE continuous strip along the river, not a transparent quad per
    ## segment - overlapping transparent quads double up and band.
    var verts := PackedVector3Array()
    var idx := PackedInt32Array()
    var n := river_pts.size()
    for i in range(n):
        var prev := river_pts[max(i - 1, 0)]
        var next := river_pts[min(i + 1, n - 1)]
        var d := (next - prev).normalized()
        var side := Vector3(-d.z, 0.0, d.x) * (RIVER_W * 1.15)
        var c := river_pts[i]
        verts.append(Vector3(c.x, WATER_Y, c.z) - side)
        verts.append(Vector3(c.x, WATER_Y, c.z) + side)
    for i in range(n - 1):
        var a := i * 2
        idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
    var arr := []
    arr.resize(Mesh.ARRAY_MAX)
    arr[Mesh.ARRAY_VERTEX] = verts
    arr[Mesh.ARRAY_INDEX] = idx
    var m := ArrayMesh.new()
    m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
    var st := SurfaceTool.new()
    st.create_from(m, 0)
    st.generate_normals()
    var mi := MeshInstance3D.new()
    mi.mesh = st.commit()
    var wm := ShaderMaterial.new()
    wm.shader = load("res://assets/shaders/water.gdshader")
    mi.material_override = wm
    add_child(mi)

func _load_materials() -> void:
    for n in KIT_MAT_NAMES:
        var path: String = KIT_MATS + String(n) + ".tres"
        if ResourceLoader.exists(path):
            _mat[n] = load(path)
        else:
            push_warning("town: missing material " + path)
    # one tinted roof material per livery, built ONCE
    var base = _mat.get("MI_RoundTiles")
    for lv in LIVERIES:
        if base == null:
            continue
        var d := base.duplicate() as StandardMaterial3D
        d.albedo_color = LIVERY_TINT.get(lv, Color.WHITE)
        _roof[lv] = d
    # FX-2: house glbs ship their Thatch_N/Thatch_S roof meshes on MI_Grass, so
    # every cottage wore a lawn on its roof. One shared flat straw-brown material
    # (no grass texture) replaces it in _dress().
    _thatch_mat = StandardMaterial3D.new()
    _thatch_mat.albedo_color = Color(0.62, 0.48, 0.28)
    _thatch_mat.roughness = 0.95
    _roof_tier_applied = -1
    _apply_roof_tier()

var _thatch_mat: StandardMaterial3D = null

## FX-18 E: the five Blender roof-tier renders (renders/roof-tiers/roof_T1..T5) wired into the game.
## Town level 1..5 picks the tier; the shared per-livery roof materials are updated IN PLACE so every
## house, hall and barn roof follows the town's growth at once (flat colours exactly as rendered).
const ROOF_TIERS := [
    {"name": "T1_Thatch",      "col": Color(0.62, 0.50, 0.22), "rough": 1.00, "metal": 0.0},
    {"name": "T2_WoodShingle", "col": Color(0.38, 0.24, 0.12), "rough": 0.85, "metal": 0.0},
    {"name": "T3_ClayTile",    "col": Color(0.62, 0.26, 0.14), "rough": 0.70, "metal": 0.0},
    {"name": "T4_Slate",       "col": Color(0.20, 0.22, 0.27), "rough": 0.50, "metal": 0.1},
    {"name": "T5_CopperGuild", "col": Color(0.20, 0.62, 0.55), "rough": 0.35, "metal": 0.8},
]
var _roof_tier_applied := -1
var _roof_tier_clock := 0.0

func _apply_roof_tier() -> void:
    var lvl := 1
    if economy != null:
        lvl = int(economy.town_level)
    var t := clampi(lvl, 1, 5) - 1
    if t == _roof_tier_applied:
        return
    _roof_tier_applied = t
    var def: Dictionary = ROOF_TIERS[t]
    for lv in _roof.keys():
        var d := _roof[lv] as StandardMaterial3D
        if d == null:
            continue
        d.albedo_texture = null
        d.albedo_color = (def["col"] as Color).lerp(LIVERY_TINT.get(lv, Color.WHITE), 0.12)
        d.roughness = float(def["rough"])
        d.metallic = float(def["metal"])
    if _thatch_mat != null:
        _thatch_mat.albedo_color = (def["col"] as Color) if t == 0 else Color(0.62, 0.48, 0.28)
    if _snow_now <= 0.0:
        print("[ROOF-TIER] level=", lvl, " tier=", def["name"], " materials=", _roof.size())

## Swap the glb's textureless materials for the project's shared ones, by name.
## glTF keeps material names, so MI_Brick in Blender arrives as MI_Brick here.
## Mr E Dec 15: "the door is halfway through the frame and halfway through the wall". In the kit's house
## models every Door_* mesh sits 0.5 m off its DoorFrame_* (the door's origin is its hinge edge). Slide each door
## sideways, along its own axis, until its centre is the frame's centre. Needs the model inside the tree.
var _doors_moved := 0
var _doors_widened := 0
const DOOR_WIDEN := 1.14
var _align_calls := 0
func _on_node_added_doors(nd: Node) -> void:
    if nd.scene_file_path.begins_with("res://assets/buildings/") and nd.scene_file_path.ends_with(".glb") and not nd.has_meta("doors_aligned"):
        call_deferred("_align_doors_id", nd.get_instance_id())

func _align_doors_id(iid: int) -> void:
    var o := instance_from_id(iid)
    if o != null and o is Node:
        _align_doors(o as Node)

func _align_doors(root_n: Node) -> void:
    if not is_instance_valid(root_n) or root_n.has_meta("doors_aligned"):
        return
    _align_calls += 1
    if not root_n.is_inside_tree():
        return
    root_n.set_meta("doors_aligned", true)
    var all: Array = []
    var st: Array = [root_n]
    while not st.is_empty():
        var c: Node = st.pop_back()
        all.append(c)
        for g in c.get_children():
            st.append(g)
    for d in all:
        if not (d is Node3D) or not String(d.name).begins_with("Door_") or String(d.name).begins_with("DoorFrame"):
            continue
        var dn := d as Node3D
        var dbox := _mesh_box(dn)
        if dbox.size == Vector3.ZERO:
            continue
        var framed := false
        for f in all:
            if not (f is Node3D) or not String(f.name).begins_with("DoorFrame"):
                continue
            if (f as Node3D).global_position.distance_to(dn.global_position) > 0.05:
                continue
            var fbox := _mesh_box(f as Node3D)
            if fbox.size == Vector3.ZERO:
                continue
            framed = true
            var delta := fbox.get_center() - dbox.get_center()
            delta.y = 0.0
            var ax := dn.global_transform.basis.x.normalized()
            var dx := delta.dot(ax)
            if absf(dx) > 0.02 and absf(dx) < 1.0:
                dn.global_position += ax * dx
                _doors_moved += 1
            break
        # round five: the upgraded tiers' doorways have no frame piece, and the 1.12 m leaf left a slit
        # down each side of the opening. Widen those leaves to close it, about their own centre.
        if not framed and String(dn.name).length() > 5 and String(dn.name)[5].is_valid_int():
            var mid := _mesh_box(dn).get_center()
            dn.scale.x *= DOOR_WIDEN
            var off := mid - _mesh_box(dn).get_center()
            off.y = 0.0
            dn.global_position += off
            _doors_widened += 1

## [DOORS] every framed door in the standing town against its frame; anything off is named in the log
func door_check() -> int:
    var seen := 0
    var off := 0
    for d in find_children("Door_*", "Node3D", true, false):
        var sib: Node = d.get_parent()
        for f in (sib.get_children() if sib else []):
            if f is Node3D and String(f.name).begins_with("DoorFrame") and (f as Node3D).global_position.distance_to((d as Node3D).global_position) < 0.6:
                var a := _mesh_box(d as Node3D)
                var b := _mesh_box(f as Node3D)
                var gap := Vector2(a.get_center().x - b.get_center().x, a.get_center().z - b.get_center().z).length()
                if a.size != Vector3.ZERO and b.size != Vector3.ZERO and gap < 1.0:
                    seen += 1
                    if gap > 0.12:
                        off += 1
                        if off <= 8:
                            push_warning("[DOORS] off its frame by %.2f m at %s (%s)" % [gap, (d as Node3D).global_position.snappedf(0.1), sib.name])
                break
    print("[DOORS] checked=%d off_frame=%d moved=%d widened=%d" % [seen, off, _doors_moved, _doors_widened])
    return off

func _mesh_box(n: Node3D) -> AABB:
    var box := AABB()
    var first := true
    var st: Array = [n]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is VisualInstance3D and not (c is Light3D):
            var ab: AABB = (c as VisualInstance3D).global_transform * (c as VisualInstance3D).get_aabb()
            if ab.size != Vector3.ZERO:
                box = ab if first else box.merge(ab)
                first = false
        for g in c.get_children():
            st.append(g)
    return box

func _dress(node: Node, livery: String) -> void:
    if node is MeshInstance3D:
        var mi := node as MeshInstance3D
        var cnt := mi.get_surface_override_material_count()
        for i in range(cnt):
            var m := mi.get_active_material(i)
            if m == null:
                continue
            var parts: PackedStringArray = String(m.resource_name).split(".")
            var key: String = parts[0] if parts.size() > 0 else ""
            var _mlow := String(mi.name).to_lower()
            if key == "MI_Grass" and _thatch_mat != null \
                    and (_mlow.contains("thatch") or _mlow.contains("roof") or _mlow.contains("shingle")):
                mi.set_surface_override_material(i, _thatch_mat)
            elif key != "MI_RoundTiles" and _roof.has(livery) and _mat.has(key) == false \
                    and (_mlow.contains("roof") or _mlow.contains("shingle")):
                # FX-2: roof-named mesh on an unknown material -> livery roof, never raw glb colour
                mi.set_surface_override_material(i, _roof[livery])
            elif key == "MI_RoundTiles" and _roof.has(livery):
                mi.set_surface_override_material(i, _roof[livery])
            elif _mat.has(key):
                mi.set_surface_override_material(i, _mat[key])
    for c in node.get_children():
        _dress(c, livery)

func _build() -> void:
    var we := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sm := ProceduralSkyMaterial.new()
    sm.sky_top_color = Color(0.29, 0.46, 0.74)
    sm.sky_horizon_color = Color(0.72, 0.79, 0.86)
    sm.ground_bottom_color = Color(0.46, 0.52, 0.42)
    sm.ground_horizon_color = Color(0.70, 0.76, 0.80)
    sky.sky_material = sm
    e.sky = sky
    e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    e.ambient_light_energy = 0.85
    # D24: TAA now resolves SSAO's temporal dither, so SSAO stays for contact
    # shadow, but softened (lower intensity + detail) so it reads as shade, not grit.
    # SV-176 e16: SSAO disabled - the Forward Mobile renderer we use does
    # not support SSAO, so every boot logged
    #   WARNING: SSAO is only available when using Forward+ or Compatibility
    # Turning it off kills the warning; sun-shadow + AgX tonemap handle
    # contact shading well enough on their own. If we move to Forward+
    # later, re-enable the four ssao_* tuning lines below.
    e.ssao_enabled = false
    e.tonemap_mode = Environment.TONE_MAPPER_AGX
    # D19a night bloom: emissive windows, lamps and braziers glow after dark
    e.glow_enabled = true
    e.glow_normalized = true
    e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
    e.glow_hdr_threshold = 1.1
    e.glow_intensity = 0.3
    e.glow_strength = 1.0
    e.glow_bloom = 0.03
    # distance haze: far ridges fade into the sky instead of ending hard
    e.fog_enabled = true
    e.fog_light_color = Color(0.70, 0.77, 0.84)
    e.fog_density = 0.0011
    e.fog_aerial_perspective = 0.6
    e.fog_sky_affect = 0.15
    we.environment = e
    add_child(we)

    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(38.0), 0.0)
    sun.light_energy = 1.5
    # SV-171 r7: sun shadow BACK ON. PROF data proved the bottleneck was CPU
    # (_process ~30 ms/frame), not GPU — so r4's shadow kill never bought us
    # the FPS it cost in visual depth. Restoring the tuned shadow params too.
    sun.shadow_enabled = true
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    sun.directional_shadow_max_distance = 80.0
    sun.shadow_bias = 0.03
    sun.shadow_blur = 0.6
    add_child(sun)

    # continuous ground - there are no hex plates in this build
    var gnd := MeshInstance3D.new()
    ## big enough that the mountains close the horizon - no void past the edge
    var extent := 760.0
    gnd.mesh = _ground_mesh(extent, 380)
    ## dirt in town fading to tinted grass outside it - see ground.gdshader
    var gsm := ShaderMaterial.new()
    gsm.shader = load("res://assets/shaders/ground.gdshader")
    var T := "res://assets/kit/textures/"
    gsm.set_shader_parameter("dirt_tex", load(T + "T_Dirt_BaseColor.jpg"))
    gsm.set_shader_parameter("dirt_nrm", load(T + "T_Dirt_Normal.jpg"))
    gsm.set_shader_parameter("grass_tex", load(T + "T_Meadow_BaseColor.jpg"))
    gsm.set_shader_parameter("grass_nrm", load(T + "T_Meadow_Normal.jpg"))
    gsm.set_shader_parameter("scar_c", _scar)
    gsm.set_shader_parameter("scar_r", SCAR_R)
    gsm.set_shader_parameter("town_mask", _town_mask())
    gsm.set_shader_parameter("mask_half", MASK_HALF)
    gsm.set_shader_parameter("water_y", WATER_Y)
    gnd.material_override = gsm
    _ground_mat = gsm
    add_child(gnd)
    _build_toon_grass()

    # road surface: one quad per road cell, overlapping into a ribbon
    var rmat = _mat.get("MI_Cobble")
    if rmat == null:
        rmat = StandardMaterial3D.new()
        rmat.albedo_color = Color(0.37, 0.36, 0.34)
        rmat.roughness = 0.95
    if rmat is StandardMaterial3D:
        rmat = (rmat as StandardMaterial3D).duplicate()
        (rmat as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
    ## A quad per hex paved a 14 m plaza. Draw a ribbon along each road-to-road
    ## link instead, at the real carriageway width.
    if _auth_on:
        _draw_authored_roads()
    for cell in square:
        if _auth_on:
            break
        var sq := MeshInstance3D.new()
        var sp := Hex.pos(cell.x, cell.y)
        sq.mesh = _road_quad_mesh(Vector3(sp.x, 0.0, sp.z), 0.0, Hex.COL_W * 1.1, Hex.ROW_H * 1.25, 0.06)
        sq.material_override = rmat
        sq.position = Vector3(sp.x, 0.0, sp.z)
        add_child(sq)

    var done := {}
    for cell in road_cells:
        var a := Hex.pos(cell.x, cell.y)
        for n in Hex.neighbours(cell):
            if not road_cells.has(n):
                continue
            var key: String = ""
            if cell.x < n.x or (cell.x == n.x and cell.y < n.y):
                key = "%d,%d|%d,%d" % [cell.x, cell.y, n.x, n.y]
            else:
                key = "%d,%d|%d,%d" % [n.x, n.y, cell.x, cell.y]
            if done.has(key):
                continue
            done[key] = true
            var b := Hex.pos(n.x, n.y)
            var d := b - a
            var L := d.length()
            if L < 0.01:
                continue
            var q := MeshInstance3D.new()
            var mid3 := (a + b) * 0.5
            var qyaw := atan2(d.x, d.z)
            q.mesh = _road_quad_mesh(Vector3(mid3.x, 0.0, mid3.z), qyaw, ROAD_W, L + ROAD_W * 0.6, 0.07)
            q.material_override = rmat
            q.position = Vector3(mid3.x, 0.0, mid3.z)
            q.rotation.y = qyaw
            add_child(q)

    for k in HOUSES:
        var hpath: String = String(HOUSES[k]["path"])
        if ResourceLoader.exists(hpath):
            _scene[k] = load(hpath)
        else:
            push_warning("town: missing " + hpath)
    _build_water()
    _build_bridge()
    _build_wall()
    if _scene.is_empty():
        return
    var vrng := RandomNumberGenerator.new()
    vrng.seed = 99
    for plot in plots:
        var shape: String = String(plot.get("shape", "a"))
        if not _scene.has(shape):
            shape = String(_scene.keys()[0])
        var h: Node3D = _scene[shape].instantiate()
        var hp: Vector3 = plot["pos"]
        var _hc := height_at(hp.x, hp.z)
        # FX-18 G: houses were seated at the height under their CENTRE, so on a slope the uphill side sat
        # buried. Sample the footprint and seat the origin at the highest ground under it (capped lift).
        var _hmax := _hc
        var _hd: float = float(HOUSES.get(shape, {"depth": 9.0}).get("depth", 9.0)) * 0.5
        var _yaw: float = float(plot["yaw"])
        for _so in [Vector2(4.2, 0.0), Vector2(-4.2, 0.0), Vector2(0.0, _hd + 0.6), Vector2(0.0, -_hd - 0.6), Vector2(4.2, _hd + 0.6), Vector2(-4.2, _hd + 0.6), Vector2(4.2, -_hd - 0.6), Vector2(-4.2, -_hd - 0.6)]:
            var _w := Vector2(_so.x * cos(_yaw) + _so.y * sin(_yaw), -_so.x * sin(_yaw) + _so.y * cos(_yaw))
            _hmax = maxf(_hmax, height_at(hp.x + _w.x, hp.z + _w.y))
        var _lift := clampf(_hmax - _hc - 0.04, 0.0, 1.6)   # Mr E: buildings looked fused with the ground - sample wider, seat higher
        if _lift > 0.05:
            _bury_fixed += 1
            _bury_max = maxf(_bury_max, _lift)
        _bury_total += 1
        hp.y += _hc + _lift
        h.position = hp
        h.rotation.y = plot["yaw"]
        # cheap variety from one model. NOT a 180 yaw flip - that would turn
        # the door away from the street, which is the whole point of the plot.
        var sx := vrng.randf_range(0.93, 1.10)
        var sy := vrng.randf_range(0.95, 1.18)
        var sz := vrng.randf_range(0.93, 1.10)
        if not plot.has("landmark"):
            h.scale = Vector3(sx, sy, sz)
        plot["node"] = h
        if _house_door.has(shape):
            var dl: Vector3 = _house_door[shape]
            var dw := h.transform * dl        # town root sits at the origin
            var fw := _fwd(plot)
            plot["door_in"] = Vector3(dw.x, height_at(dw.x, dw.z), dw.z) - fw * 0.5
            plot["door"] = Vector3(dw.x, height_at(dw.x, dw.z), dw.z) + fw * 1.4
        add_child(h)
        _align_doors(h)
        var lv: String = String(livery_of.get(plot["district"], "red"))
        _dress(h, lv)
    print("[BURIAL] houses=", _bury_total, " lifted=", _bury_fixed, " max_lift=", snappedf(_bury_max, 0.01))

    _dress_square()
    _dress_landmarks()
    _build_watermill()
    _build_outworks()
    _build_docks()
    _dress_shops()
    # the grass was masked before the shop yards existed: it grew up through the tavern's tables
    var tg := get_node_or_null("ToonGrass")
    if tg != null and tg.get("material") != null:
        (tg.get("material") as ShaderMaterial).set_shader_parameter("town_mask", _town_mask())
    _dress_local()
    _dress_doors()
    _build_towers()
    _street_furniture()
    _dress_streets()
    _scatter_nature()
    _dress_greens()
    _build_scar()
    _build_fields()
    _build_farms()
    # D12: the valley beyond the wall - steadings, the Ashwood, the ford, the Old Footing
    valley = preload("res://scripts/valley.gd").new()
    add_child(valley)
    valley.setup(self)
    biomes = preload("res://scripts/biomes.gd").new()
    add_child(biomes)
    biomes.build(self, valley)
    for z in biomes.zones:
        gsm.set_shader_parameter(z + "_zone", biomes.zones[z])
    # D25: the valley roads and the real south road are only laid now, so some
    # houses placed clear in _resolve_overlaps now stand on a road - sweep again.
    _final_road_sweep()
    _scatter_country()
    _meadow()
    _clear_range_lane()
    _refresh_grass_mask()
    # D3: the town grows with its level - lots, upgrades, new buildings, the wall
    growth = preload("res://scripts/growth.gd").new()
    add_child(growth)
    growth.setup(self)
    growth.show_level(1, true)

## D3: economy.check_town_level calls this; quiet at the founding
func show_level(lv: int, quiet := false) -> void:
    MeshMerge.unbatch()              # the town is about to change which props stand
    if growth != null:
        growth.show_level(lv, quiet)
    _show_garrison(lv, quiet)
    _tier_footprints.call_deferred()  # after the swaps below: the bigger tier models are solid too
    _weld_town.call_deferred()        # after that: the still pieces of each building become one mesh
    _show_well_tier(lv)               # S173: quiet too, so a save loaded at level 7 shows its well
    _show_hall_tier(lv)               # S178: same rule for the Chief's Hall
    _show_inn_tier(lv)                # S179: and for the inn (the market tavern)
    _show_barracks_tier(lv)           # S180: and for the barracks
    _show_granary_tier(lv)            # S187: and for the granary
    _show_chapel_tier(lv)             # S188: and for the chapel
    _show_watermill_tier(lv)          # S189: and for the town's watermill (the wheel is untouched)
    _show_windmill_tier(lv)           # S190: and for the windmill (sails hide on the t1 horse mill)
    _show_sawmill_tier(lv)            # S194: and for the sawmill (the yard is untouched)
    _show_workshop_tier(lv)           # S196: and for the workshop (the yard is untouched)
    _show_mine_tier(lv)               # S197: and for the mine (rocks, rails and wagon are untouched)
    _show_wall_tier(lv)               # S200: and for the town wall (OFF until rendered)
    _show_house_a_tier(lv)            # S191: and for every ordinary shape-a house
    _show_house_b_tier(lv)            # S192: and for every ordinary shape-b house
    _show_house_c_tier(lv)            # S193: and shape c
    _show_house_d_tier(lv)            # S193: and shape d
    _show_market_tier(lv)             # S184: and for the market (four stages)
    _show_special_tier(lv)            # S217: and for every special building (stables/guild/etc)
    # S172: content's town_buildings words for every tier that rose. Deferred so the lines land
    # AFTER economy's own level line; founding (quiet) and falling back are never cried.
    if not quiet and lv > _tiers_level:
        _cry_tiers.call_deferred(_tiers_level, lv)
    _tiers_level = lv
    # S1: a new level is a fanfare for the whole stream (flat, not in the world):
    # level_up, then quest_complete under the Chronicle line. Only on the way up.
    if not quiet and _sound_level > 0 and lv > _sound_level:
        Sfx.play("level_up", -2.0)
        get_tree().create_timer(1.6, true, false, true).timeout.connect(func() -> void:
            Sfx.play("quest_complete", -4.0))
    _sound_level = lv

## S172: cry what rose between two town levels - landmarks, sites, roads and the well first,
## then houses, capped at TIER_CRIES_PER_LEVEL per level stepped. Words only: no mesh is swapped
## here until a gated, rendered session does it.
func _cry_tiers(a: int, b: int) -> void:
    if not _tiers_ready():
        return
    var rows: Array = tiers.changes(a, b)
    var town: Array = []
    var first: Array = []
    var rest: Array = []
    for r in rows:
        if String(r.get("crier", "")) == "":
            continue
        var k := String(r.get("kind", ""))
        if k != "building" and k != "site":
            town.append(r)      # S203: wall / roads / well / market - one of each in Bellmire
        elif k == "building" and String(r.get("landmark", "")) == "":
            rest.append(r)
        else:
            first.append(r)
    var cap: int = TIER_CRIES_PER_LEVEL * maxi(1, b - a)
    var n := 0
    # S203: town-wide risers first, the same three bands as chatcmd B252 - changes() appends them
    # after both entry loops, so with the cap a wall or road cry was cut whenever a landmark rose.
    for r in town + first + rest:
        if n >= cap:
            break
        feed.append(String(r["crier"]))
        n += 1
    # S184: the chat bot's B231 half - one line for the room in content's crier words. Only live
    # play has a TwitchEventSub child (the gates never start Twitch), and its queue does the pacing.
    var es := get_node_or_null("TwitchEventSub")
    if es != null and es.has_method("announce") and chat != null and chat.has_method("town_rise_line"):
        var line := String(chat.call("town_rise_line", rows, b))
        if line != "":
            es.call("announce", line)

## S173: lazy reader shared by the crier and the well (one setup, never repeated on failure)
var _tiers_tried := false
func _tiers_ready() -> bool:
    if tiers == null and not _tiers_tried:
        _tiers_tried = true
        var t = preload("res://scripts/town_tiers.gd").new()
        if t.setup():
            tiers = t
    return tiers != null

## S209: load hour_cries from lore_lines.json once, keyed [tier_str][slot] -> Array of strings.
## Tier keys are "1","2","3"; slot keys are "dawn","noon","dusk","night".
var _hour_cries_tried := false
func _hour_cries_ready() -> bool:
    if not _hour_cries.is_empty():
        return true
    if _hour_cries_tried:
        return false
    _hour_cries_tried = true
    var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
    if f:
        var d = JSON.parse_string(f.get_as_text())
        if d is Dictionary:
            var tb = (d as Dictionary).get("town_buildings")
            if tb is Dictionary:
                var hc = (tb as Dictionary).get("hour_cries")
                if hc is Dictionary:
                    _hour_cries = hc as Dictionary
    return not _hour_cries.is_empty()

## S209: map the economy hour (0..24) to a crier time-slot name.
static func _crier_slot_name(h: float) -> String:
    if h < 6.0:
        return "night"
    elif h < 12.0:
        return "dawn"
    elif h < 17.0:
        return "noon"
    else:
        return "dusk"

## S209: update the crier's shout_lines when the time-of-day slot changes.
## Called from _process every frame; exits early unless the slot name differs.
func _update_crier_lines() -> void:
    if _crier_ref == null or economy == null:
        return
    var slot := _crier_slot_name(economy.hour())
    if slot == _crier_slot:
        return
    _crier_slot = slot
    if not _hour_cries_ready():
        return
    var tier_key := str(clampi(_tiers_level, 1, 3))
    var tier_dict = _hour_cries.get(tier_key)
    if not (tier_dict is Dictionary):
        return
    var lines = (tier_dict as Dictionary).get(slot)
    if lines is Array and not (lines as Array).is_empty():
        _crier_ref.shout_lines = lines as Array

## S173: swap the square's well to the tier mesh for this level - the same stage -> mesh rule as
## town_tiers.changes() (highest town_well_t<k> that exists, k <= the well_to_fountain stage).
## Mesh only: never moves the spawn point, never applies a base offset (t1/t2 sink their lining
## below ground on purpose). No mesh found -> the procedural well stays.
func _show_well_tier(lv: int) -> void:
    if not WELL_TIER_MESHES or _well_parts.is_empty() or not _tiers_ready():
        return
    var ib: int = tiers.stage_index("well_to_fountain", lv)
    var path := ""
    var mcap: int = 4 if ib >= 5 else 3   # S242: t4 (fountain) for stage 5+; Basin (stage 4) keeps t3
    for k in range(mini(ib, mcap), 0, -1):
        var p: String = "res://assets/buildings/town_well_t%d.glb" % k
        if tiers._has_mesh(p):
            path = p
            break
    if path == _well_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return                         # unloadable: keep whatever stands now
    if _well_mesh != null:
        _well_mesh.queue_free()
        _well_mesh = null
    _well_path = path
    for nd in _well_parts:
        (nd as Node3D).visible = path == ""
    if path == "":
        return
    _well_mesh = (ps as PackedScene).instantiate()
    _well_mesh.position = _well_at
    if WELL_TIER_SCALE != 1.0:
        _well_mesh.scale = Vector3.ONE * WELL_TIER_SCALE
    add_child(_well_mesh)
    preload("res://scripts/fountain_fx.gd").dress(_well_mesh)

## S178: swap the Chief's Hall to its tier mesh for this level. tier_of() on the layout entry, then
## mesh_for()'s fallback (highest existing tier <= t). The tier mesh is a child of the lm_hall node
## at its origin; lm_hall's own meshes hide under it. lm_hall's dressing (inscription, wall banners,
## lamps, flagpole) was placed for lm_hall's 13.8 m front, so it stands only beside tier 3, which
## art derived from lm_hall at the same width. No mesh / unloadable -> lm_hall stays as it was.
func _show_hall_tier(lv: int) -> void:
    if not HALL_TIER_MESHES or not is_instance_valid(_hall_node) or not _tiers_ready():
        return
    var e: Dictionary = {}
    for b in tiers.layout.get("buildings", []):
        if b is Dictionary and String(b.get("landmark", "")) == "lm_hall":
            e = b
            break
    if e.is_empty():
        return
    var t: int = tiers.tier_of(e, lv)
    var path: String = tiers.mesh_for(e, t)
    if path.ends_with("_t3.glb") and not HALL_T3_FITS:
        path = ""                      # lm_hall stands for tier 3 until t3 fits its plot
    if path == _hall_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return
    if _hall_mesh != null:
        _hall_mesh.queue_free()
        _hall_mesh = null
    _hall_path = path
    for c in _hall_node.get_children():
        if c is Node3D:
            (c as Node3D).visible = path == ""
    var full := path == "" or path.ends_with("_t3.glb")
    for nd in _hall_dress:
        if is_instance_valid(nd) and nd is Node3D:
            (nd as Node3D).visible = full
    if path == "":
        return
    _hall_mesh = (ps as PackedScene).instantiate()
    _hall_node.add_child(_hall_mesh)

## S179: swap the market tavern's house to the inn tier mesh for this level (see INN_TIER_MESHES).
func _show_inn_tier(lv: int) -> void:
    if not inn_tier_on or not _tiers_ready():
        return
    if _inn_plot.is_empty():
        for pl in plots:
            if String(pl.get("shop", "")) == "tavern" and is_instance_valid(pl.get("node", null)):
                _inn_plot = pl
                break
    if _inn_plot.is_empty():
        return
    var house: Node3D = _inn_plot["node"]
    var e := {"family": "inn", "level": 1}
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _inn_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return
    if _inn_mesh != null:
        _inn_mesh.queue_free()
        _inn_mesh = null
    _inn_path = path
    for c in house.get_children():
        if c is Node3D:
            (c as Node3D).visible = path == ""
    if path == "":
        return
    _inn_mesh = (ps as PackedScene).instantiate()
    # a child, so growth.gd's visibility on the house still governs; the house's variety scale
    # is undone so the inn stands at art's 1:1
    var hs: Vector3 = house.scale
    _inn_mesh.scale = Vector3(1.0 / hs.x, 1.0 / hs.y, 1.0 / hs.z)
    house.add_child(_inn_mesh)

## S180: swap the barracks to its tier mesh for this level (see BARRACKS_TIER_MESHES).
func _show_barracks_tier(lv: int) -> void:
    if not barracks_tier_on or not is_instance_valid(_barracks_node) or not _tiers_ready():
        return
    var e: Dictionary = {}
    for b in tiers.layout.get("buildings", []):
        if b is Dictionary and String(b.get("landmark", "")) == "lm_barracks":
            e = b
            break
    if e.is_empty():
        return
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _barracks_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return
    if _barracks_mesh != null:
        _barracks_mesh.queue_free()
        _barracks_mesh = null
    _barracks_path = path
    for c in _barracks_node.get_children():
        if c is Node3D:
            (c as Node3D).visible = path == ""
    for nd in _barracks_dress:
        if is_instance_valid(nd) and nd is Node3D:
            (nd as Node3D).visible = path == ""
    if path == "":
        return
    _barracks_mesh = (ps as PackedScene).instantiate()
    _barracks_node.add_child(_barracks_mesh)

## S188: swap the chapel to its tier mesh for this level (see CHAPEL_TIER_MESHES).
func _show_chapel_tier(lv: int) -> void:
    if not chapel_tier_on or not is_instance_valid(_chapel_node) or not _tiers_ready():
        return
    var e: Dictionary = {}
    for b in tiers.layout.get("buildings", []):
        if b is Dictionary and String(b.get("landmark", "")) == "lm_chapel":
            e = b
            break
    if e.is_empty():
        return
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _chapel_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return
    if _chapel_mesh != null:
        _chapel_mesh.queue_free()
        _chapel_mesh = null
    _chapel_path = path
    for c in _chapel_node.get_children():
        if c is Node3D:
            (c as Node3D).visible = path == ""
    for nd in _chapel_dress:
        if is_instance_valid(nd) and nd is Node3D:
            (nd as Node3D).visible = path == ""
    if path == "":
        return
    _chapel_mesh = (ps as PackedScene).instantiate()
    _chapel_node.add_child(_chapel_mesh)

## S187: swap the granary to its tier mesh for this level (see GRANARY_TIER_MESHES).
func _show_granary_tier(lv: int) -> void:
    if not granary_tier_on or not is_instance_valid(_granary_node) or not _tiers_ready():
        return
    var e := {"family": "granary", "level": 1}
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _granary_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return
    if _granary_mesh != null:
        _granary_mesh.queue_free()
        _granary_mesh = null
    _granary_path = path
    for c in _granary_node.get_children():
        if c is Node3D:
            (c as Node3D).visible = path == ""
    if path == "":
        return
    _granary_mesh = (ps as PackedScene).instantiate()
    # art is 1:1 on lm_granary's own pivot; undo any scale on the landmark node
    var gs: Vector3 = _granary_node.scale
    _granary_mesh.scale = Vector3(1.0 / gs.x, 1.0 / gs.y, 1.0 / gs.z)
    _granary_node.add_child(_granary_mesh)

## S194: swap the sawmill to its tier mesh for this level (see SAWMILL_TIER_MESHES).
func _show_sawmill_tier(lv: int) -> void:
    if not sawmill_tier_on or not is_instance_valid(_sawmill_node) or not _tiers_ready():
        return
    var e := {"family": "sawmill", "level": 1}
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _sawmill_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return
    if _sawmill_mesh != null:
        _sawmill_mesh.queue_free()
        _sawmill_mesh = null
    _sawmill_path = path
    for c in _sawmill_node.get_children():
        if c is Node3D:
            (c as Node3D).visible = path == ""
    if path == "":
        return
    _sawmill_mesh = (ps as PackedScene).instantiate()
    # art is 1:1 on lm_sawmill's own pivot; undo any scale on the landmark node
    var ss: Vector3 = _sawmill_node.scale
    _sawmill_mesh.scale = Vector3(1.0 / ss.x, 1.0 / ss.y, 1.0 / ss.z)
    _sawmill_node.add_child(_sawmill_mesh)

## S196: swap the workshop to its tier mesh for this level (see WORKSHOP_TIER_MESHES).
func _show_workshop_tier(lv: int) -> void:
    if not workshop_tier_on or not is_instance_valid(_workshop_node) or not _tiers_ready():
        return
    var e := {"family": "workshop", "level": 1}
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _workshop_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return
    if _workshop_mesh != null:
        _workshop_mesh.queue_free()
        _workshop_mesh = null
    _workshop_path = path
    for c in _workshop_node.get_children():
        if c is Node3D:
            (c as Node3D).visible = path == ""
    if path == "":
        return
    _workshop_mesh = (ps as PackedScene).instantiate()
    # art is 1:1 on lm_workshop's own pivot; undo any scale on the landmark node
    var ks: Vector3 = _workshop_node.scale
    _workshop_mesh.scale = Vector3(1.0 / ks.x, 1.0 / ks.y, 1.0 / ks.z)
    _workshop_node.add_child(_workshop_mesh)

## S200: swap the town wall's blocks to the tier mesh for this level (see WALL_TIER_MESHES).
## S202: a tier .glb is a scene of SEVERAL meshes (t1 earth + stakes, t2 hoard + patch + rubble, t3
## one). The first goes on the block MultiMesh; every other mesh gets its own MultiMeshInstance3D
## (_wall_extra) sharing the same chord transforms, each with its own node's local transform (art's
## inverse scale about the box centre). No material_override on any of them.
func _show_wall_tier(lv: int) -> void:
    if not wall_tier_on or not is_instance_valid(_wall_blocks_mmi) or not _tiers_ready():
        return
    var e := {"family": "wall", "level": 1}
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _wall_path:
        # S202: growth.show_level (D3 palisade -> stone) repaints EVERY wall_parts node, the block
        # MultiMesh included, on every level BEFORE this runs - so a level-up inside one tier would
        # paint the tier one flat colour again. Take the override back off for a tier.
        if path != "":
            _wall_blocks_mmi.material_override = null
        return
    var meshes: Array = []          # [Mesh, Transform3D local]
    if path != "":
        var ps = load(path)
        if not (ps is PackedScene):
            return
        var root: Node = (ps as PackedScene).instantiate()
        var stack: Array = [root]
        while not stack.is_empty():
            var nd: Node = stack.pop_front()
            if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
                var local := Transform3D.IDENTITY
                var n: Node = nd
                while n != null and n != root:      # the node's transform in the scene root's space
                    if n is Node3D:
                        local = (n as Node3D).transform * local
                    n = n.get_parent()
                meshes.append([(nd as MeshInstance3D).mesh, local])
            stack.append_array(nd.get_children())
        root.free()
        if meshes.is_empty():
            return
    else:
        meshes.append([BoxMesh.new(), Transform3D.IDENTITY])
    _wall_path = path
    var hf := _wall_tier_h(path)
    for x in _wall_extra:
        if is_instance_valid(x):
            x.queue_free()
    _wall_extra.clear()
    for m in range(meshes.size()):
        var mmi: MultiMeshInstance3D = _wall_blocks_mmi
        if m > 0:
            mmi = MultiMeshInstance3D.new()
            var nm := MultiMesh.new()
            nm.transform_format = MultiMesh.TRANSFORM_3D
            mmi.multimesh = nm
            add_child(mmi)
            _wall_extra.append(mmi)
        var mm := mmi.multimesh
        mm.mesh = meshes[m][0]
        if m > 0:
            mm.instance_count = _wall_bx.size()
        var local: Transform3D = meshes[m][1]
        for i in range(mini(_wall_bx.size(), mm.instance_count)):
            mm.set_instance_transform(i, _wall_tier_xf(_wall_bx[i], hf) * local)
        mmi.material_override = _wall_stone if path == "" else null
    if is_instance_valid(_wall_merl_mmi):
        _wall_merl_mmi.visible = path == ""

## S202: THE WALL GAINS HEIGHT WITH ITS TIER. Art's three meshes fill the unit box's Y to within 5%
## (t1 0.98, t2 0.95, t3 1.00), and every block was stretched to the same WALL_H + 1 = 6.0 chord, so
## t1 and t3 stood exactly as tall. The block height (foot 1 m below ground) is now per tier: a low
## stake palisade, the old 6.0 rubble wall, a tall ashlar curtain still under the 7.6 m towers.
const WALL_TIER_H := [4.6, 6.0, 7.4]
func _wall_tier_h(path: String) -> float:
    for k in range(WALL_TIER_H.size(), 0, -1):
        if path.ends_with("_t%d.glb" % k):
            return WALL_TIER_H[k - 1]
    return 0.0                      # the box wall: keep the chord as built

## S201: art's warning 2. A chord block is hi - lo = WALL_H + 1 + |terrain delta| tall, so on a slope a
## tier mesh would stretch. For a tier the block keeps its foot at lo and takes the tier's own height
## hf (S202: per tier, see WALL_TIER_H): the high end sinks |delta| into the ground instead of
## stretching. The box wall (hf == 0) keeps the stretch it has always had.
func _wall_tier_xf(xf: Transform3D, hf: float) -> Transform3D:
    if hf <= 0.0:
        return xf
    var h := xf.basis.y.length()
    var lo := xf.origin.y - h * 0.5
    var b := Basis(xf.basis.x, xf.basis.y * (hf / h), xf.basis.z)
    return Transform3D(b, Vector3(xf.origin.x, lo + hf * 0.5, xf.origin.z))

## S197: swap the mine mouth to its tier mesh for this level (see MINE_TIER_MESHES).
func _show_mine_tier(lv: int) -> void:
    if not mine_tier_on or not is_instance_valid(_mine_node) or not _tiers_ready():
        return
    var e := {"family": "mine", "level": 1}
    var t: int = tiers.tier_of(e, lv)
    var path: String = tiers.mesh_for(e, t)
    if path == _mine_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return
    if _mine_mesh != null:
        _mine_mesh.queue_free()
        _mine_mesh = null
    _mine_path = path
    for c in _mine_proc:
        if is_instance_valid(c):
            (c as Node3D).visible = path == ""
    if is_instance_valid(_mine_glow):
        _mine_glow.visible = path == "" or path.ends_with("_t3.glb")
    for r in _mine_rear:
        if is_instance_valid(r):
            (r as Node3D).visible = path == ""
    if path == "":
        return
    _mine_mesh = (ps as PackedScene).instantiate()
    _mine_node.add_child(_mine_mesh)

## S189: swap the town watermill to its tier mesh for this level (see WATERMILL_TIER_MESHES).
## Same recipe as the granary; the wheel is a sibling of _watermill_node and is never hidden here.
func _show_watermill_tier(lv: int) -> void:
    if not watermill_tier_on or not is_instance_valid(_watermill_node) or not _tiers_ready():
        return
    var e := {"family": "watermill", "level": 1}
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _watermill_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return
    if _watermill_mesh != null:
        _watermill_mesh.queue_free()
        _watermill_mesh = null
    _watermill_path = path
    for c in _watermill_node.get_children():
        if c is Node3D:
            (c as Node3D).visible = path == ""
    if path == "":
        return
    _watermill_mesh = (ps as PackedScene).instantiate()
    # art is 1:1 on lm_watermill's own pivot; undo any scale on the landmark node
    var ws: Vector3 = _watermill_node.scale
    _watermill_mesh.scale = Vector3(1.0 / ws.x, 1.0 / ws.y, 1.0 / ws.z)
    _watermill_node.add_child(_watermill_mesh)

## S190: swap the windmill to its tier mesh for this level (see WINDMILL_TIER_MESHES).
## Same recipe as the granary; the sail hub is a sibling of _windmill_node and only its
## visibility is set here - off on t1 (no tower to carry it), on for t2/t3 and for the base mesh.
func _show_windmill_tier(lv: int) -> void:
    if not windmill_tier_on or not is_instance_valid(_windmill_node) or not _tiers_ready():
        return
    var e := {"family": "windmill", "level": 1}
    var t: int = tiers.tier_of(e, lv)
    var path: String = tiers.mesh_for(e, t)
    if is_instance_valid(_windmill_hub):
        _windmill_hub.visible = path == "" or not path.ends_with("_t1.glb")
    if path == _windmill_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return
    if _windmill_mesh != null:
        _windmill_mesh.queue_free()
        _windmill_mesh = null
    _windmill_path = path
    for c in _windmill_node.get_children():
        if c is Node3D:
            (c as Node3D).visible = path == ""
    if path == "":
        return
    _windmill_mesh = (ps as PackedScene).instantiate()
    # art is 1:1 on lm_windmill's own pivot; undo any scale on the landmark node
    var ms: Vector3 = _windmill_node.scale
    _windmill_mesh.scale = Vector3(1.0 / ms.x, 1.0 / ms.y, 1.0 / ms.z)
    _windmill_node.add_child(_windmill_mesh)

## S191: swap every plain shape-a house to its tier mesh for this level (see HOUSE_A_TIER_MESHES).
## One path for the whole town (the shared clock), so it only re-instances when the tier changes.
func _show_house_a_tier(lv: int) -> void:
    if not house_a_tier_on or not _tiers_ready():
        return
    var e := {"family": "house_a", "level": 1}
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _house_a_path:
        return
    var n := _swap_house_shape("a", path)
    if n < 0:
        return
    _house_a_path = path
    house_a_swapped = n

## S192: the same for every plain shape-b house (see HOUSE_B_TIER_MESHES).
func _show_house_b_tier(lv: int) -> void:
    if not house_b_tier_on or not _tiers_ready():
        return
    var e := {"family": "house_b", "level": 1}
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _house_b_path:
        return
    var n := _swap_house_shape("b", path)
    if n < 0:
        return
    _house_b_path = path
    house_b_swapped = n

## S193: the same for every plain shape-c and shape-d house (see HOUSE_C/D_TIER_MESHES).
func _show_house_c_tier(lv: int) -> void:
    if not house_c_tier_on or not _tiers_ready():
        return
    var e := {"family": "house_c", "level": 1}
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _house_c_path:
        return
    var n := _swap_house_shape("c", path)
    if n < 0:
        return
    _house_c_path = path
    house_c_swapped = n

func _show_house_d_tier(lv: int) -> void:
    if not house_d_tier_on or not _tiers_ready():
        return
    var e := {"family": "house_d", "level": 1}
    var path: String = tiers.mesh_for(e, tiers.tier_of(e, lv))
    if path == _house_d_path:
        return
    var n := _swap_house_shape("d", path)
    if n < 0:
        return
    _house_d_path = path
    house_d_swapped = n

## S191/S192: put `path` on every plain plot of `shape` (no landmark, not the inn's tavern) as a
## child of the house at its own origin, or restore the base mesh when path is "". Returns the
## number of plots that wear it, or -1 (nothing touched) when the path does not load.
## Mr E 14 Dec: every tier-2 house wore its roof ~0.8 m too high - the roof's lowest edge sat exactly on
## the wall top, so a dark slit ran along the eaves (the tier-3 and base meshes tuck the roof ~0.8 m below it).
## Drop the roof pieces (and the chimney that rides on them) by a per-shape amount measured from the glbs.
const T2_ROOF_DROP := {"a": 0.78, "b": 0.55, "c": 0.65, "d": 0.78}
func _lower_roof(root: Node, drop: float) -> void:
    var st: Array = [root]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is Node3D and c != root and (String(c.name).begins_with("Roof") or String(c.name).begins_with("Chimney")):
            (c as Node3D).position.y -= drop
            continue
        for g in c.get_children():
            st.append(g)

func _swap_house_shape(shape: String, path: String) -> int:
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return -1
    var n := 0
    for pl in plots:
        if String(pl.get("shape", "")) != shape or pl.has("landmark"):
            continue
        if inn_tier_on and String(pl.get("shop", "")) == "tavern":
            continue                  # the inn ladder owns that house (S179)
        var house = pl.get("node", null)
        if not (is_instance_valid(house) and house is Node3D):
            continue
        var old = pl.get("tier_mesh", null)
        if is_instance_valid(old):
            (old as Node).queue_free()
        pl.erase("tier_mesh")
        for c in (house as Node3D).get_children():
            if c is Node3D:
                (c as Node3D).visible = path == ""
        if path == "":
            continue
        var m: Node3D = (ps as PackedScene).instantiate()
        (house as Node3D).add_child(m)
        if path.ends_with("_t2.glb"):
            _lower_roof(m, float(T2_ROOF_DROP.get(shape, 0.7)))
        _dress(m, String(livery_of.get(pl.get("district", ""), "red")))
        pl["tier_mesh"] = m
        n += 1
    return n

## S217: swap every special building (stables, guild, bathhouse, mage_tower) to its
## tier mesh for this town level. Each special has its own clock (UNLOCK + 0/2/4).
func _show_special_tier(lv: int) -> void:
    if not special_tier_on or not _tiers_ready() or growth == null:
        return
    for key in growth.specials:
        var ul := int(growth.UNLOCK.get(key, 1))
        # S217: mirror the special_ve defaults: tier_at = [unlock, unlock+2, unlock+4]
        var ve := {"family": key, "level": ul, "tier_at": [ul, ul + 2, ul + 4]}
        var t: int = tiers.tier_of(ve, lv)
        if t <= 0:
            continue
        var path: String = tiers.mesh_for(ve, t)
        growth.swap_special_mesh(key, path)

## S184: the stall-ring slot the market stands on - the one whose stall is furthest from any house.
func _pick_market_slot() -> bool:
    if _market_slot >= 0:
        return true
    if _stalls.is_empty() or _market_pos == Vector3.ZERO:
        return false
    var best := -1
    var room := -1.0
    for i in range(_stalls.size()):
        var sp: Vector3 = _stalls[i][0]
        var near := INF
        for pl in plots:
            var nd = pl.get("node", null)
            if is_instance_valid(nd) and nd is Node3D:
                var q: Vector3 = (nd as Node3D).global_position
                near = minf(near, Vector2(q.x - sp.x, q.z - sp.z).length())
        if near > room:
            room = near
            best = i
    if best < 0:
        return false
    _market_slot = best
    var at: Vector3 = _stalls[best][0]
    _market_slot_at = Vector3(at.x, height_at(at.x, at.z), at.z)
    _market_slot_yaw = float(_stalls[best][1])
    if best < _stall_nodes.size() and is_instance_valid(_stall_nodes[best]):
        _market_slot_prop = _stall_nodes[best]
    print("S184_MARKET slot=%d at=%s room=%.1f m" % [best, str(_market_slot_at), room])
    return true

## S184: swap the market slot to its stage mesh for this level (see MARKET_TIER_MESHES).
func _show_market_tier(lv: int) -> void:
    if not market_tier_on or not _tiers_ready() or not _pick_market_slot():
        return
    var ib: int = tiers.stage_index("market_growth", lv)
    var path := ""
    for k in range(mini(ib, 4), 0, -1):
        var p: String = "res://assets/buildings/town_market_t%d.glb" % k
        if tiers._has_mesh(p):
            path = p
            break
    if path == _market_path:
        return
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return                         # unloadable: keep whatever stands now
    if _market_mesh != null:
        _market_mesh.queue_free()
        _market_mesh = null
    _market_path = path
    if is_instance_valid(_market_slot_prop):
        _market_slot_prop.visible = path == ""
    if path == "":
        _market_carve()
        return
    _market_mesh = (ps as PackedScene).instantiate()
    _market_mesh.position = _market_slot_at
    _market_mesh.rotation.y = _market_slot_yaw
    add_child(_market_mesh)
    _market_carve()

## S185: the stage is a district people walk AROUND, not through. Swap its footprint in _solid_rects
## (the settle sees it at once) and, once the town's nav exists, rebake it so routes go round too.
func _market_carve() -> void:
    for r in _market_rect:
        _solid_rects.erase(r)
    _market_rect = []
    if _market_mesh == null:
        return
    var parts := _geom_rects(_market_mesh)      # what stands there, not one box round the whole district
    _solid_rects.append_array(parts)
    _market_rect = parts
    _sgrid_key = ""
    _sgrid_f = -100000
    if nav != null and is_instance_valid(nav):
        nav.queue_free()
        nav = null
        _bake_nav()
        _roads = null
        market_rebakes += 1
    print("S185_MARKET carve=%d rects rebakes=%d" % [_market_rect.size(), market_rebakes])

## ---------------------------------------------------------------- dressing
func _spawn(dir_path: String, name: String, pos: Vector3, yaw: float,
            scale_f: float = 1.0) -> bool:
    var path := dir_path + name + ".gltf"
    if not ResourceLoader.exists(path):
        return false
    if not _scene.has(path):
        _scene[path] = load(path)
    var n: Node3D = _scene[path].instantiate()
    if dir_path == PROPS:
        scale_f *= PROP_SCALE
    pos.y += height_at(pos.x, pos.z)
    n.position = pos
    n.rotation.y = yaw
    if scale_f != 1.0:
        n.scale = Vector3.ONE * scale_f
    add_child(n)
    Rig.fix_vcol(n)
    if name == "Stall_Empty":
        _hide_stall_beam(n)
    if name in ["Stall_Empty", "Stall_Cart_Empty"]:
        var R := preload("res://scripts/stall_roof.gd")
        R.fit(n, R.COLOURS[absi(hash(Vector2i(int(pos.x), int(pos.z)))) % R.COLOURS.size()])
    if name.begins_with("Banner"):
        _rest_on_ground(n)
    _solid_of(n)
    return true

## Mr E 16 Dec: the plain stall model carries a grey metal trough under its counter. Its metal surface is all of it.
var _unseen: StandardMaterial3D
func _hide_stall_beam(n: Node) -> void:
    if _unseen == null:
        _unseen = StandardMaterial3D.new()
        _unseen.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
        _unseen.albedo_color = Color(0, 0, 0, 0)
    for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
        for i in mi.mesh.get_surface_count():
            var m := mi.get_active_material(i)
            if m != null and m.resource_name == "MI_Trim_Metal":
                mi.set_surface_override_material(i, _unseen)

## ---- HD walking: every solid piece of furniture leaves a footprint that the
## navigation mesh carves out, so nobody walks through tables, stalls, benches
var _solid_rects: Array = []
var _wall_solid: Array = []
var nav: TownNav = null
var _roads = null                # scripts/road_routes.gd: trips follow the streets
var _nav_dirty := false

## anything solid put down after the first bake registers here (centre, yaw, half extents);
## the navmesh and the street graph are rebuilt once, at the end of the frame
func add_solid(c: Vector3, yaw: float, he: Vector2) -> void:
    _solid_rects.append([Vector2(c.x, c.z), Vector2(cos(yaw), -sin(yaw)), Vector2(sin(yaw), cos(yaw)), he])
    _sgrid_key = ""
    _sgrid_f = -100000
    if nav != null and not _nav_dirty:
        _nav_dirty = true
        _rebake_nav.call_deferred()

func _rebake_nav() -> void:
    _nav_dirty = false
    if nav != null and is_instance_valid(nav):
        nav.queue_free()
        nav = null
        _bake_nav()
        _roads = null

## round five: every fence panel stops feet (the drawn-only rings were walked straight through).
## A panel is 2.06 m along its local X; the gate is the gap the builder leaves.
var fence_panels: Array = []      # [centre, yaw] (measurements)
func fence_solid(q: Vector3, yaw: float) -> void:
    fence_panels.append([q, yaw])
    if OS.get_environment("JESTS_FENCE_OPEN") == "":
        add_solid(q, yaw, Vector2(1.03, 0.12))

const BODY_HIGH := 2.0          # what is above this is walked under
var _low_boxes := {}            # scene + height -> the outline below it

## the outline of everything in n below `top` (n's own space)
func _low_box(n: Node3D, top: float) -> AABB:
    var key := "%s|%.2f" % [n.scene_file_path, top]
    if n.scene_file_path != "" and _low_boxes.has(key):
        return _low_boxes[key]
    var box := AABB()
    var first := true
    var inv := n.global_transform.affine_inverse()
    for c in [n] + n.find_children("*", "MeshInstance3D", true, false):
        if not (c is MeshInstance3D) or (c as MeshInstance3D).mesh == null:
            continue
        var xf: Transform3D = inv * (c as MeshInstance3D).global_transform
        for v: Vector3 in (c as MeshInstance3D).mesh.get_faces():
            var q := xf * v
            if q.y <= top:
                box = AABB(q, Vector3.ZERO) if first else box.expand(q)
                first = false
    if n.scene_file_path != "":
        _low_boxes[key] = box
    return box

## placement rule (26 Dec): no crate or barrel on a doorstep
const LOOSE := ["Crate", "Barrel", "Bucket", "FarmCrate"]
func _in_the_way(file: String, c: Vector2) -> bool:
    for w: String in LOOSE:
        if file.begins_with(w):
            return _door_near(Vector3(c.x, 0.0, c.y), 1.1) != Vector3.INF
    return false

var _solid_nodes: Array = []     # [node, its footprint], so what stands on a road can be taken away
const WAY_CLEAR := ["Pine", "Bush", "CommonTree", "TwistedTree", "DeadTree", "Tree", "Rock", "Crate", "Barrel"]

## 27 Dec: pines, bushes and boxes planted before the lanes were laid stood in the middle of them
func _clear_ways() -> void:
    var gone := 0
    for e: Array in _solid_nodes.duplicate():
        var n: Node3D = e[0]
        var r: Array = e[1]
        var file: String = n.scene_file_path.get_file()
        if not WAY_CLEAR.any(func(w: String) -> bool: return file.begins_with(w)):
            continue
        if _road_under(r, 0.9):
            n.visible = false
            _solid_rects.erase(r)
            _solid_nodes.erase(e)
            gone += 1
    _sgrid_f = -100000
    _sgrid_key = ""
    print("[WAYS] cleared %d things off the roads" % gone)

## does a road's middle pass within `by` of this footprint
func _road_under(r: Array, by: float) -> bool:
    var c: Vector2 = r[0]
    var he: Vector2 = r[3]
    var reach := he.length() + by
    for sg: Array in _road_segs:
        var a := Vector2(sg[0].x, sg[0].z)
        var b := Vector2(sg[1].x, sg[1].z)
        if c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b)) > reach:
            continue
        var steps := maxi(1, ceili(a.distance_to(b) / 0.4))
        for i in steps + 1:
            var d: Vector2 = a.lerp(b, float(i) / steps) - c
            if Vector2(maxf(absf(d.dot(r[1])) - he.x, 0.0), maxf(absf(d.dot(r[2])) - he.y, 0.0)).length() < by:
                return true
    return false

func _solid_of(n: Node3D) -> void:
    var box := AABB()
    var first := true
    var inv := n.global_transform.affine_inverse()
    var st: Array = [n]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is MeshInstance3D:
            var ab: AABB = (inv * (c as MeshInstance3D).global_transform) * (c as MeshInstance3D).get_aabb()
            box = ab if first else box.merge(ab)
            first = false
        for g in c.get_children():
            st.append(g)
    if first:
        return
    var sc := n.scale.x
    var he := Vector2(box.size.x, box.size.z) * 0.5 * sc
    # D91: a bush is never walked through, however low and small it is - the
    # flat-thing rule had let the smaller bushes go unregistered
    if (box.size.y * sc < 0.35 or maxf(he.x, he.y) < 0.2) and not n.scene_file_path.get_file().begins_with("Bush"):
        return                  # rugs, mugs and flat things are walked over
    # 26 Dec: solid is what stands at body height. The whole outline made walls of tree canopies and eaves.
    var low := _low_box(n, box.position.y + BODY_HIGH / maxf(sc, 0.01))
    if low.size != Vector3.ZERO:
        var trunk := minf(0.3 / maxf(sc, 0.01), minf(box.size.x, box.size.z))
        var w := Vector3(maxf(low.size.x, trunk), low.size.y, maxf(low.size.z, trunk))
        box = AABB(low.get_center() - w * 0.5, w)
        he = Vector2(box.size.x, box.size.z) * 0.5 * sc
    var yaw := n.rotation.y
    var ax := Vector2(cos(yaw), -sin(yaw))
    var az := Vector2(sin(yaw), cos(yaw))
    var cen := box.get_center() * sc
    var c2 := Vector2(n.position.x, n.position.z) + ax * cen.x + az * cen.z
    if _in_the_way(n.scene_file_path.get_file(), c2):
        n.visible = false
        return
    _solid_rects.append([c2, ax, az, he + Vector2(0.1, 0.1)])
    _solid_nodes.append([n, _solid_rects.back()])
    _sgrid_f = -100000          # D91: a new footprint is seen at once, not up to 600 frames late
    var fnm := n.scene_file_path.get_file().get_basename()
    for gp in CREVICE_GOODS:
        if fnm.begins_with(gp):
            _crevice_goods.append([_solid_rects.back(), n])
            break

## ---- the tier models are bigger than the houses they replace (and the market is a district):
## their footprints are read off the triangles that stand at body height, in 0.5 m cells
func _geom_rects(root: Node3D) -> Array:
    const C := 0.5
    var cells := {}
    for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
        if mi.mesh == null or not mi.is_visible_in_tree():
            continue
        var x := mi.global_transform
        var f := mi.mesh.get_faces()
        for i in range(0, f.size(), 3):
            var a := x * f[i]
            var b := x * f[i + 1]
            var d := x * f[i + 2]
            var g := height_at(a.x, a.z)
            if maxf(a.y, maxf(b.y, d.y)) < g + 0.4 or minf(a.y, minf(b.y, d.y)) > g + 1.6:
                continue
            var n := maxi(1, int(ceil(maxf(a.distance_to(b), maxf(a.distance_to(d), b.distance_to(d))) / 0.35)))
            for u in n + 1:
                for v in n + 1 - u:
                    var p := a + (b - a) * (float(u) / n) + (d - a) * (float(v) / n)
                    if p.y >= g + 0.4 and p.y <= g + 1.6:
                        cells[Vector2i(floori(p.x / C), floori(p.z / C))] = true
    var keys := cells.keys()
    keys.sort_custom(func(p, q): return p.y < q.y or (p.y == q.y and p.x < q.x))
    var out: Array = []
    var i := 0
    while i < keys.size():
        var j := i
        while j + 1 < keys.size() and keys[j + 1].y == keys[i].y and keys[j + 1].x == keys[j].x + 1:
            j += 1
        var wide: float = (keys[j].x - keys[i].x + 1) * C
        out.append([Vector2(keys[i].x * C + wide * 0.5, (keys[i].y + 0.5) * C), Vector2(1, 0), Vector2(0, 1), Vector2(wide * 0.5, C * 0.5)])
        i = j + 1
    return out

var _tier_rects: Array = []
## every building from the kits, welded (mesh_merge.gd). JESTS_NO_WELD=1 turns it off for comparison.
func _weld_town() -> void:
    if OS.get_environment("JESTS_NO_WELD") != "":
        return
    var moving: Array = []
    for sp in _spinners:
        moving.append(sp[0])
    var t0 := Time.get_ticks_msec()
    var before: int = MeshMerge.stats["roots"]
    var builds: Array = find_children("*", "Node3D", true, false).filter(func(x): return x.scene_file_path.begins_with("res://assets/buildings/"))
    for n: Node in builds:
        _align_doors(n)        # before welding: a welded door can no longer be moved
    door_check()
    for n: Node in builds:
        if is_instance_valid(n):
            MeshMerge.weld(n as Node3D, moving)
    if int(MeshMerge.stats["roots"]) != before:
        print("[WELD] ", MeshMerge.stats, " ms=", Time.get_ticks_msec() - t0)
    t0 = Time.get_ticks_msec()
    print("[BATCH] ", MeshMerge.batch(self, moving), " ms=", Time.get_ticks_msec() - t0)


func _tier_footprints() -> void:
    for r in _tier_rects:
        _solid_rects.erase(r)
    _tier_rects = []
    for m in [_inn_mesh, _hall_mesh, _barracks_mesh, _granary_mesh, _chapel_mesh, _sawmill_mesh, _workshop_mesh]:
        if m != null and is_instance_valid(m) and (m as Node3D).is_visible_in_tree():
            _tier_rects.append_array(_geom_rects(m).filter(func(r: Array) -> bool:
                return _door_near(Vector3(r[0].x, 0.0, r[0].y), 1.2) == Vector3.INF))     # the step in front of a door stays open
    _solid_rects.append_array(_tier_rects)
    _sgrid_key = ""
    _sgrid_f = -100000
    if nav != null:
        _rebake_nav()
    for o in people:            # a keeper posted where a wall now stands steps out of it
        if is_instance_valid(o) and bool(o.get("stay")) and not solid_at((o as Node3D).global_position, 0.0).is_empty():
            (o as Node3D).global_position = _post_clear((o as Node3D).global_position, 0.3)

## the exe holds no secrets: Mr E puts twitch.cfg (and supabase.json for the hub) beside it once,
## and it is copied into the user data folder, where the game has always read them
func _adopt_beside(file: String) -> void:
    var from := OS.get_executable_path().get_base_dir().path_join(file)
    var to := "user://" + file
    if FileAccess.file_exists(from) and (not FileAccess.file_exists(to) or FileAccess.get_modified_time(from) > FileAccess.get_modified_time(to)):
        DirAccess.copy_absolute(from, ProjectSettings.globalize_path(to))

## ---- D91d: NO CREVICES. A crate, barrel or bucket set down a hand's breadth off a wall leaves a
## sliver one body wide: room for one, never two, and nowhere to go - the last overlap frame of
## the 20-minute town soak was two peasants in exactly that sliver (34.2,-69.8), between the north
## store's house and the FarmCrate_Apple its yard sets 0.1-0.4 m off the wall (at a slant, so it
## is a wedge). Fix the SOURCE, not the settle: once the town is dressed and before the navmesh is
## baked, every loose good (never a seat, table, stall or tree) looks out from each of its four
## sides. Where another solid stands closer than a person is wide (CREVICE_W, padded footprint to
## padded footprint) along at least two of the side's five probe lines, the sliver is a channel
## nobody should be in, and it is FILLED with a footprint of its own - nothing visible moves, the
## crate stays where the yard put it. A gap a person can use is left alone.
const CREVICE_GOODS := ["Barrel", "Bucket", "FarmCrate", "Crate_", "Bag", "Pot_", "Vase_",
    "Chest_Wood", "Anvil_Log", "Whetstone"]
const CREVICE_W := 0.8
var _crevice_goods: Array = []
var crevices_closed := 0
func _close_crevices() -> void:
    var fill: Array = []
    for e in _crevice_goods:
        var r: Array = e[0]
        if not is_instance_valid(e[1]):
            continue
        var c: Vector2 = r[0]
        var ax: Vector2 = r[1]
        var az: Vector2 = r[2]
        var he: Vector2 = r[3]
        for side in [[ax, he.x, az, he.y, 0], [-ax, he.x, az, he.y, 0], [az, he.y, ax, he.x, 1], [-az, he.y, ax, he.x, 1]]:
            var dv: Vector2 = side[0]
            var lat: Vector2 = side[2]
            var lw: float = float(side[3]) - 0.05
            var hits := 0
            var gmax := 0.0
            # the side's two ends, its middle, and a step PAST each corner - a slanted good
            # leaves its sliver at the corner, diagonally off the side (the (34.0,-69.9) cell)
            for lo in [-lw - 0.3, -lw, 0.0, lw, lw + 0.3]:
                var t := 0.02
                while t <= CREVICE_W:
                    var q: Vector2 = c + dv * (float(side[1]) + t) + lat * float(lo)
                    if not solid_at(Vector3(q.x, 0.0, q.y), 0.0).is_empty():
                        hits += 1
                        gmax = maxf(gmax, t)
                        break
                    t += 0.04
            if hits < 2 or gmax <= 0.02:
                continue                # open, a passing corner, or already touching
            var d := gmax * 0.5 + 0.03
            var fc: Vector2 = c + dv * (float(side[1]) + d - 0.03)
            var fhe := Vector2(d, he.y + 0.3) if int(side[4]) == 0 else Vector2(he.x + 0.3, d)
            # 27 Dec: never a filler where people walk up to a door or along a road
            if _door_near(Vector3(fc.x, 0.0, fc.y), 2.6) != Vector3.INF or _road_under([fc, ax, az, fhe], 0.6):
                continue
            fill.append([fc, ax, az, fhe])
    for f in fill:
        _solid_rects.append(f)
    crevices_closed = fill.size()
    _sgrid_key = ""
    _sgrid_f = -100000

func _bake_nav() -> void:
    var rects: Array = _solid_rects.duplicate()
    for plot in plots:
        var sh: String = String(plot.get("shape", "a"))
        if not _house_box.has(sh):
            continue
        var he: Vector2 = (_house_box[sh][0] as Vector2) * 1.04 + Vector2(0.15, 0.15)
        var off: Vector2 = _house_box[sh][1]
        var yaw: float = float(plot["yaw"])
        var ax := Vector2(cos(yaw), -sin(yaw))
        var az := Vector2(sin(yaw), cos(yaw))
        var pp: Vector3 = plot["pos"]
        rects.append([Vector2(pp.x, pp.z) + ax * off.x + az * off.y, ax, az, he])
    var solids: Array = []
    for o in _objs:
        if float(o[1]) <= 2.65:
            solids.append([o[0], float(o[1]) * 0.75])
    var extent := maxf(260.0, Vector2(_scar.x, _scar.z).length() + 40.0)
    var band: Array = []
    var x := -extent
    while x < extent:
        # v3: 1 m pieces so the opening is exactly the bridge deck (+-3.2 m) - the old 3 m pieces left 9 m open, and
        # heroes waded in the water beside the bridge. The ford (D12) stays open too.
        var x2 := x + 1.0
        var mid := (x + x2) * 0.5
        if absf(mid) > 3.1 and absf(mid - FORD_X) > 3.0:
            # out to the water's visible edge. Beside the bridge the pieces lie square to it, or the gap
            # slants with the river and walkers step off the side of the deck
            var za := river_z_fast(mid) if absf(mid) < 16.0 else river_z_fast(x)
            var zb := za if absf(mid) < 16.0 else river_z_fast(x2)
            band.append([Vector3(x, 0, za), Vector3(x2, 0, zb), RIVER_W * 1.15 + 0.5])
        x = x2
    nav = TownNav.new()
    add_child(nav)
    nav.setup(self, extent, solids, rects, _wall_solid, band)

## river centreline z at x, straight from the meander formula (river_z searches)
func river_z_fast(x: float) -> float:
    return 134.0 + 9.0 * sin(x * 0.017) + 5.0 * sin(x * 0.045 + 1.3)

## The square is LAID OUT, not scattered: a well in the middle, stalls on a
## ring facing it, set between the streets that run into the square so no
## stall blocks a way in.
## D91f: the nearest house door step within r of p (2D), or INF
const MARKET_DOOR_CLEAR := 3.6
var _square_goods_moved := 0
func _door_near(p: Vector3, r: float) -> Vector3:
    var best := Vector3.INF
    var bd := r
    for plot in plots:
        if not plot.has("door"):
            continue
        var d: Vector3 = plot["door"]
        var l := Vector2(d.x - p.x, d.z - p.z).length()
        if l < bd:
            bd = l
            best = d
    return best

## audit A12: after dark the big square was nearly black and its people invisible on stream. Eight posts round the
## rim and four by the well.
func _square_lamps(c: Vector3) -> void:
    if _square_rect.size.x <= 0.0:
        return
    var sq := _square_rect.grow(-1.6)
    var mid := sq.get_center()
    var spots: Array = []
    for x in [sq.position.x, mid.x, sq.end.x]:
        for z in [sq.position.y, mid.y, sq.end.y]:
            if x != mid.x or z != mid.y:
                spots.append(Vector3(x, 0.0, z))
    for a in range(4):
        var ang := PI * 0.25 + PI * 0.5 * float(a)
        spots.append(c + Vector3(cos(ang), 0.0, sin(ang)) * 11.0)
    for sp: Vector3 in spots:
        if _door_near(sp, 2.0) != Vector3.INF:
            continue
        var to := Vector3(c.x - sp.x, 0.0, c.z - sp.z).normalized()
        _lamp_post(sp, to, "red", false)
        var l := get_child(get_child_count() - 1) as OmniLight3D
        if l != null:
            l.omni_range = 13.0
            l.light_energy = 1.1

## the Factor's stall: on the square inside the ring, its sign over it, the newest listings dressed on the counter
func _build_exchange() -> void:
    if _market_pos == Vector3.ZERO:
        return
    # the clearest patch of the square: furthest from every stall, bench, statue and banner already down
    var sp := _market_pos
    var room := -1.0
    var spots: Array = []
    for i in range(48):
        for rad: float in [15.0, 18.0, 27.0]:
            spots.append(_market_pos + Vector3(cos(TAU * i / 48.0), 0.0, sin(TAU * i / 48.0)) * rad)
    if _auth_on:        # at the west end of the aisle, facing down it (the east end if something stands there)
        spots = [_market_pos + Vector3(-23.0, 0.0, 0.0), _market_pos + Vector3(23.0, 0.0, 0.0),
                _market_pos + Vector3(-27.0, 0.0, 0.0), _market_pos + Vector3(27.0, 0.0, 0.0)]
    for at: Vector3 in spots:
        if _square_rect.size.x > 0.0 and not _square_rect.grow(-4.0).has_point(Vector2(at.x, at.z)):
            continue
        var near := 99.0
        for o in _objs:
            near = minf(near, Vector2((o[0] as Vector3).x - at.x, (o[0] as Vector3).z - at.z).length() - float(o[1]))
        for c in get_children():
            if c is Node3D and (c as Node3D).scene_file_path.begins_with("res://assets/"):
                var q: Vector3 = (c as Node3D).position
                near = minf(near, Vector2(q.x - at.x, q.z - at.z).length() - 1.0)
        if near > room:
            room = near
            sp = at
        if _auth_on and near > 1.6:
            sp = at
            break
    var dir := Vector3(sp.x - _market_pos.x, 0.0, sp.z - _market_pos.z).normalized()
    sp.y = height_at(sp.x, sp.z)
    var face := atan2(-dir.x, -dir.z)
    if not _spawn(PROPS, "Stall_Empty", sp, face, 1.15):
        return
    var stall := get_child(get_child_count() - 1) as Node3D
    _objs.append([sp, 2.6])
    _solid_rects.append([Vector2(sp.x, sp.z), Vector2(cos(face), -sin(face)), Vector2(sin(face), cos(face)), Vector2(1.4, 0.8)])
    var fwd := Vector3(sin(face), 0.0, cos(face))
    _dress_exchange_stall(stall, sp, face)
    var k := Townsfolk.new()
    k.role = "merchant"
    k.model = Townsfolk.body_for("merchant", "Mage.glb", 3)
    k.tint = Color(0.90, 0.72, 0.36)
    k.person_name = "Odo Ledger"
    k.town = self
    k.stay = true
    k.face_yaw = face
    k.make_notable("Odo Ledger", "the Factor")
    var kp := sp - fwd * 1.5
    k.position = Vector3(kp.x, height_at(kp.x, kp.z), kp.z)
    k.set_meta("stall_keeper", true)
    add_child(k)
    people.append(k)
    if k._tag != null:
        k._tag.no_depth_test = true          # read through the stall's posts and awning, not clipped by them
        k._tag.render_priority = 4
        k._tag.outline_render_priority = 3
    exchange_spot = sp + fwd * 2.4
    var counter := _counter_y(stall)
    var t := Timer.new()
    t.wait_time = 2.0
    t.autostart = true
    t.timeout.connect(_dress_exchange.bind(sp, face, counter))
    add_child(t)

## the Exchange reads apart from the market stalls: a blue awning, a signboard on the roof, chests and crates
func _dress_exchange_stall(stall: Node3D, sp: Vector3, face: float) -> void:
    var fwd := Vector3(sin(face), 0.0, cos(face))
    var side := Vector3(cos(face), 0.0, -sin(face))
    var blue := StandardMaterial3D.new()
    blue.albedo_color = Color(0.10, 0.22, 0.55)
    blue.cull_mode = BaseMaterial3D.CULL_DISABLED
    for mi: MeshInstance3D in stall.find_children("*", "MeshInstance3D", true, false):
        for i in mi.mesh.get_surface_count():
            var m := mi.get_active_material(i)
            if m != null and m.resource_name == "MI_Banner":
                mi.set_surface_override_material(i, blue)
    preload("res://scripts/stall_roof.gd").recolour(stall, preload("res://scripts/stall_roof.gd").EXCHANGE)
    var wood := StandardMaterial3D.new()
    wood.albedo_color = Color(0.30, 0.19, 0.10)
    var gold := StandardMaterial3D.new()
    gold.albedo_color = Color(0.80, 0.62, 0.22)
    var at := Vector3(sp.x, _top(stall) + 0.42, sp.z) + fwd * 0.3
    _box(Vector3(3.5, 0.86, 0.10), at, gold, face)
    _box(Vector3(3.34, 0.70, 0.14), at, wood, face)
    for turn: float in [0.0, PI]:
        var sign := Label3D.new()
        sign.text = "THE EXCHANGE"
        sign.font_size = 96
        sign.pixel_size = 0.0044
        sign.modulate = Color(1.0, 0.90, 0.55)
        sign.outline_size = 14
        sign.outline_modulate = Color(0.10, 0.05, 0.02)
        sign.position = at + fwd * (0.09 if turn == 0.0 else -0.09)
        sign.rotation.y = face + turn
        add_child(sign)
    var gy := float(height_at(sp.x, sp.z))
    var counter := _counter_y(stall)
    for s: float in [-1.0, 1.0]:
        var a := sp + side * (s * 1.75) + fwd * 0.35
        _spawn_raw(PROPS, "Chest_Wood", Vector3(a.x, gy, a.z), face, PROP_SCALE, true)
        var b := sp + side * (s * 1.85) - fwd * 0.65
        _spawn_raw(PROPS, "Crate_Wooden", Vector3(b.x, gy, b.z), face + 0.2 * s, PROP_SCALE, true)
        _spawn_raw(PROPS, "Crate_Wooden", Vector3(b.x, gy + 0.75, b.z), face - 0.3 * s, PROP_SCALE * 0.75)
        var c := sp + side * (s * 0.74) + fwd * 0.22
        _spawn_raw(PROPS, "Chest_Wood", Vector3(c.x, counter, c.z), face, 0.42)
    var coin := sp + fwd * 0.4
    _spawn_raw(PROPS, "Coin_Pile", Vector3(coin.x, counter, coin.z), face, 0.9)

func _dress_exchange(sp: Vector3, face: float, counter: float) -> void:
    if exchange == null:
        return
    var shown: Array = (exchange.listings as Array).slice(maxi(0, exchange.listings.size() - 6))
    var key := JSON.stringify(shown.map(func(l): return l.id))
    if key == _exchange_seen:
        return
    _exchange_seen = key
    if _exchange_goods != null:
        _exchange_goods.queue_free()
    _exchange_goods = Node3D.new()
    add_child(_exchange_goods)
    var side := Vector3(cos(face), 0.0, -sin(face))
    for i in range(shown.size()):
        var l: Dictionary = shown[i]
        var nm := "Pouch_Large"
        match String(l.kind):
            "gear":
                nm = "Shield_Wooden" if String(l.slot) == "armour" else "Sword_Bronze"
            "wear":
                nm = "Chalice"
            "potion":
                nm = "Potion_1"
            "oil":
                nm = "Bottle_1"
            "goods":
                nm = "Pot_1"
        var p := sp + side * (-0.45 + 0.18 * float(i))
        var before := get_child_count()
        _stall_item(nm, Vector3(p.x, counter - 0.02, p.z), face, 0.36)
        if get_child_count() > before:
            var g := get_child(get_child_count() - 1)
            g.reparent(_exchange_goods)

const ROW_Z := 8.0              # each row of stalls this far off the square's middle line
func _dress_square() -> void:
    if not _auth_on and not centre_of.has("market"):
        return
    var cell: Vector2i = centre_of.get("market", Vector2i(0, 0))
    var c := Hex.pos(cell.x, cell.y)
    c.y = 0.0
    if _auth_on:
        c = Vector3(_market_pos.x, 0.0, _market_pos.z)     # the middle of the big square
    _market_pos = c
    _build_well(c)
    _objs.append([c, 2.2])
    var angs: Array[float] = []
    if _auth_on:
        for i in range(12):
            angs.append(TAU * float(i) / 12.0 + 0.13)
    else:
        for n in Hex.neighbours(cell):
            var d := Hex.pos(n.x, n.y) - Hex.pos(cell.x, cell.y)
            angs.append(atan2(d.z, d.x))
    angs.sort()
    var ring_r := 22.0 if _auth_on else 13.5
    var rng := RandomNumberGenerator.new()
    rng.seed = 404
    for i in range(angs.size()):
        var a0: float = angs[i]
        var a1: float = angs[(i + 1) % angs.size()]
        if a1 <= a0:
            a1 += TAU
        var am := (a0 + a1) * 0.5
        var dir := Vector3(cos(am), 0.0, sin(am))
        var side := Vector3(-dir.z, 0.0, dir.x)
        var sp := c + dir * ring_r
        var face := atan2(-dir.x, -dir.z)        # front (+Z) toward the well
        if _auth_on:
            # Mr E 16 Dec: two facing rows with an aisle between, not a ring round an empty middle
            var south := 1.0 if i >= 6 else -1.0
            var col: float = [-17.5, -11.5, -5.5, 5.5, 11.5, 17.5][i % 6]
            sp = c + Vector3(col, 0.0, south * ROW_Z)
            face = 0.0 if south < 0.0 else PI             # front (+Z) onto the aisle
            dir = Vector3(0.0, 0.0, south)
            side = Vector3(-dir.z, 0.0, dir.x)
        var stall := "Stall_Empty" if i % 2 == 0 else "Stall_Cart_Empty"
        var made_stall := _spawn(PROPS, stall, sp, face)
        _props_made += int(made_stall)
        _stall_nodes.append(get_child(get_child_count() - 1) if made_stall else null)
        if made_stall:
            _stock_stall(_stall_nodes[_stall_nodes.size() - 1], i)
        _stalls.append([sp, face])
        _objs.append([sp, 2.6])
        var goods := ["Barrel_Apples", "FarmCrate_Apple", "FarmCrate_Carrot", "Crate_Wooden", "Barrel"]
        for k in range(2):
            var g: String = goods[rng.randi() % goods.size()]
            var off := side * (4.2 if k == 0 else -4.2) + dir * rng.randf_range(-0.6, 0.6)
            var gyaw := rng.randf_range(0.0, TAU)     # drawn either way: the other goods keep their dice
            # D91f: a good on the stall ring must not stand in front of a house door. The north
            # store's door (32.5,-69.4) opened onto a FarmCrate_Apple 2.5 m off, with a bench on the
            # other hand - a pocket every soak since D91c ended in (the five-body crush at
            # (33.4,-71.1)). Move the good along the ring, away from the door, until the step is clear.
            var gp := sp + off
            if _auth_on:
                if k == 1:
                    continue                              # one crate or barrel, at the back between two stalls
                gp = sp + Vector3(2.9, 0.0, dir.z * 1.1)
            var away := side * (1.0 if k == 0 else -1.0)
            for _try in range(3):
                if _door_near(gp, MARKET_DOOR_CLEAR) == Vector3.INF:
                    break
                var dn := _door_near(gp, MARKET_DOOR_CLEAR)
                var push := Vector3(gp.x - dn.x, 0.0, gp.z - dn.z)
                away = push.normalized() if push.length() > 0.01 else away
                gp = Vector3(dn.x, gp.y, dn.z) + away * MARKET_DOOR_CLEAR   # keep the ring's y: _spawn adds the ground
                _square_goods_moved += 1
            if _door_near(gp, MARKET_DOOR_CLEAR) != Vector3.INF:
                continue                              # nowhere clear: the stall keeps one good
            _props_made += int(_spawn(PROPS, g, gp, gyaw))
        if _auth_on:
            if i % 6 == 0 or i % 6 == 5:                  # a banner at each end of each row
                var end := Vector3(c.x + (-21.5 if i % 6 == 0 else 21.5), sp.y, sp.z)
                _props_made += int(_spawn(PROPS, "Banner_1", end, face))
        elif i % 3 == 0:
            _props_made += int(_spawn(PROPS, "Banner_1", c + dir * 8.0 + side * 1.5, face))
    # Mr E 16 Dec: benches in two places only, square to what they face - four round the well here, the rest
    # along the square's edges (_street_furniture). The old rings at odd angles read as dropped planks.
    # (not on the middle: the crier, the bard, the priest's sermon and the beggar stand within 5 m of it - a bench on
    # the crier's spot left him blocked for good. Two each side along the aisle, facing in.)
    for bx: float in [-14.0, -8.5, 8.5, 14.0]:
        _bench(c + Vector3(bx, 0.0, 0.0), Vector3(-signf(bx), 0.0, 0.0))
        _props_made += 1
    print("D91F_SQUARE goods moved off a door step: %d" % _square_goods_moved)
    _square_lamps(c)

func _stone() -> StandardMaterial3D:
    if _mat.has("_stone_tp"):
        return _mat["_stone_tp"]
    var src = _mat.get("MI_UnevenBrick")
    var m: StandardMaterial3D
    if src == null:
        m = StandardMaterial3D.new()
    else:
        m = (src as StandardMaterial3D).duplicate()
    ## world triplanar: wall blocks are SCALED unit boxes, so object-space UVs
    ## would stretch the bricks along every long segment.
    m.uv1_triplanar = true
    m.uv1_world_triplanar = true
    m.uv1_scale = Vector3(0.22, 0.22, 0.22)
    m.albedo_color = Color(0.82, 0.80, 0.76)
    _mat["_stone_tp"] = m
    return m

func _box(size: Vector3, pos: Vector3, mat: Material, yaw: float = 0.0) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    mi.material_override = mat
    mi.position = pos
    mi.rotation.y = yaw
    add_child(mi)
    return mi

func _build_well(c: Vector3) -> void:
    var g := height_at(c.x, c.z)
    var first_child := get_child_count()     # S173: everything added below is the procedural well
    _well_at = Vector3(c.x, g, c.z)
    var ring := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = 1.45
    cm.bottom_radius = 1.6
    cm.height = 1.1
    ring.mesh = cm
    ring.material_override = _stone()
    ring.position = Vector3(c.x, g + 0.55, c.z)
    add_child(ring)
    var water := MeshInstance3D.new()
    var wm := CylinderMesh.new()
    wm.top_radius = 1.15
    wm.bottom_radius = 1.15
    wm.height = 0.04
    water.mesh = wm
    var wmat := StandardMaterial3D.new()
    wmat.albedo_color = Color(0.04, 0.09, 0.11)
    wmat.roughness = 0.08
    water.material_override = wmat
    water.position = Vector3(c.x, g + 0.95, c.z)
    add_child(water)
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    wood.uv1_scale = Vector3(0.35, 0.35, 0.35)
    wood.albedo_color = Color(0.62, 0.48, 0.36)
    for sx in [-1.25, 1.25]:
        _box(Vector3(0.22, 2.9, 0.22), Vector3(c.x + sx, g + 1.45, c.z), wood)
    _box(Vector3(2.9, 0.2, 0.2), Vector3(c.x, g + 2.55, c.z), wood)
    var roof := MeshInstance3D.new()
    var pm := PrismMesh.new()
    pm.size = Vector3(3.6, 1.1, 2.6)
    roof.mesh = pm
    roof.material_override = _roof.get("red", wood)
    roof.position = Vector3(c.x, g + 3.4, c.z)
    add_child(roof)
    for i in range(first_child, get_child_count()):
        _well_parts.append(get_child(i))

func _dress_streets() -> void:
    ## Props go against the FACADE, never in the carriageway - the same
    ## mistake the Blender props() made before it took a setback.
    var rng := RandomNumberGenerator.new()
    rng.seed = 505
    for plot in plots:
        if rng.randf() > 0.33:
            continue
        var yaw: float = float(plot["yaw"])
        var fwd := Vector3(sin(yaw), 0.0, cos(yaw))        # toward the street
        var side := Vector3(-fwd.z, 0.0, fwd.x)
        var pos: Vector3 = plot["pos"] + fwd * rng.randf_range(5.0, 6.4) \
                         + side * rng.randf_range(-3.4, 3.4)
        if plot.has("shop") or plot.has("landmark") or not is_clear(pos, 0.7, true):
            continue
        var nm: String = STREET_PROPS[rng.randi() % STREET_PROPS.size()]
        _props_made += int(_spawn(PROPS, nm, pos, rng.randf_range(0.0, TAU)))
        _objs.append([pos, 0.7])

func _scatter_nature() -> void:
    ## Only on cells with no road, no square and no plot, so nothing grows
    ## through a house or a street.
    var taken := {}
    for plot in plots:
        taken[plot["cell"]] = true
    var rng := RandomNumberGenerator.new()
    rng.seed = 606
    for cell in district_of:
        if road_cells.has(cell) or square.has(cell) or taken.has(cell):
            continue
        if rng.randf() > 0.45:
            continue
        var c := Hex.pos(cell.x, cell.y)
        for i in range(rng.randi_range(1, 3)):
            var a := rng.randf_range(0.0, TAU)
            var r := rng.randf_range(0.0, 5.0)
            var tp := c + Vector3(cos(a) * r, 0.0, sin(a) * r)
            if river_dist(tp.x, tp.z) < RIVER_W + 2.0:
                continue
            var lane_end := Hex.pos(Hex.COLS - 2, int(Hex.ROWS / 2))
            if absf(tp.z - lane_end.z) < 9.0 and absf(tp.x) > absf(lane_end.x) - 8.0:
                continue        # keep the gate lanes clear
            var is_tree := rng.randf() < 0.65
            if not is_clear(tp, 1.6 if is_tree else 0.8):
                _rejected += 1
                continue
            _objs.append([tp, 1.6 if is_tree else 0.8])
            var pool: Array = TREES if is_tree else BUSHES
            var nm: String = String(pool[rng.randi() % pool.size()])
            _nature_made += int(_spawn(NATURE, nm,
                c + Vector3(cos(a) * r, 0.0, sin(a) * r),
                rng.randf_range(0.0, TAU),
                rng.randf_range(0.9, 1.9) if is_tree else rng.randf_range(0.7, 1.1)))

## D27: the grass islands between the radial roads read as bare lawns from the
## stream camera. Fill them with tended greenery - flower beds, bushes and the
## odd tree - so no angle lands on featureless grass. Grass cells only (no road,
## square or plot); gate lanes and the river kept clear; trees/bushes register as
## nav solids so walkers route round them and _townwalk stays at 0 in_solid.
func _dress_greens() -> void:
    var taken := {}
    for plot in plots:
        taken[plot["cell"]] = true
    var rng := RandomNumberGenerator.new()
    rng.seed = 909
    var flowers := ["Flower_3_Group", "Flower_4_Group"]
    # SV-176 e2: collect flower transforms per type and lay them as one
    # MultiMesh per type after the main loop; each flower was a separate
    # draw call before (Flower_3_Group ~196 + Flower_4_Group ~215 = ~411
    # instances, ~409 draw calls recoverable per SV-175 attribution).
    # Flowers DO NOT register a collision/navmesh footprint - _solid_of
    # early-returns on box.size.y * sc < 0.35 when the mesh isn't a Bush,
    # so moving them off the scene tree into a MultiMesh does not touch
    # physics or navigation. Trees and bushes stay as individual Node3Ds
    # so their _solid_of footprints keep carving the navmesh.
    var flower_xf: Dictionary = {}
    for fk in flowers:
        flower_xf[fk] = ([] as Array[Transform3D])
    var lane_end := Hex.pos(Hex.COLS - 2, int(Hex.ROWS / 2))
    var greened := 0
    for cell in district_of:
        if road_cells.has(cell) or square.has(cell) or taken.has(cell):
            continue
        var c := Hex.pos(cell.x, cell.y)
        if river_dist(c.x, c.z) < RIVER_W + 2.0:
            continue
        var n := rng.randi_range(3, 5)
        for i in range(n):
            var a := rng.randf_range(0.0, TAU)
            var r := rng.randf_range(0.8, 5.0)
            var tp := c + Vector3(cos(a) * r, 0.0, sin(a) * r)
            if absf(tp.z - lane_end.z) < 9.0 and absf(tp.x) > absf(lane_end.x) - 8.0:
                continue        # keep the gate lanes clear
            if river_dist(tp.x, tp.z) < RIVER_W + 2.0:
                continue
            var roll := rng.randf()
            var is_tree := roll < 0.16
            var rad := 1.6 if is_tree else 0.65
            if not is_clear(tp, rad):
                continue
            var nm: String
            if is_tree:
                nm = String(TREES[rng.randi() % TREES.size()])
            elif roll < 0.55:
                nm = String(BUSHES[rng.randi() % BUSHES.size()])
            else:
                nm = flowers[rng.randi() % flowers.size()]
            var sc := rng.randf_range(0.95, 1.75) if is_tree else rng.randf_range(0.6, 1.0)
            var yaw := rng.randf_range(0.0, TAU)
            if nm.begins_with("Flower_"):
                # SV-176 e2: batched below as a MultiMesh instead of
                # spawning one Node3D per flower (same yaw/scale ranges
                # the old _spawn path used; height_at matches the lift
                # _spawn applied inside the instantiated node).
                var g := height_at(tp.x, tp.z)
                var b := Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc, sc))
                (flower_xf[nm] as Array[Transform3D]).append(
                    Transform3D(b, Vector3(tp.x, g, tp.z)))
                _nature_made += 1
                greened += 1
                # flower beds are walked over - no _objs entry, matching
                # the pre-SV-176 branch (that only appended for trees/Bush*).
                continue
            if bool(_spawn(NATURE, nm, tp, yaw, sc)):
                _nature_made += 1
                greened += 1
                # trees and bushes block the navmesh; flower beds are walked over
                if is_tree or nm.begins_with("Bush"):
                    _objs.append([tp, rad])
    # SV-176 e2: one MultiMeshInstance3D per flower type (~411 instances
    # -> 2 draw calls, ~409 recoverable). cast_shadow OFF + 260 m
    # visibility range mirror _meadow() so camera cost stays bounded.
    var mm_total := 0
    for fk in flowers:
        var xs: Array[Transform3D] = flower_xf[fk]
        if xs.is_empty():
            continue
        var mesh := _mesh_of(NATURE + String(fk) + ".gltf")
        if mesh == null:
            continue
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = mesh
        mm.instance_count = xs.size()
        for i in range(xs.size()):
            mm.set_instance_transform(i, xs[i])
        var mmi := MultiMeshInstance3D.new()
        mmi.multimesh = mm
        mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mmi.visibility_range_end = 260.0
        add_child(mmi)
        mm_total += xs.size()
    print("D27_GREENS placed %d flora on the grass islands (SV-176 e2: %d flowers on 2 MMs)" % [greened, mm_total])

## The spine is carried out to the wall later, so nothing may stand on that
## line - a house had been built right across the inside of the west gate.
func _clear_gate_lanes() -> void:
    if _auth_on:
        return
    var mid_row := int(Hex.ROWS / 2)
    var kept := []
    for plot in plots:
        var pp: Vector3 = plot["pos"]
        var lane := false
        for side in [-1.0, 1.0]:
            var end := Hex.pos(1 if side < 0.0 else Hex.COLS - 2, mid_row)
            if absf(pp.z - end.z) < 12.0 and pp.x * float(side) > absf(end.x) - 6.0:
                lane = true
        if _north_from != Vector3.ZERO and not plot.has("landmark") \
                and _seg_dist(pp, _north_from, _scar) < 9.0 + _plot_r(plot) * 0.6:
            lane = true
        if not lane:
            kept.append(plot)
    plots = kept

## Mr E 14 Dec: the roads were flat PlaneMesh quads laid at the ground height of their
## MIDPOINT, so on any slope the dirt showed through half of each one ("half dirt, half
## road"). A road quad is now a grid whose every vertex follows the terrain. The node sits
## at (c.x, 0, c.z) and turns by yaw; vertex y is absolute.
func _road_quad_mesh(c: Vector3, yaw: float, w: float, l: float, lift: float) -> ArrayMesh:
    var nx := maxi(2, int(ceil(w / 1.5)))
    var nz := maxi(1, int(ceil(l / 1.5)))
    var cy := cos(yaw)
    var sy := sin(yaw)
    var verts := PackedVector3Array()
    var norms := PackedVector3Array()
    var uvs := PackedVector2Array()
    for iz in range(nz + 1):
        var lz := (float(iz) / float(nz) - 0.5) * l
        for ix in range(nx + 1):
            var lx := (float(ix) / float(nx) - 0.5) * w
            var wx := c.x + lx * cy + lz * sy
            var wz := c.z - lx * sy + lz * cy
            var hh := float(height_at(wx, wz))
            var slope := absf(float(height_at(wx + 1.0, wz)) - hh) + absf(float(height_at(wx, wz + 1.0)) - hh)
            verts.append(Vector3(lx, hh + lift + slope * 0.25, lz))
            norms.append(Vector3.UP)
            uvs.append(Vector2(wx, wz) * 0.25)
    var idx := PackedInt32Array()
    var row := nx + 1
    for iz in range(nz):
        for ix in range(nx):
            var i00 := iz * row + ix
            var i10 := i00 + 1
            var i01 := i00 + row
            var i11 := i01 + 1
            idx.append_array([i00, i10, i01, i10, i11, i01])
    var arr := []
    arr.resize(Mesh.ARRAY_MAX)
    arr[Mesh.ARRAY_VERTEX] = verts
    arr[Mesh.ARRAY_NORMAL] = norms
    arr[Mesh.ARRAY_TEX_UV] = uvs
    arr[Mesh.ARRAY_INDEX] = idx
    var m := ArrayMesh.new()
    m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
    return m

## A road as ONE strip that follows the ground at every vertex. Separate flat
## quads left steps and gaps as soon as the road met the rising hills.
func _road_strip(pts_in: Array[Vector3], w: float, dirt := false, reg := true) -> void:
    if pts_in.size() < 2:
        return
    ## resample every 2 m: a long segment between two waypoints otherwise
    ## spans a hill as a straight line and disappears under the ground
    var pts: Array[Vector3] = [pts_in[0]]
    for i in range(1, pts_in.size()):
        var a: Vector3 = pts_in[i - 1]
        var b: Vector3 = pts_in[i]
        var n := maxi(1, int(ceil(Vector2(b.x - a.x, b.z - a.z).length() / 2.0)))
        for k in range(1, n + 1):
            pts.append(a.lerp(b, float(k) / float(n)))
    var verts := PackedVector3Array()
    var norms := PackedVector3Array()
    var idx := PackedInt32Array()
    for i in range(pts.size()):
        var a := pts[maxi(i - 1, 0)]
        var b := pts[mini(i + 1, pts.size() - 1)]
        var t := (b - a)
        t.y = 0.0
        t = t.normalized()
        var side := Vector3(-t.z, 0.0, t.x) * (w * 0.5)
        for sgn in [-1.0, 1.0]:
            var v: Vector3 = pts[i] + side * float(sgn)
            # lift more where the ground is steep, or the slope pokes through
            # between the 2 m samples
            var hh := height_at(v.x, v.z)
            var slope := absf(height_at(v.x + 1.0, v.z) - hh) + absf(height_at(v.x, v.z + 1.0) - hh)
            # round five: dirt lies UNDER cobble (road quads 0.07, cobble strips 0.08), or every track
            # that met a street was painted across it
            v.y = hh + (0.045 + slope * 0.2 if dirt else 0.08 + slope * 0.35)
            verts.append(v)
            norms.append(Vector3.UP)
    for i in range(pts.size() - 1):
        var a := i * 2
        idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
    var arr := []
    arr.resize(Mesh.ARRAY_MAX)
    arr[Mesh.ARRAY_VERTEX] = verts
    arr[Mesh.ARRAY_NORMAL] = norms
    arr[Mesh.ARRAY_INDEX] = idx
    var m := ArrayMesh.new()
    m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
    if reg:
        for i in range(pts.size() - 1):
            _road_segs.append([pts[i], pts[i + 1], w * 0.5])
    var mi := MeshInstance3D.new()
    mi.mesh = m
    var mkey := "_path_strip" if dirt else "_road_strip"
    if not _mat.has(mkey):
        var rm: StandardMaterial3D = (_mat.get("MI_Dirt" if dirt else "MI_Cobble") as StandardMaterial3D).duplicate()
        rm.cull_mode = BaseMaterial3D.CULL_DISABLED
        if dirt:
            rm.albedo_color = Color(0.78, 0.66, 0.52)
        _mat[mkey] = rm
    mi.material_override = _mat[mkey]
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mi.visibility_range_end = 240.0
    add_child(mi)
    if not dirt:
        road_parts.append(mi)

## ---------------------------------------------------------------- town wall
## An ellipse fitted OUTSIDE every plot, broken where a road reaches it (a
## gate, flanked by towers, with a road running on into the country) and
## where the river cuts it (the water is the defence there).
const WALL_H := 5.0
const WALL_T := 1.6
func _build_wall() -> void:
    var ax0 := Hex.COLS * Hex.COL_W * 0.5
    var az0 := Hex.ROWS * Hex.ROW_H * 0.5
    var m := 0.0
    for plot in plots:
        var pp: Vector3 = plot["pos"]
        m = maxf(m, sqrt(pow(pp.x / ax0, 2.0) + pow(pp.z / az0, 2.0)))
    var ax := ax0 * m + 13.0
    var az := az0 * m + 13.0
    if _auth_on:
        ax = float((_auth["wall"] as Dictionary)["ax"])
        az = float((_auth["wall"] as Dictionary)["az"])
    # every point a road actually runs through
    var road_pts: Array[Vector3] = []
    for cell in road_cells:
        road_pts.append(Hex.pos(cell.x, cell.y))
    var zz := 60.0
    while zz < _bridge_z:
        road_pts.append(Vector3(0.0, 0.0, zz))
        zz += 3.0
    if _north_from != Vector3.ZERO:
        var nl: Array[Vector3] = []
        var k2 := 0.0
        var L2 := _north_from.distance_to(_scar)
        while k2 <= L2:
            var q := _north_from.lerp(_scar, k2 / L2)
            road_pts.append(q)
            k2 += 3.0
    ## The spine stopped short of the wall, so no road ever reached it and
    ## there were no gates. Carry both ends of the spine out to the wall.
    var mid_row := int(Hex.ROWS / 2)
    var road = _mat.get("MI_Cobble")
    for side in [-1.0, 1.0]:
        var end := Hex.pos(1 if side < 0.0 else Hex.COLS - 2, mid_row)
        if _auth_on:
            end = Vector3(ax * float(side), 0.0, -4.0)
        var x := absf(end.x) - 4.0
        var lane: Array[Vector3] = []
        while x < ax + 2.0:
            var rp := Vector3(x * float(side), 0.0, end.z)
            road_pts.append(rp)
            lane.append(rp)
            x += 3.0
        _road_strip(lane, 7.5)
    # sample the ellipse at ~3 m spacing
    var n := int((PI * (3.0 * (ax + az) - sqrt((3.0 * ax + az) * (ax + 3.0 * az)))) / 3.0)
    var pts: Array[Vector3] = []
    var kind: Array[int] = []     # 0 wall, 1 road gap, 2 river gap
    var _sx_pts: Array[Vector3] = []
    if _auth_on:
        # v3: a rounded rectangle (superellipse) so the corners hold houses; resampled to equal arc length
        var nn := float((_auth["wall"] as Dictionary).get("n", 4.0))
        var dense: Array[Vector3] = []
        var tot := 0.0
        for i in range(3600):
            var tt := TAU * float(i) / 3600.0
            var cc := cos(tt)
            var ss := sin(tt)
            dense.append(Vector3(ax * signf(cc) * pow(absf(cc), 2.0 / nn), 0.0, az * signf(ss) * pow(absf(ss), 2.0 / nn)))
        for i in range(dense.size()):
            tot += dense[i].distance_to(dense[(i + 1) % dense.size()])
        n = int(tot / 3.0)
        var acc := 0.0
        var di := 0
        for k in range(n):
            var target := tot * float(k) / float(n)
            while di < dense.size() - 1 and acc + dense[di].distance_to(dense[di + 1]) < target:
                acc += dense[di].distance_to(dense[di + 1])
                di += 1
            _sx_pts.append(dense[di])
    for i in range(n):
        var t := TAU * float(i) / float(n)
        var p := Vector3(ax * cos(t), 0.0, az * sin(t))
        if _auth_on:
            p = _sx_pts[i]
        var k := 0
        if river_dist(p.x, p.z) < RIVER_W + RIVER_BANK + 1.0:
            k = 2
        else:
            for rp in road_pts:
                if Vector2(rp.x - p.x, rp.z - p.z).length() < 9.0:
                    k = 1
                    break
        if k == 0:
            for sg: Array in _road_segs:
                if Vector2(p.x, p.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(sg[0].x, sg[0].z), Vector2(sg[1].x, sg[1].z))) < 1.6:
                    k = 2
                    break
        pts.append(p)
        kind.append(k)
    for i in range(n):
        if kind[i] == 0:
            var tg := Vector3(-ax * sin(TAU * float(i) / float(n)), 0.0, az * cos(TAU * float(i) / float(n))).normalized()
            if _auth_on:
                tg = (pts[(i + 1) % n] - pts[(i - 1 + n) % n]).normalized()
            _wall_solid.append([pts[i], tg])
    var stone := _stone()
    var blocks := MultiMesh.new()
    blocks.transform_format = MultiMesh.TRANSFORM_3D
    blocks.mesh = BoxMesh.new()
    var merl := MultiMesh.new()
    merl.transform_format = MultiMesh.TRANSFORM_3D
    merl.mesh = BoxMesh.new()
    var bx: Array[Transform3D] = []
    var mx: Array[Transform3D] = []
    for i in range(n):
        var j := (i + 1) % n
        if kind[i] != 0 or kind[j] != 0:
            continue
        var a := pts[i]
        var b := pts[j]
        var ha := height_at(a.x, a.z)
        var hb := height_at(b.x, b.z)
        var d := b - a
        var L := d.length() + 0.25
        var yaw := atan2(-d.z, d.x)
        var lo := minf(ha, hb) - 1.0
        var hi := maxf(ha, hb) + WALL_H
        var mid := (a + b) * 0.5
        var basis := Basis(Vector3.UP, yaw)
        bx.append(Transform3D(basis.scaled_local(Vector3(L, hi - lo, WALL_T)),
                              Vector3(mid.x, (lo + hi) * 0.5, mid.z)))
        var tng := d.normalized()
        for f in [-0.25, 0.25]:
            var mp := mid + tng * (L * float(f))
            mx.append(Transform3D(basis.scaled_local(Vector3(0.85, 0.9, WALL_T * 0.9)),
                                  Vector3(mp.x, hi + 0.45, mp.z)))
    blocks.instance_count = bx.size()
    for i in range(bx.size()):
        blocks.set_instance_transform(i, bx[i])
    merl.instance_count = mx.size()
    for i in range(mx.size()):
        merl.set_instance_transform(i, mx[i])
    for mm in [blocks, merl]:
        var mmi := MultiMeshInstance3D.new()
        mmi.multimesh = mm
        mmi.material_override = stone
        add_child(mmi)
        wall_parts.append(mmi)
        if mm == blocks:
            _wall_blocks_mmi = mmi        # S200: kept for the tier swap
        else:
            _wall_merl_mmi = mmi
    _wall_bx = bx
    _wall_stone = stone
    # towers: at both ends of every gap, plus every ~45 m along the wall
    var gates: Array = []
    var since := 0
    for i in range(n):
        var j := (i + 1) % n
        if kind[i] == 0 and kind[j] != 0:
            # a gap opens after i: find where it closes
            var e := j
            while kind[e] != 0 and e != i:
                e = (e + 1) % n
            var gap_kind := kind[j]
            _tower(pts[i], gap_kind == 1)
            _tower(pts[e], gap_kind == 1)
            if gap_kind == 1:
                gates.append(_gatehouse(pts[i], pts[e]))
            since = 0
        elif kind[i] == 0:
            since += 1
            if since >= 15:
                _tower(pts[i], false)
                since = 0
    _wall_info = {"ax": snappedf(ax, 0.1), "az": snappedf(az, 0.1), "segments": bx.size(),
                  "gates": gates}

func _tower(p: Vector3, gate: bool) -> void:
    var g := height_at(p.x, p.z)
    if gate:
        # S313: load gatetower art mesh (origin at ground, buries 1.0 m)
        var gpath := "res://assets/buildings/town_gatetower_t1.glb"
        if ResourceLoader.exists(gpath):
            var nd: Node3D = (load(gpath) as PackedScene).instantiate()
            nd.position = Vector3(p.x, g, p.z)
            add_child(nd)
            add_solid(p, 0.0, Vector2(2.7, 2.7))
            _gate_tower_nodes.append({"pos": Vector3(p.x, g, p.z), "node": nd})
            return
    # non-gate towers (or gate with missing GLB): procedural cylinder + cone
    add_solid(p, 0.0, Vector2(2.3, 2.3) if gate else Vector2(1.9, 1.9))
    var h := WALL_H + (5.0 if gate else 2.6)
    var t := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = 2.5 if gate else 2.1
    cm.bottom_radius = cm.top_radius + 0.25
    cm.height = h + 1.0
    t.mesh = cm
    t.material_override = _stone()
    t.position = Vector3(p.x, g - 1.0 + (h + 1.0) * 0.5, p.z)
    add_child(t)
    wall_parts.append(t)
    var r := MeshInstance3D.new()
    var rm := CylinderMesh.new()
    rm.top_radius = 0.05
    rm.bottom_radius = cm.top_radius + 0.6
    rm.height = 3.6 if gate else 3.0
    rm.radial_segments = 12
    r.mesh = rm
    r.material_override = _roof.get("red", _stone())
    r.position = Vector3(p.x, g + h + rm.height * 0.5, p.z)
    add_child(r)

## Arch over the gap, and the road carried on outward into the country.
func _gatehouse(a: Vector3, b: Vector3) -> Vector3:
    var mid := (a + b) * 0.5
    var d := b - a
    var w := d.length()
    var g := maxf(height_at(a.x, a.z), height_at(b.x, b.z))
    var _yaw := atan2(-d.z, d.x)
    # S313: load gatespan art mesh instead of procedural box
    var span_path := "res://assets/buildings/town_gatespan_t1.glb"
    if ResourceLoader.exists(span_path):
        var nd: Node3D = (load(span_path) as PackedScene).instantiate()
        nd.position = Vector3(mid.x, g, mid.z)
        nd.rotation.y = _yaw
        var xs := (w - 5.0) / 16.0
        nd.scale.x = xs
        add_child(nd)
        _gate_span_nodes.append({"pos": Vector3(mid.x, g, mid.z), "yaw": _yaw, "xscale": xs, "node": nd})
    elif w < 26.0:
        wall_parts.append(_box(Vector3(w, 2.6, WALL_T + 0.6), Vector3(mid.x, g + WALL_H + 1.6, mid.z),
             _stone(), _yaw))
    var out := Vector3(mid.x, 0.0, mid.z).normalized()
    if absf(out.z) > 0.9 and out.z > 0.0:
        return Vector3(snappedf(mid.x, 0.1), 0.0, snappedf(mid.z, 0.1))   # bridge road already runs south
    if _scar != Vector3.ZERO and out.dot(Vector3(_scar.x, 0, _scar.z).normalized()) > 0.8:
        return Vector3(snappedf(mid.x, 0.1), 0.0, snappedf(mid.z, 0.1))   # the Delvers' Road, laid by _build_scar
    var lane: Array[Vector3] = []
    var s0 := -3.0
    while s0 <= 90.0:
        lane.append(mid + out * s0)
        s0 += 3.0
    _road_strip(lane, 7.0)
    return Vector3(snappedf(mid.x, 0.1), 0.0, snappedf(mid.z, 0.1))

## S313: swap gate tower and span meshes to match decorative tier.
## Art: town_gatetower_t{1,2,3}.glb (towers) + town_gatespan_t{1,2,3}.glb (spans).
## Called from growth.gd show_level() alongside building tier swaps.
func swap_gate_tier(new_tier: int) -> void:
    if new_tier < 1 or new_tier == _gate_tier:
        return
    _gate_tier = new_tier
    var bld := "res://assets/buildings/"
    for info in _gate_tower_nodes:
        var path := bld + "town_gatetower_t%d.glb" % new_tier
        if not ResourceLoader.exists(path):
            continue
        var old: Node3D = info["node"]
        if not is_instance_valid(old):
            continue
        var nd: Node3D = (load(path) as PackedScene).instantiate()
        nd.position = info["pos"]
        add_child(nd)
        old.queue_free()
        info["node"] = nd
    for info in _gate_span_nodes:
        var path := bld + "town_gatespan_t%d.glb" % new_tier
        if not ResourceLoader.exists(path):
            continue
        var old: Node3D = info["node"]
        if not is_instance_valid(old):
            continue
        var nd: Node3D = (load(path) as PackedScene).instantiate()
        nd.position = info["pos"]
        nd.rotation.y = info["yaw"]
        nd.scale.x = info["xscale"]
        add_child(nd)
        old.queue_free()
        info["node"] = nd

## S314: swap smithy yard art mesh when decorative tier changes.
## Called from growth.gd show_level() alongside building/gate tier swaps.
func swap_smithy_tier(new_tier: int) -> void:
    if new_tier < 1 or new_tier == _smithy_tier:
        return
    _smithy_tier = new_tier
    var path := "res://assets/buildings/town_smithy_t%d.glb" % new_tier
    if not ResourceLoader.exists(path):
        return
    if _smithy_node != null and is_instance_valid(_smithy_node):
        _smithy_node.queue_free()
    var nd: Node3D = (load(path) as PackedScene).instantiate()
    nd.position = _smithy_pos
    nd.rotation.y = _smithy_yaw
    add_child(nd)
    _smithy_node = nd

## ---------------------------------------------------------------- footprints
## Houses were spaced 4.6 m apart along a frontage when they are 8-12 m wide,
## so pairs stood inside each other. Measure each shape ONCE from its mesh,
## space frontages by real width, then drop any plot whose footprint overlaps
## one already kept (frontages win over back ranks).
func _measure_houses() -> void:
    for k in HOUSES:
        var hpath: String = String(HOUSES[k]["path"])
        if not ResourceLoader.exists(hpath):
            continue
        var n: Node3D = (load(hpath) as PackedScene).instantiate()
        add_child(n)
        _align_doors(n)
        var box := AABB()
        var first := true
        var st: Array = [n]
        while not st.is_empty():
            var c: Node = st.pop_back()
            if c is MeshInstance3D:
                var mi: MeshInstance3D = c
                var ab: AABB = mi.global_transform * mi.get_aabb()
                box = ab if first else box.merge(ab)
                first = false
            for g in c.get_children():
                st.append(g)
        # the street-most door: MegaKit doors arrive as nodes named Door_*
        var best := Vector3(0, 0, box.end.z)
        var found := false
        var st2: Array = [n]
        while not st2.is_empty():
            var c2: Node = st2.pop_back()
            if c2 is Node3D and String(c2.name).begins_with("Door_"):
                var dp: Vector3 = (c2 as Node3D).global_position
                # Mr E 15 Dec: the node's origin sits at the door's edge (whole-metre grid), up to 0.5 m beside the
                # door itself. Aim at the middle of the door's own meshes instead.
                var dbox := AABB()
                var dfirst := true
                var dst: Array = [c2]
                while not dst.is_empty():
                    var dn: Node = dst.pop_back()
                    if dn is MeshInstance3D:
                        var dab: AABB = (dn as MeshInstance3D).global_transform * (dn as MeshInstance3D).get_aabb()
                        dbox = dab if dfirst else dbox.merge(dab)
                        dfirst = false
                    for dg in dn.get_children():
                        dst.append(dg)
                if not dfirst:
                    var dcen := dbox.get_center()
                    dp = Vector3(dcen.x, dp.y, dcen.z)
                if not found or dp.z > best.z:
                    best = dp
                    found = true
            for g2 in c2.get_children():
                st2.append(g2)
        _house_door[k] = best
        remove_child(n)
        n.free()
        var cen := box.get_center()
        _house_box[k] = [Vector2(box.size.x * 0.5, box.size.z * 0.5), Vector2(cen.x, cen.z), box.end.y]   # [2]: roof top (camera pull-in)

func _rect(plot: Dictionary) -> Array:
    var sh: String = String(plot.get("shape", "a"))
    var he := Vector2(5.0, 5.0)
    var off := Vector2.ZERO
    if _house_box.has(sh):
        he = (_house_box[sh][0] as Vector2) * 1.10 + Vector2(0.4, 0.4)   # scale jitter + eaves
        off = _house_box[sh][1]
        if plot.has("landmark"):
            he += Vector2(4.5, 4.5)      # a landmark keeps its ground: a forecourt, not a crush
    var yaw: float = float(plot["yaw"])
    var ax := Vector2(cos(yaw), -sin(yaw))      # local +X in world xz
    var az := Vector2(sin(yaw), cos(yaw))       # local +Z in world xz
    var pp: Vector3 = plot["pos"]
    var c := Vector2(pp.x, pp.z) + ax * off.x + az * off.y
    return [c, ax, az, he]

func _rects_overlap(a: Array, b: Array) -> bool:
    var ca: Vector2 = a[0]
    var cb: Vector2 = b[0]
    var axes: Array[Vector2] = [a[1], a[2], b[1], b[2]]
    for ax in axes:
        var ra: float = absf((a[1] as Vector2).dot(ax)) * (a[3] as Vector2).x + absf((a[2] as Vector2).dot(ax)) * (a[3] as Vector2).y
        var rb: float = absf((b[1] as Vector2).dot(ax)) * (b[3] as Vector2).x + absf((b[2] as Vector2).dot(ax)) * (b[3] as Vector2).y
        if absf((cb - ca).dot(ax)) > ra + rb:
            return false
    return true

func _resolve_overlaps() -> void:
    if _auth_on:
        return
    var order: Array = []
    for plot in plots:
        if plot.has("landmark"):
            order.append(plot)
    for plot in plots:
        if not plot.has("back") and not plot.has("landmark"):
            order.append(plot)
    for plot in plots:
        if plot.has("back"):
            order.append(plot)
    var kept: Array = []
    var rects: Array = []
    var dropped := 0
    # HD: a terrace runs ALONG its street and a back rank sits behind it, but
    # the hex streets zig-zag, so either could land on ANOTHER street - houses
    # standing in the road. Test every house footprint against the paving.
    _road_segs.clear()
    _collect_road_segs()
    for plot in order:
        var r := _rect(plot)
        var hit := false
        if not plot.has("landmark") and _rect_on_road(r):
            dropped += 1
            _road_dropped += 1
            continue
        for o in rects:
            if _rects_overlap(r, o):
                hit = true
                break
        if hit:
            dropped += 1
            continue
        kept.append(plot)
        rects.append(r)
    plots = kept
    _overlap_dropped = dropped
    _road_segs.clear()      # rebuilt for real once the gate lanes are cut

var _road_dropped := 0

## audit: 16 of the 141 authored houses were deleted for reaching a road by a metre or so, leaving bare lots.
## Step such a house back instead: the shortest move (up to 3.5 m) that clears the road and its neighbours.
func _nudge_off_road(pl: Dictionary) -> bool:
    var p0: Vector3 = pl["pos"]
    var others: Array = []
    for o in plots:
        if o != pl and (o["pos"] as Vector3).distance_to(p0) < 25.0:
            var ro := _rect(o)
            ro[3] = (ro[3] as Vector2) - Vector2(0.6, 0.6)      # eaves may touch; walls may not
            others.append(ro)
    for step in range(1, 8):
        for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
            var move := dir * (0.5 * step)
            pl["pos"] = p0 + move
            var r := _rect(pl)
            if _rect_on_road(r):
                continue
            var mine := [r[0], r[1], r[2], (r[3] as Vector2) - Vector2(0.6, 0.6)]
            if others.any(func(o): return _rects_overlap(mine, o)):
                continue
            for k in ["door", "door_in"]:
                if pl.has(k):
                    pl[k] = (pl[k] as Vector3) + move
            if is_instance_valid(pl.get("node")):
                (pl["node"] as Node3D).position += move
            return true
    pl["pos"] = p0
    return false

## D25: final sweep after ALL roads (gate lanes, scar, south, valley) are laid.
## Any already-built house whose footprint now sits on a road is removed, exactly
## as _resolve_overlaps drops on-road plots before build. Landmarks/shops/towers
## are placed deliberately and are never swept. Runs before growth + nav + people,
## so nothing references a dropped plot.
func _final_road_sweep() -> void:
    var kept: Array = []
    var dropped := 0
    for pl in plots:
        if pl.has("landmark") or pl.has("shop") or pl.has("tower") or not pl.has("node"):
            kept.append(pl)
            continue
        if _rect_on_road(_rect(pl)):
            var h = pl["node"]
            if is_instance_valid(h):
                (h as Node3D).queue_free()
            pl.erase("node")
            for _dn in pl.get("dress", []):
                if is_instance_valid(_dn):
                    (_dn as Node).queue_free()
            pl.erase("dress")
            dropped += 1
        else:
            kept.append(pl)
    plots = kept
    _road_dropped += dropped
    print("D25_SWEEP dropped %d on-road houses after valley/south roads (road_dropped total %d)" % [dropped, _road_dropped])

## any part of a footprint (5x5 samples over the rect) on or within 0.4 m of a road
func _rect_on_road(r: Array) -> bool:
    var c: Vector2 = r[0]
    var ax: Vector2 = r[1]
    var az: Vector2 = r[2]
    var he: Vector2 = r[3]
    for i in range(5):
        for j in range(5):
            var q := c + ax * he.x * (float(i) / 2.0 - 1.0) + az * he.y * (float(j) / 2.0 - 1.0)
            if road_dist(Vector3(q.x, 0.0, q.y)) < 0.4:
                return true
    return false

## ---------------------------------------------------------------- landmarks
func _depth_of(shape: String) -> float:
    if _house_box.has(shape):
        return (_house_box[shape][0] as Vector2).y * 2.0
    return float((HOUSES.get(shape, {"depth": 10.0}) as Dictionary)["depth"])

func _width_of(shape: String) -> float:
    if _house_box.has(shape):
        return (_house_box[shape][0] as Vector2).x * 2.0
    return 10.0

## The landmark stands BESIDE its district's centre hex (the centre itself is
## where the branch road ends), facade to that road. Planted before any house
## so nothing else can take its ground.
func _plant_landmarks() -> void:
    if _auth_on:
        return
    for id in LANDMARKS:
        if not centre_of.has(id):
            continue
        var c: Vector2i = centre_of[id]
        var cp := Hex.pos(c.x, c.y)
        var keys: Array = LANDMARKS[id]
        var used := 0
        var nbs: Array = Hex.neighbours(c)
        # neighbours furthest from the town centre first: landmarks face inward
        nbs.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
            return Hex.pos(a.x, a.y).length() > Hex.pos(b.x, b.y).length())
        for nb in nbs:
            if used >= keys.size():
                break
            var nbv: Vector2i = nb
            if road_cells.has(nbv) or square.has(nbv) or not district_of.has(nbv):
                continue
            var key: String = keys[used]
            var np := Hex.pos(nbv.x, nbv.y)
            var dir := (cp - np)
            dir.y = 0.0
            dir = dir.normalized()
            var pos := cp - dir * (SETBACK + _depth_of(key) * 0.5)
            if river_dist(pos.x, pos.z) < RIVER_W + RIVER_BANK + _depth_of(key) * 0.5:
                continue
            plots.append({"cell": nbv, "pos": pos, "yaw": atan2(dir.x, dir.z),
                          "district": id, "shape": key, "landmark": key})
            landmarks[key] = [pos, dir]
            used += 1

## Lights, inscriptions, yards and moving parts that make each landmark read
## as what it is.
func _dress_landmarks() -> void:
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    wood.uv1_scale = Vector3(0.35, 0.35, 0.35)
    wood.albedo_color = Color(0.62, 0.48, 0.36)
    for plot in plots:
        if not plot.has("landmark"):
            continue
        var key: String = plot["landmark"]
        var p: Vector3 = plot["pos"]
        var f := _fwd(plot)
        var side := Vector3(-f.z, 0.0, f.x)
        var yaw := atan2(f.x, f.z)
        var g := height_at(p.x, p.z)
        var front := p + f * (_depth_of(key) * 0.5)
        _objs.append([p, maxf(_depth_of(key), _width_of(key)) * 0.55])
        var lv: String = String(livery_of.get(plot["district"], "red"))
        # standing banners (Fantasy Props MegaKit) flank every landmark's front
        if key != "lm_windmill":
            for sgn in [-1.0, 1.0]:
                # as far out as the forecourt allows, but never on the road
                for out in [1.6, 0.9, 0.5]:
                    var bp: Vector3 = front + f * float(out) + side * (float(sgn) * (_width_of(key) * 0.5 - 0.6))
                    if road_dist(bp) > 0.8:
                        _yard("Banner_1" if sgn < 0.0 else "Banner_2", bp, side, f, 0.0, 0.0)
                        break
        match key:
            "lm_hall":
                _hall_node = plot.get("node", null)
                var hc0 := get_child_count()
                # the inscription over the Chief's Hall, word for word from canon
                var ins := Label3D.new()
                ins.text = "MEASURE THE GRAIN. COUNT THE FLASKS. KEEP THE DOOR."
                ins.font_size = 56
                ins.pixel_size = 0.0062
                ins.modulate = Color(0.92, 0.86, 0.66)
                ins.outline_size = 14
                ins.outline_modulate = Color(0.12, 0.08, 0.04)
                # Mr E 16 Dec: above the wall banners (their tops are at 5.5), on a board of its own so the
                # beams and shutters behind do not break up the words
                var ip := front + f * 0.55
                ins.position = Vector3(ip.x, g + 6.0, ip.z)
                ins.rotation.y = yaw
                add_child(ins)
                var wide := ThemeDB.fallback_font.get_string_size(ins.text, HORIZONTAL_ALIGNMENT_CENTER, -1, ins.font_size).x * ins.pixel_size
                var plank := StandardMaterial3D.new()
                plank.albedo_color = Color(0.24, 0.15, 0.08)
                _box(Vector3(wide + 0.5, 0.62, 0.08), Vector3(ip.x, g + 6.0, ip.z) - f * 0.07, plank, yaw)
                for sgn in [-1.0, 1.0]:
                    _livery_banner(front + side * (float(sgn) * 3.0) + f * 0.25, yaw, lv, g + 5.5)
                    _glow(front + side * (float(sgn) * 1.6) + f * 0.6 + Vector3(0, g + 2.6, 0), Color(1.0, 0.75, 0.45), 0.8, 7.0)
                _flagpole(p + side * (-_width_of(key) * 0.5 - 2.5) + f * 2.0, lv, 13.0, wood)
                for i in range(hc0, get_child_count()):
                    _hall_dress.append(get_child(i))
            "lm_chapel":
                _chapel_node = plot.get("node", null)    # S188: the tier mesh hangs under it
                _glow(front + f * 2.6 + Vector3(0, g + 2.6, 0), Color(1.0, 0.85, 0.6), 1.0, 8.0)
                # the reading stand at the door with its candle, a candle-stand either side
                var bs := _yard("BookStand", front + f * 3.4, side, f, 2.0, 0.0, PI)
                _on_top("Candle_1", bs, 0.25, 0.0)
                for sgn in [-1.0, 1.0]:
                    var cs := _yard("CandleStick_Stand", front + f * 2.4, side, f, float(sgn) * 3.0, 0.0)
                    if cs:
                        _glow(cs.position + Vector3(0, 1.9, 0), Color(1.0, 0.75, 0.45), 0.5, 4.0)
                # a bell hanging in the tower top (the tower stands in front of the nave)
                var tp := p + f * (_depth_of(key) * 0.5 - 2.0)
                var bell := MeshInstance3D.new()
                var bm := CylinderMesh.new()
                bm.top_radius = 0.35
                bm.bottom_radius = 0.7
                bm.height = 0.9
                bell.mesh = bm
                var bronze := StandardMaterial3D.new()
                bronze.albedo_color = Color(0.72, 0.52, 0.22)
                bronze.metallic = 0.85
                bronze.roughness = 0.35
                bell.material_override = bronze
                bell.position = Vector3(tp.x, g + 11.4, tp.z)
                add_child(bell)
                _chapel_dress.append(bell)    # S188: hidden while a tier mesh (with its own belfry) stands
                # small kept garden of graves beside the nave
                # S143: the original single-side 3x2 grid was measured to place ZERO graves
                # (every cell failed is_clear), so the garden never stood. Try the far side
                # of the nave too (three rows each side), and keep the first six clear spots.
                for gsd in [-1.0, 1.0]:
                    for i in range(9):
                        if _grave_spots.size() >= 6:
                            break
                        var gsf: float = float(gsd)
                        var gp: Vector3 = p - side * gsf * (_width_of(key) * 0.5 + 3.0) + f * (float(i % 3) * 2.6 - 2.6) - side * gsf * (float(i / 3) * 2.2)
                        var gk := "%+d" % int(gsf)
                        if not is_clear(gp, 0.6, true):
                            _grave_census[gk + " blocked"] = int(_grave_census.get(gk + " blocked", 0)) + 1
                        elif road_dist(gp) <= 1.2:
                            _grave_census[gk + " road"] = int(_grave_census.get(gk + " road", 0)) + 1
                        else:
                            _grave_census[gk + " placed"] = int(_grave_census.get(gk + " placed", 0)) + 1
                        if is_clear(gp, 0.6, true) and road_dist(gp) > 1.2:
                            _box(Vector3(0.7, 1.0, 0.18), Vector3(gp.x, height_at(gp.x, gp.z) + 0.45, gp.z), _stone(), yaw)
                            _objs.append([gp, 0.8])
                            _grave_spots.append(gp)    # S143 / System 14: the keeper's round
            "lm_barracks":
                _barracks_node = plot.get("node", null)
                var bc0 := get_child_count()
                # drill yard in front: dummies, racks, archery butts
                var yard := front + f * 5.0
                for i in range(4):
                    _yard("Dummy", yard, side, f, -6.0 + float(i) * 4.0, 0.0, PI)
                _yard("WeaponStand", yard, side, f, -8.5, -2.0, PI * 0.5)
                _yard("WeaponStand", yard, side, f, 8.5, -2.0, -PI * 0.5)
                _yard("Barrel", yard, side, f, 9.0, 1.0)
                _livery_banner(front + side * 3.2 + f * 0.25, yaw, lv, g + 5.0)
                _livery_banner(front - side * 3.2 + f * 0.25, yaw, lv, g + 5.0)
                _objs.append([yard, 7.0])
                for i in range(bc0, get_child_count()):
                    _barracks_dress.append(get_child(i))    # S180: hidden under a tier mesh
            "lm_windmill":
                # hub on the street face of the tower, four sails turning
                var hub := Node3D.new()
                var hp := p + f * 2.55
                hub.position = Vector3(hp.x, g + 8.2, hp.z)
                hub.rotation.y = yaw
                add_child(hub)
                _windmill_node = plot.get("node", null)   # S190: the tier mesh hangs under it
                _windmill_hub = hub                        # S190: hidden on the t1 horse mill
                var sail := StandardMaterial3D.new()
                sail.albedo_color = Color(0.74, 0.66, 0.52)
                sail.roughness = 0.95
                sail.cull_mode = BaseMaterial3D.CULL_DISABLED
                var spin := Node3D.new()
                hub.add_child(spin)
                for i in range(4):
                    var arm := Node3D.new()
                    arm.rotation.z = float(i) * PI * 0.5
                    spin.add_child(arm)
                    var spar := MeshInstance3D.new()
                    var sm := BoxMesh.new()
                    sm.size = Vector3(0.22, 7.2, 0.18)
                    spar.mesh = sm
                    spar.material_override = wood
                    spar.position = Vector3(0, 3.6, 0.35)
                    arm.add_child(spar)
                    var cloth := MeshInstance3D.new()
                    var cm := BoxMesh.new()
                    cm.size = Vector3(1.4, 5.0, 0.03)
                    cloth.mesh = cm
                    cloth.material_override = sail
                    cloth.position = Vector3(0.8, 4.4, 0.40)
                    arm.add_child(cloth)
                    # the lattice the canvas is laced to
                    for k in range(6):
                        var bar := MeshInstance3D.new()
                        var brm := BoxMesh.new()
                        brm.size = Vector3(1.7, 0.08, 0.08)
                        bar.mesh = brm
                        bar.material_override = wood
                        bar.position = Vector3(0.8, 2.0 + float(k) * 0.95, 0.44)
                        arm.add_child(bar)
                    var rail := MeshInstance3D.new()
                    var rlm := BoxMesh.new()
                    rlm.size = Vector3(0.08, 5.2, 0.08)
                    rail.mesh = rlm
                    rail.material_override = wood
                    rail.position = Vector3(1.6, 4.4, 0.44)
                    arm.add_child(rail)
                var cap := MeshInstance3D.new()
                var capm := CylinderMesh.new()
                capm.top_radius = 0.35
                capm.bottom_radius = 0.35
                capm.height = 0.9
                cap.mesh = capm
                cap.material_override = wood
                cap.rotation.x = PI * 0.5
                cap.position = Vector3(0, 0, 0.3)
                hub.add_child(cap)
                _spinners.append([spin, Vector3(0, 0, 1), 0.45])
            "lm_workshop":
                _workshop_node = plot.get("node", null)   # S196: the tier mesh hangs under it
                var wy := front + f * 3.2
                _yard("Workbench", wy, side, f, -3.5, 0.0)
                _yard("Workbench_Drawers", wy, side, f, -1.0, -0.3)
                _yard("Crate_Wooden", wy, side, f, 1.8, -0.4, 0.3)
                _yard("Barrel", wy, side, f, 3.2, 0.2)
                _timber_stack(p + side * (_width_of(key) * 0.5 + 2.6), yaw, wood)
                _livery_banner(front + side * 2.4 + f * 0.25, yaw, lv, g + 4.8)
            "lm_granary":
                _granary_node = plot.get("node", null)    # S187: the tier mesh hangs under it
                for i in range(5):
                    _yard("Bag", front + f * 1.6, side, f, -3.0 + float(i) * 1.5, 0.0, float(i))
                _yard("FarmCrate_Empty", front + f * 1.6, side, f, 3.8, 0.4)

func _livery_banner(p: Vector3, yaw: float, lv: String, top_y: float) -> void:
    var cloth := StandardMaterial3D.new()
    cloth.albedo_color = LIVERY_BANNER.get(lv, Color(0.6, 0.15, 0.12))
    cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
    _box(Vector3(1.1, 2.6, 0.05), Vector3(p.x, top_y - 1.3, p.z), cloth, yaw)
    var trim := StandardMaterial3D.new()
    trim.albedo_color = Color(0.85, 0.72, 0.35)
    trim.metallic = 0.6
    _box(Vector3(1.3, 0.08, 0.08), Vector3(p.x, top_y, p.z), trim, yaw)

func _flagpole(p: Vector3, lv: String, h: float, wood: Material) -> void:
    var g := height_at(p.x, p.z)
    _box(Vector3(0.2, h, 0.2), Vector3(p.x, g + h * 0.5, p.z), wood)
    var cloth := StandardMaterial3D.new()
    cloth.albedo_color = LIVERY_BANNER.get(lv, Color(0.6, 0.15, 0.12))
    cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
    _box(Vector3(2.2, 1.3, 0.04), Vector3(p.x + 1.2, g + h - 0.8, p.z), cloth)
    _objs.append([p, 0.8])

## The watermill sits on the far bank, outside the wall, its wheel in the race.
func _build_watermill() -> void:
    var path := "res://assets/buildings/lm_watermill.glb"
    if not ResourceLoader.exists(path) or river_pts.size() < 2:
        return
    for xx in [-48.0, 52.0, -70.0, 75.0]:
        var pos := _watermill_at(float(xx))
        if pos != Vector3.ZERO:
            landmarks["lm_watermill"] = [pos, Vector3(0, 0, 1)]
            if _watermill_last.size() == 2:          # S189: the town's own mill wears the ladder
                _watermill_node = _watermill_last[0]
                _watermill_wheel = _watermill_last[1]
            return

## a watermill on the far (south) bank at x: house, plinth, turning wheel.
## Returns where it stands, or ZERO if a road is in the way. (D12: the Ford
## Mill uses it too.)
func _watermill_at(x: float) -> Vector3:
    var path := "res://assets/buildings/lm_watermill.glb"
    # river centre z at this x
    var rz := 0.0
    var best := 1e9
    var z := 60.0
    while z < 220.0:
        var d := river_dist(x, z)
        if d < best:
            best = d
            rz = z
        z += 0.5
    var dep := _depth_of("lm_watermill")
    var pos := Vector3(x, 0.0, rz + RIVER_W - 0.5 + dep * 0.5)
    if road_dist(pos) < dep:
        return Vector3.ZERO
    var h: Node3D = (load(path) as PackedScene).instantiate()
    # Mr E 15 Dec: the Ford Mill still sat in the ground. Stand it on the highest bank under its footprint.
    var mill_y := 0.15
    var hw := _width_of("lm_watermill") * 0.5
    for ix in range(-2, 3):
        for iz in range(-2, 3):
            mill_y = maxf(mill_y, height_at(pos.x + float(ix) * hw * 0.5, pos.z + float(iz) * dep * 0.25) - 0.08)
    h.position = Vector3(pos.x, mill_y, pos.z)
    add_child(h)
    _solid_of(h)            # D12: the mill is solid ground for the navmesh
    _dress(h, "green")
    # stone plinth: the bank falls away under the back of the mill
    _box(Vector3(_width_of("lm_watermill") + 0.6, mill_y + 3.05, dep + 0.6), Vector3(pos.x, (mill_y - 3.05) * 0.5, pos.z), _stone())
    # the wheel, axle along X, dipping into the water on the river side
    var wheel := Node3D.new()
    # wheel on the river side of the house, axle into the back wall
    wheel.position = Vector3(pos.x, 0.5 + (mill_y - 0.15), pos.z - dep * 0.5 - 2.9)
    ## wheel plane must hold the river's flow (along X): axle along Z
    wheel.rotation.y = PI * 0.5
    add_child(wheel)
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    wood.albedo_color = Color(0.5, 0.38, 0.28)
    var spin := Node3D.new()
    wheel.add_child(spin)
    for i in range(12):
        var a := float(i) * TAU / 12.0
        var paddle := MeshInstance3D.new()
        var pm := BoxMesh.new()
        pm.size = Vector3(1.2, 0.9, 0.12)
        paddle.mesh = pm
        paddle.material_override = wood
        paddle.position = Vector3(0, sin(a) * 2.5, cos(a) * 2.5)
        paddle.rotation.x = -a
        spin.add_child(paddle)
    for sx in [-0.55, 0.55]:
        var rim := MeshInstance3D.new()
        var tm := TorusMesh.new()
        tm.inner_radius = 2.3
        tm.outer_radius = 2.55
        rim.mesh = tm
        rim.material_override = wood
        rim.rotation.z = PI * 0.5
        rim.position = Vector3(float(sx), 0, 0)
        spin.add_child(rim)
    var axle := MeshInstance3D.new()
    var am := CylinderMesh.new()
    am.top_radius = 0.18
    am.bottom_radius = 0.18
    am.height = 3.2
    axle.mesh = am
    axle.material_override = wood
    axle.rotation.z = PI * 0.5
    axle.position = Vector3(-1.6, 0, 0)
    wheel.add_child(axle)
    _spinners.append([spin, Vector3(1, 0, 0), -0.6])
    _objs.append([pos, maxf(dep, _width_of("lm_watermill")) * 0.6 + 2.0])
    _watermill_last = [h, wheel]
    return pos

## ---------------------------------------------------------------- outworks
## Workplaces outside the wall from the old roster: the Lumber Mill in the
## woods past the west gate, the Mine cut into the eastern hills, and the
## Archery Range by the east road. Each gets a path from its gate road.
func _gate(side: float) -> Vector3:
    var best := Vector3(side * 170.0, 0, 0)
    var bx := -1e9
    for g in _wall_info.get("gates", []):
        var gv: Vector3 = g
        if absf(gv.z) < 20.0 and gv.x * side > bx:      # the west and east gates only (the N and S gates are on x = 0)
            bx = gv.x * side
            best = gv
    return best

func _site(key: String, door: Vector3, door_in: Vector3) -> void:
    _sites.append({"landmark": key, "door": door, "door_in": door_in, "pos": door})
    landmarks[key] = [door, (door_in - door).normalized() * -1.0]

func _build_outworks() -> void:
    if not _wall_info.has("ax"):
        return
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    wood.uv1_scale = Vector3(0.35, 0.35, 0.35)
    wood.albedo_color = Color(0.58, 0.45, 0.33)
    _build_sawmill(wood)
    _build_mine(wood)
    _build_range(wood)
    _build_gaol()
    _build_logistics_hub(wood)

## Mr E 15 Dec: merchants "should use a logistics hub area instead of dragging wagons into the town square". The Logistics
## Hub: a fenced yard just outside the west gate, south edge open to the west road. Wagons park and unload here; the
## caravan stops at hub_stand instead of walking to the market square. Cargo then "goes in" with the porters.
var hub_pos := Vector3.ZERO
var hub_stand := Vector3.ZERO

func _build_logistics_hub(wood: Material) -> void:
    var cx := -208.0
    var cz := -26.0
    var hw := 11.0                         # half width along x
    var hd := 8.0                          # half depth along z (yard spans z cz-hd .. cz+hd; open side faces +z, the road)
    var g := height_at(cx, cz)
    hub_pos = Vector3(cx, g, cz)
    var dirt := StandardMaterial3D.new()
    dirt.albedo_color = Color(0.36, 0.29, 0.21)
    dirt.roughness = 1.0
    _box(Vector3(hw * 2.0, 0.12, hd * 2.0), Vector3(cx, g + 0.05, cz), dirt)
    # fence: west, north and east runs of posts + two rails; south side stays open for the road
    var fence := [
        [Vector3(0.2, 1.2, hd * 2.0), Vector3(cx - hw, 0.0, cz)],
        [Vector3(hw * 2.0, 1.2, 0.2), Vector3(cx, 0.0, cz - hd)],
        [Vector3(0.2, 1.2, hd * 2.0), Vector3(cx + hw, 0.0, cz)]]
    for f in fence:
        var sz: Vector3 = f[0]
        var ps: Vector3 = f[1]
        var gy := height_at(ps.x, ps.z)
        _box(Vector3(sz.x, 0.1, sz.z), Vector3(ps.x, gy + 0.55, ps.z), wood)
        _box(Vector3(sz.x, 0.1, sz.z), Vector3(ps.x, gy + 1.0, ps.z), wood)
    # a covered loading shed along the north side
    var shed := Vector3(cx, g, cz - hd + 2.2)
    _box(Vector3(12.0, 0.25, 4.0), Vector3(shed.x, g + 3.0, shed.z), wood)
    for ox in [-5.6, 5.6]:
        for oz in [-1.7, 1.7]:
            _box(Vector3(0.25, 3.0, 0.25), Vector3(shed.x + ox, g + 1.5, shed.z + oz), wood)
    # stacked goods under the shed, wagons parked in the yard
    for k in range(4):
        var gx := cx - 4.5 + float(k) * 3.0
        _spawn_raw(MKPROPS, "Crate_Wooden", Vector3(gx, g, shed.z), float(k) * 0.7, 0.9)
        _spawn_raw(MKPROPS, "Barrel", Vector3(gx + 1.2, g, shed.z + 0.4), 0.0, 0.8)
    var w1 := _spawn_raw(MKPROPS, "Prop_Wagon", Vector3(cx - 5.0, g, cz + 1.0), PI * 0.5, 0.8, true)
    var w2 := _spawn_raw(MKPROPS, "Prop_Wagon", Vector3(cx + 5.0, g, cz + 1.5), PI * 0.5 + 0.1, 0.8, true)
    if w1:
        _load_wagon_cargo(w1, "supply")
    if w2:
        _load_wagon_cargo(w2, "trade")
    var iron := StandardMaterial3D.new()
    iron.albedo_color = Color(0.2, 0.2, 0.22)
    _signpost(Vector3(cx + hw + 1.5, g, cz + hd + 1.0), Vector3(0, 0, 1), "LOGISTICS HUB", wood, Color(0.9, 0.85, 0.7))
    hub_stand = Vector3(cx, g, cz + 3.5)
    # Mr E 16 Dec: no toon grass growing up through the yard's packed earth (circles the grass shader keeps out of)
    var yards: Array = []
    for zz in [-hd * 0.5, hd * 0.5]:
        for xx in [-hw * 0.66, 0.0, hw * 0.66]:
            yards.append(Vector3(cx + xx, cz + zz, maxf(hd * 0.55, hw * 0.36)))
    _keep_grass_out(yards)
    _objs.append([hub_pos, 14.0])
    _solid_rects.append([Vector2(cx - hw, cz), Vector2(1, 0), Vector2(0, 1), Vector2(0.3, hd)])
    _solid_rects.append([Vector2(cx, cz - hd), Vector2(1, 0), Vector2(0, 1), Vector2(hw, 0.3)])
    _solid_rects.append([Vector2(cx + hw, cz), Vector2(1, 0), Vector2(0, 1), Vector2(0.3, hd)])

## Mr E 15 Dec: "there is only one cell - a real building where they go in and get locked up". The Gaol: a small stone
## house against the east wall (the one 12 x 30 m hole left clear of houses and roads in the live layout dump), a door on
## its west face, a guard room just inside, and three barred cells at the back. Harbinger (and later any jailed hero)
## is walked to gaol_cells[i]; gaol_door is where the guards stand.
var gaol_cells: Array = []
var gaol_door := Vector3.ZERO

func _build_gaol() -> void:
    var cx := 162.5
    var cz := 26.0
    var g := height_at(cx, cz)
    var st := _stone()
    var H := 3.2
    # walls: north, south, east, and the west face with a 2 m door gap at z = 26
    var parts := [
        [Vector3(9.0, H, 0.5), Vector3(cx, 0.0, cz - 3.75)],
        [Vector3(9.0, H, 0.5), Vector3(cx, 0.0, cz + 3.75)],
        [Vector3(0.5, H, 8.0), Vector3(cx + 4.25, 0.0, cz)],
        [Vector3(0.5, H, 3.0), Vector3(cx - 4.25, 0.0, cz - 2.5)],
        [Vector3(0.5, H, 3.0), Vector3(cx - 4.25, 0.0, cz + 2.5)]]
    for pt in parts:
        var sz: Vector3 = pt[0]
        var ps: Vector3 = pt[1]
        _box(sz, Vector3(ps.x, g + H * 0.5, ps.z), st)
        _solid_rects.append([Vector2(ps.x, ps.z), Vector2(1, 0), Vector2(0, 1), Vector2(sz.x * 0.5 + 0.1, sz.z * 0.5 + 0.1)])
    _box(Vector3(0.5, 0.8, 2.0), Vector3(cx - 4.25, g + H - 0.4, cz), st)            # lintel over the door
    _box(Vector3(5.0, 0.4, 9.0), Vector3(cx - 2.5, g + H + 0.2, cz), st)            # roof over the guard room only
    var iron := StandardMaterial3D.new()
    iron.albedo_color = Color(0.16, 0.16, 0.18)
    iron.metallic = 0.7
    iron.roughness = 0.5
    var root := Node3D.new()
    root.name = "Gaol"
    add_child(root)
    # barred partitions: two lines across the back half (x = cx + 0.5 .. cx + 4) split it into three cells
    for zline in [cz - 1.3, cz + 1.3]:
        for k in range(8):
            var bar := MeshInstance3D.new()
            var cm := CylinderMesh.new()
            cm.top_radius = 0.035
            cm.bottom_radius = 0.035
            cm.height = H - 0.2
            bar.mesh = cm
            bar.material_override = iron
            bar.position = Vector3(cx + 0.6 + float(k) * 0.5, g + H * 0.5, zline)
            root.add_child(bar)
    # the bars across the front of the cells (a cell door each is the gap in the middle bar of each line)
    for zc in [cz - 2.6, cz, cz + 2.6]:
        for k in range(3):
            var bar2 := MeshInstance3D.new()
            var cm2 := CylinderMesh.new()
            cm2.top_radius = 0.035
            cm2.bottom_radius = 0.035
            cm2.height = H - 0.2
            bar2.mesh = cm2
            bar2.material_override = iron
            bar2.position = Vector3(cx + 0.6, g + H * 0.5, zc + (float(k) - 1.0) * 0.45)
            root.add_child(bar2)
    # audit: a solid roof hid whoever was locked up; the cells are barred overhead instead
    for k in range(13):
        var bar3 := MeshInstance3D.new()
        var cm3 := CylinderMesh.new()
        cm3.top_radius = 0.05
        cm3.bottom_radius = 0.05
        cm3.height = 4.5
        bar3.mesh = cm3
        bar3.material_override = iron
        bar3.position = Vector3(cx + 2.25, g + H + 0.05, cz - 3.6 + float(k) * 0.6)
        bar3.rotation.z = PI * 0.5
        root.add_child(bar3)
    gaol_cells = [Vector3(cx + 2.6, g, cz - 2.6), Vector3(cx + 2.6, g, cz), Vector3(cx + 2.6, g, cz + 2.6)]
    gaol_door = Vector3(cx - 5.4, g, cz)
    _signpost(Vector3(cx - 6.5, g, cz + 2.4), Vector3(-1, 0, 0), "GAOL", iron, Color(0.9, 0.85, 0.7))
    _objs.append([Vector3(cx, 0.0, cz), 8.0])

func _build_sawmill(wood: Material) -> void:
    var path := "res://assets/buildings/lm_sawmill.glb"
    if not ResourceLoader.exists(path):
        return
    var gw := _gate(-1.0)
    var dep := _depth_of("lm_sawmill")
    # Mr E Dec 15: a water-powered sawmill stood in a meadow. It now stands on the river bank west of the ford,
    # door toward the town, the shed and its wheel behind it over the water.
    var _sx := gw.x - 22.0
    var pos := Vector3(_sx, 0.0, river_z_fast(_sx) - RIVER_W - RIVER_BANK - dep * 0.5 - 1.0)
    var f := Vector3(0, 0, -1)                       # faces the town
    var h: Node3D = (load(path) as PackedScene).instantiate()
    # seat on the HIGHEST ground under the shed, not the middle (it stood in a pit on the slope)
    var _sy := height_at(pos.x, pos.z)
    var _hw := _width_of("lm_sawmill") * 0.45
    for _o in [Vector2(_hw, 0), Vector2(-_hw, 0), Vector2(0, dep * 0.45), Vector2(0, -dep * 0.45), Vector2(_hw, dep * 0.45), Vector2(-_hw, dep * 0.45), Vector2(_hw, -dep * 0.45), Vector2(-_hw, -dep * 0.45)]:
        _sy = maxf(_sy, height_at(pos.x + _o.x, pos.z + _o.y))
    h.position = Vector3(pos.x, _sy - 0.05, pos.z)
    h.rotation.y = atan2(f.x, f.z)
    add_child(h)
    _dress(h, "green")
    _sawmill_node = h                                # S194: the tier mesh hangs under it
    _objs.append([pos, 9.0])
    var dl: Vector3 = _house_door.get("lm_sawmill", Vector3(0, 0, dep * 0.5))
    var dw := h.transform * dl
    _site("lm_sawmill", Vector3(dw.x, 0, dw.z) + f * 1.4, Vector3(dw.x, 0, dw.z) - f * 0.5)
    # path from the west road to the yard
    var a := Vector3(gw.x - 4.0, 0, gw.z)
    _road_strip([a, Vector3(pos.x, 0, gw.z + 6.0), Vector3(pos.x, 0, (gw.z + dw.z) * 0.5), dw + f * 3.0], 3.2, true)
    # log piles, stumps and a chopping block in the yard beside the shed
    var side := Vector3(-f.z, 0, f.x)
    var yard := pos + side * (_width_of("lm_sawmill") * 0.5 + 5.0)
    _timber_stack(yard, atan2(side.x, side.z), wood)
    _timber_stack(yard + f * -5.0, atan2(side.x, side.z), wood)
    # KayKit Resource Bits (CC0): stacked timber, planks and pallets in the yard
    for kp in [["Wood_Log_Stack", 2.0, 1.0], ["Wood_Planks_Stack_Large", 4.5, -1.5], ["Wood_Planks_Stack_Medium", 6.5, 1.0], ["Pallet_Wood_Covered_A", 8.5, -0.5], ["Wood_Log_A", 3.0, 3.5], ["Wood_Log_A", 5.0, 4.0], ["Wood_Planks_Stack_Small", 7.0, -3.0], ["Wood_Plank_A", 9.5, 2.0], ["Wood_Plank_B", 10.0, 3.2], ["Wood_Log_B", 4.0, -4.0], ["Pallet_Wood", 11.0, 0.5], ["Fuel_A_Barrel", 1.0, -3.5], ["Parts_Pile_Small", 12.0, -1.5]]:
        var kq: Vector3 = yard + side * float(kp[1]) + f * float(kp[2])
        if is_clear(kq, 1.2):
            _spawn_raw("res://assets/props/kk/", String(kp[0]), Vector3(kq.x, height_at(kq.x, kq.z), kq.z), atan2(side.x, side.z) + float(kp[2]) * 0.3, 2.2)
    _objs.append([yard, 5.0])
    var bark := StandardMaterial3D.new()
    bark.albedo_color = Color(0.36, 0.26, 0.18)
    var rng := RandomNumberGenerator.new()
    rng.seed = 31
    for i in range(6):
        var sp := pos + Vector3(rng.randf_range(-16, 16), 0, rng.randf_range(8, 22))
        if not is_clear(sp, 0.8):
            continue
        var st := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = rng.randf_range(0.3, 0.45)
        cm.bottom_radius = cm.top_radius + 0.08
        cm.height = 0.55
        st.mesh = cm
        st.material_override = bark
        st.position = Vector3(sp.x, height_at(sp.x, sp.z) + 0.27, sp.z)
        add_child(st)
        _objs.append([sp, 0.8])
    _yard("Axe_Bronze", yard + side * 4.0, side, f, 0.0, 0.0, 0.6)
    # the woods the lumberjacks work: a dense stand of pines behind the mill
    for i in range(40):
        var tp := pos + Vector3(rng.randf_range(-48, -14), 0, rng.randf_range(-40, 6))
        if is_clear(tp, 1.6) and river_dist(tp.x, tp.z) > RIVER_W + RIVER_BANK:
            var nm: String = ["Pine_1", "Pine_2", "Pine_3", "Pine_4", "Pine_5"][rng.randi() % 5]
            if _spawn(NATURE, nm, tp, rng.randf_range(0, TAU), rng.randf_range(1.0, 1.6)):
                _objs.append([tp, 1.6])
                _nature_made += 1

## Logs: a neat pyramid of cylinders, the way a yard stacks them.
func _timber_stack(p: Vector3, yaw: float, wood: Material) -> void:
    var bark := StandardMaterial3D.new()
    bark.albedo_color = Color(0.42, 0.30, 0.20)
    var g := height_at(p.x, p.z)
    var holder := Node3D.new()
    holder.position = Vector3(p.x, g, p.z)
    holder.rotation.y = yaw
    add_child(holder)
    var rows := [4, 3, 2]
    for r in range(rows.size()):
        for i in range(int(rows[r])):
            var lg := MeshInstance3D.new()
            var cm := CylinderMesh.new()
            cm.top_radius = 0.28
            cm.bottom_radius = 0.28
            cm.height = 3.6
            lg.mesh = cm
            lg.material_override = bark
            lg.rotation.z = PI * 0.5
            lg.position = Vector3(0, 0.28 + float(r) * 0.5, (float(i) - float(int(rows[r]) - 1) * 0.5) * 0.58)
            holder.add_child(lg)
    _objs.append([p, 2.4])

func _build_mine(wood: Material) -> void:
    var ge := _gate(1.0)
    var rng := RandomNumberGenerator.new()
    rng.seed = 77
    _mine_rear.clear()
    # walk out from the east gate until the ground has risen into a hillside
    var best := Vector3.ZERO
    var a := deg_to_rad(-38.0)
    var dir := Vector3(cos(a), 0, sin(a))
    var d := 60.0
    while d < 200.0:
        var q := ge + dir * d
        # a mine wants a real slope: high ground, and rising behind the mouth
        if height_at(q.x, q.z) > 3.0 and height_at(q.x + dir.x * 8.0, q.z + dir.z * 8.0) > height_at(q.x, q.z) + 2.0:
            best = q
            break
        d += 2.0
    if best == Vector3.ZERO:
        best = ge + dir * 90.0
    var face := (ge - best)
    face.y = 0.0
    face = face.normalized()                         # entrance looks back toward the gate
    var yaw := atan2(face.x, face.z)
    var side := Vector3(-face.z, 0, face.x)
    var g := height_at(best.x, best.z)
    # rock face built up around the opening
    # rock shoulders either side of the mouth and a crag above it - never in front of it
    for i in range(16):
        var sx := rng.randf_range(2.8, 8.0) * (1.0 if i % 2 == 0 else -1.0)
        var back := rng.randf_range(2.5, 6.0)
        var lift := 0.0
        if i >= 12:
            sx = rng.randf_range(-2.0, 2.0)
            back = rng.randf_range(4.5, 6.5)
            lift = 3.6
        var rp := best + side * sx - face * back
        var sc := rng.randf_range(1.8, 3.2)
        var nm: String = ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"][rng.randi() % 3]
        var rk := _spawn_raw(NATURE, nm, Vector3(rp.x, height_at(rp.x, rp.z) - 0.8 + lift, rp.z), rng.randf_range(0, TAU), sc)
        # S199: the crag and the shoulders standing behind the works' footprint hide the t2/t3 hoist,
        # hut, headframe and winding house at the wide shot; they stand down while a tier mesh shows.
        if rk != null and (i >= 12 or absf(sx) < 5.5):
            _mine_rear.append(rk)
    # the dark mouth and its timber frame
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color(0.02, 0.02, 0.02)
    _mine_proc.clear()                               # S197: the parts the tier mesh replaces
    _mine_proc.append(_box(Vector3(3.0, 3.4, 4.0), Vector3(best.x, g + 1.7, best.z) - face * 1.6, dark, yaw))
    for sgn in [-1.0, 1.0]:
        var pp := best + side * (1.75 * float(sgn)) + face * 0.3
        _mine_proc.append(_box(Vector3(0.35, 3.8, 0.35), Vector3(pp.x, g + 1.9, pp.z), wood, yaw))
    var lp := best + face * 0.3
    _mine_proc.append(_box(Vector3(4.1, 0.4, 0.45), Vector3(lp.x, g + 3.85, lp.z), wood, yaw))
    _glow(best + face * 1.2 + Vector3(0, g + 3.2, 0), Color(1.0, 0.7, 0.4), 1.0, 8.0)
    _mine_glow = get_child(get_child_count() - 1) as Node3D
    _mine_node = Node3D.new()                        # S197: the tier mesh's pivot = art's mouth anchor
    _mine_node.name = "MineTier"
    _mine_node.position = Vector3(best.x, g, best.z)
    _mine_node.rotation.y = yaw
    add_child(_mine_node)
    # rails out of the mouth, a cart, and spoil heaps
    var iron := StandardMaterial3D.new()
    iron.albedo_color = Color(0.25, 0.24, 0.23)
    iron.metallic = 0.7
    for sgn in [-1.0, 1.0]:
        var rp2 := best + face * 5.0 + side * (0.55 * float(sgn))
        _box(Vector3(0.08, 0.1, 12.0), Vector3(rp2.x, height_at(rp2.x, rp2.z) + 0.06, rp2.z), iron, yaw)
    for k in range(8):
        var tp := best + face * (0.0 + float(k) * 1.5)
        _box(Vector3(1.6, 0.08, 0.22), Vector3(tp.x, height_at(tp.x, tp.z) + 0.02, tp.z), wood, yaw)
    var cart := best + face * 7.0
    # SV-211-E: trade wagon on the cart road - carries sacks + chest.
    var _wag_c1 := _spawn_raw(MKPROPS, "Prop_Wagon", Vector3(cart.x, height_at(cart.x, cart.z), cart.z), yaw + PI * 0.5, 0.7, true)
    _attach_wagon_cargo(_wag_c1, "trade")
    for i in range(10):
        var pb := best + face * rng.randf_range(4, 9) + side * rng.randf_range(3.0, 6.0)
        _spawn_raw(NATURE, "Pebble_Round_" + str([1, 3][rng.randi() % 2]), Vector3(pb.x, height_at(pb.x, pb.z), pb.z), rng.randf_range(0, TAU), rng.randf_range(3.0, 6.0))
    # KayKit Resource Bits (CC0): ore, nuggets and ingots outside the adit
    for kp in [["Iron_Nuggets", 3.5, 4.0], ["Gold_Nuggets", -3.5, 4.5], ["Silver_Nuggets", 4.2, 6.0], ["Stone_Chunks_Large", -4.5, 6.5], ["Iron_Bars_Stack_Medium", 5.5, 3.0], ["Copper_Bars_Stack_Small", -5.5, 3.0], ["Pallet_Wood", 0.0, 9.0], ["Copper_Nuggets", 6.5, 5.0], ["Iron_Bars_Stack_Small", -7.0, 4.0], ["Gold_Bars_Stack_Small", 7.5, 2.0], ["Silver_Bars_Stack_Small", -8.0, 6.0], ["Stone_Chunks_Small", -3.0, 8.0], ["Stone_Bricks_Stack_Medium", 8.0, 7.5], ["Parts_Pile_Medium", -6.0, 9.5], ["Fuel_B_Barrels", 3.0, 10.5], ["Iron_Nugget_Large", -2.0, 3.0]]:
        var kq: Vector3 = best + side * float(kp[1]) + face * float(kp[2])
        _spawn_raw("res://assets/props/kk/", String(kp[0]), Vector3(kq.x, height_at(kq.x, kq.z), kq.z), yaw + float(kp[1]) * 0.4, 2.2)
    _objs.append([best, 9.0])
    _site("mine", best + face * 3.0, best - face * 1.2)
    # a dirt track from the east road up to the mine
    var start := ge + Vector3(1, 0, 0) * 20.0
    _road_strip([start, start.lerp(best + face * 12.0, 0.5), best + face * 12.0, best + face * 2.0], 3.4, true)

## D16c: solid=true leaves a footprint (navmesh + solid_at) like _spawn does -
## a parked wagon, a crystal: anything with a body a foot must go round
func _spawn_raw(dir_path: String, nm: String, pos: Vector3, yaw: float, sc: float, solid := false) -> Node3D:
    var path := dir_path + nm + ".gltf"
    if not ResourceLoader.exists(path):
        path = dir_path + nm + ".glb"
    if not ResourceLoader.exists(path):
        return null
    if not _scene.has(path):
        _scene[path] = load(path)
    var n: Node3D = _scene[path].instantiate()
    n.position = pos
    n.rotation.y = yaw
    n.scale = Vector3.ONE * sc
    add_child(n)
    Rig.fix_vcol(n)
    if dir_path == MKPROPS:
        _dress(n, "red")
    if solid:
        _solid_of(n)
    return n

func _build_range(wood: Material) -> void:
    # Mr E 15 Dec: the range stood outside the east gate and blocked the road to Eastwood, and only mills, farms and the
    # Shadow village belong outside the walls. The free ground inside is a narrow strip against the west wall (found from
    # the live layout dump: 14 x 34 m clear of houses and roads), so the lane runs NORTH-SOUTH there, 22 m long.
    var f := Vector3(0, 0, -1)                       # shooting north along the strip
    var side := Vector3(1, 0, 0)
    var line := Vector3(-157.0, 0, -43.0)
    var rail_alongx := absf(f.z) > 0.5
    var yaw_d := atan2(f.x, f.z) - PI * 0.5          # 0 when the lane runs +X (the old layout)
    # shooting line: a rail, a rack and a bench
    _box(Vector3(12.0, 0.9, 0.12) if rail_alongx else Vector3(0.12, 0.9, 12.0), Vector3(line.x, height_at(line.x, line.z) + 0.45, line.z), wood)
    _yard("WeaponStand", line, side, f, -7.0, -1.5, -PI * 0.5 + yaw_d)
    _yard("Bench", line, side, f, 7.0, -1.5, PI * 0.5 + yaw_d)
    var straw := StandardMaterial3D.new()
    straw.albedo_color = Color(0.82, 0.68, 0.38)
    var ring_cols := [Color(0.9, 0.9, 0.85), Color(0.75, 0.12, 0.10), Color(0.95, 0.80, 0.20)]
    for i in range(4):
        var tp := line + f * 22.0 + side * (-4.5 + float(i) * 3.0)
        var g := height_at(tp.x, tp.z)
        # A-frame legs
        for sgn in [-1.0, 1.0]:
            var lp := tp - f * 0.35 + side * 0.45 * float(sgn)
            _box(Vector3(0.12, 1.8, 0.12), Vector3(lp.x, g + 0.9, lp.z), wood)
        var butt := MeshInstance3D.new()
        var bm := CylinderMesh.new()
        bm.top_radius = 0.75
        bm.bottom_radius = 0.75
        bm.height = 0.35
        butt.mesh = bm
        butt.material_override = straw
        if rail_alongx:
            butt.rotation.x = PI * 0.5
        else:
            butt.rotation.z = PI * 0.5
        butt.position = Vector3(tp.x, g + 1.3, tp.z)
        add_child(butt)
        for r in range(3):
            var ring := MeshInstance3D.new()
            var rm := CylinderMesh.new()
            rm.top_radius = 0.6 - float(r) * 0.2
            rm.bottom_radius = rm.top_radius
            rm.height = 0.02
            ring.mesh = rm
            var mat := StandardMaterial3D.new()
            mat.albedo_color = ring_cols[r]
            ring.material_override = mat
            var rp := tp - f * (0.18 + float(r) * 0.005)
            if rail_alongx:
                ring.rotation.x = PI * 0.5
            else:
                ring.rotation.z = PI * 0.5
            ring.position = Vector3(rp.x, g + 1.3, rp.z)
            add_child(ring)
    # a low fence round the lane (SV-175 MultiMesh: 18 instances -> 1 draw call)
    var _rng_fence_mesh := _mesh_of(MKPROPS + "Prop_WoodenFence_Single.gltf")
    if _rng_fence_mesh:
        var _rng_fx: Array[Transform3D] = []
        var _rng_b := Basis(Vector3.UP, PI * 0.5) if rail_alongx else Basis.IDENTITY     # the panel is 2.06 m along local X and the lane runs along X: lay it ALONG the lane (it was turned across it, a scatter of loose fences)
        for k in range(11):
            for sgn in [-1.0, 1.0]:
                var fp := line + f * (2.0 + float(k) * 2.06) + side * (7.5 * float(sgn))
                _rng_fx.append(Transform3D(_rng_b, Vector3(fp.x, height_at(fp.x, fp.z), fp.z)))
                fence_solid(fp, PI * 0.5 if rail_alongx else 0.0)
        var _rng_mm := MultiMesh.new()
        _rng_mm.transform_format = MultiMesh.TRANSFORM_3D
        _rng_mm.mesh = _rng_fence_mesh
        _rng_mm.instance_count = _rng_fx.size()
        for i in range(_rng_fx.size()):
            _rng_mm.set_instance_transform(i, _rng_fx[i])
        var _rng_mmi := MultiMeshInstance3D.new()
        _rng_mmi.multimesh = _rng_mm
        add_child(_rng_mmi)
    _objs.append([line + f * 11.0, 14.0])
    _site("range", line - f * 2.0, line - f * 0.5)

## Mr E 15 Dec: a stray tree stood in the archery lane. The country and meadow scatters run after the range is
## built, so they can plant into it. Free any tree (a node whose name carries "Tree") inside the lane's box.
var hub_grass_holes := PackedVector3Array()
const GRASS_HOLES := 64          # the size of pools[] in toon_grass.gdshader

## circles (x, z, radius) the toon grass stays out of
func _keep_grass_out(circles: Array) -> void:
    for c: Vector3 in circles:
        hub_grass_holes.append(c)
    var grass := get_node_or_null("ToonGrass")
    if grass != null and grass.get("material") != null:
        var mat: ShaderMaterial = grass.get("material")
        mat.set_shader_parameter("pools", hub_grass_holes.slice(0, GRASS_HOLES))
        mat.set_shader_parameter("pool_count", mini(hub_grass_holes.size(), GRASS_HOLES))

func _clear_range_lane() -> void:
    var n_freed := 0
    for c in get_children():
        if not (c is Node3D) or String(c.name).find("Tree") < 0:
            continue
        var q: Vector3 = (c as Node3D).position
        if q.x > -166.0 and q.x < -148.0 and q.z > -70.0 and q.z < -40.0:
            c.queue_free()
            n_freed += 1
    if n_freed > 0:
        print("[RANGE] freed ", n_freed, " tree(s) standing in the archery lane")
    # Mr E 16 Dec: and any tree standing in a road or track, outside the walls too
    var n_road := 0
    for c in get_children():
        if c is Node3D and String((c as Node).scene_file_path).get_file().contains("Tree") and not c.is_queued_for_deletion() \
                and road_dist((c as Node3D).position) < -0.3:
            c.queue_free()
            n_road += 1
    if n_road > 0:
        print("[ROADS] freed ", n_road, " tree(s) standing in a road")

## ---------------------------------------------------------------- A2 streets
## Lamp posts down every street (district banners on every other one), benches
## where a street meets the square, planters by front doors. Everything stands
## between the carriageway edge and the house fronts - tested against the real
## house footprints (oriented rects), not the coarse circle is_clear uses.
func _in_house(p: Vector3, r: float) -> bool:
    var pr := [Vector2(p.x, p.z), Vector2(1, 0), Vector2(0, 1), Vector2(r, r)]
    for plot in plots:
        var pp: Vector3 = plot["pos"]
        if Vector2(pp.x - p.x, pp.z - p.z).length() > 20.0:
            continue
        if _rects_overlap(pr, _rect(plot)):
            return true
    return false

func _kerb_ok(p: Vector3, r: float) -> bool:
    if road_dist(p) < 0.6:
        return false
    if _dist_to_market(p) < 18.0:
        return false
    if _in_house(p, r):
        return false
    for o in _objs:
        var op: Vector3 = o[0]
        if Vector2(p.x - op.x, p.z - op.z).length() < float(o[1]) + r:
            return false
    return true

func _iron() -> StandardMaterial3D:
    if _mat.has("_iron"):
        return _mat["_iron"]
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(0.13, 0.13, 0.14)
    m.metallic = 0.75
    m.roughness = 0.45
    _mat["_iron"] = m
    return m

func _lamp_post(p: Vector3, out: Vector3, lv: String, banner: bool) -> void:
    var g := height_at(p.x, p.z)
    var iron := _iron()
    var yaw := atan2(out.x, out.z)
    _box(Vector3(0.16, 3.6, 0.16), Vector3(p.x, g + 1.8, p.z), iron, yaw)
    _box(Vector3(0.34, 0.25, 0.34), Vector3(p.x, g + 0.12, p.z), iron, yaw)
    # arm reaching over the street, lantern hanging from it
    var arm := p + out * 0.45
    _box(Vector3(0.08, 0.08, 0.9), Vector3(arm.x, g + 3.5, arm.z), iron, yaw)
    var lp := p + out * 0.8
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(1.0, 0.86, 0.55)
    glass.emission_enabled = true
    glass.emission = Color(1.0, 0.72, 0.38)
    glass.emission_energy_multiplier = 2.2
    _box(Vector3(0.28, 0.38, 0.28), Vector3(lp.x, g + 3.08, lp.z), glass, yaw)
    _box(Vector3(0.36, 0.06, 0.36), Vector3(lp.x, g + 3.3, lp.z), iron, yaw)
    _box(Vector3(0.32, 0.05, 0.32), Vector3(lp.x, g + 2.87, lp.z), iron, yaw)
    var l := OmniLight3D.new()
    l.light_color = Color(1.0, 0.76, 0.45)
    l.light_energy = 0.7
    l.omni_range = 8.0
    l.position = Vector3(lp.x, g + 2.9, lp.z)
    add_child(l)
    if banner:
        var cloth := StandardMaterial3D.new()
        cloth.albedo_color = LIVERY_BANNER.get(lv, Color(0.6, 0.15, 0.12))
        cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
        var side := Vector3(-out.z, 0, out.x)
        var bp := p - out * 0.12
        _box(Vector3(0.05, 1.5, 0.62), Vector3(bp.x, g + 2.25, bp.z), cloth, yaw)
        var trim := StandardMaterial3D.new()
        trim.albedo_color = Color(0.85, 0.72, 0.35)
        trim.metallic = 0.5
        _box(Vector3(0.07, 0.07, 0.7), Vector3(bp.x, g + 3.02, bp.z), trim, yaw)
    _objs.append([p, 0.5])

func _bench(p: Vector3, face: Vector3) -> void:
    _spawn(PROPS, "Bench", p, atan2(face.x, face.z))
    _objs.append([p, 1.2])
    # D17c: room for two on it, facing the way the bench does
    var fw := Vector3(face.x, 0.0, face.z).normalized()
    var rt := Vector3(fw.z, 0.0, -fw.x)
    for sx in [-0.42, 0.42]:
        _seat(p + rt * float(sx), fw, "bench")

## D17c: places a body can sit - the benches round the square, the tavern's
## stools and chairs. {"p": the seat on the ground, "f": the way a sitter faces,
## "kind", "by": the sitter's instance id (0 = free)}
var seats: Array = []
var tavern_at := Vector3.INF

func _seat(p: Vector3, face: Vector3, kind: String) -> void:
    face.y = 0.0
    seats.append({"p": Vector3(p.x, height_at(p.x, p.z), p.z), "f": face.normalized(), "kind": kind, "by": 0})

## the nearest free seat within r of `near` (-1 = none)
func free_seat(near: Vector3, r: float) -> int:
    var best := -1
    var bd := r
    for i in seats.size():
        var s: Dictionary = seats[i]
        var by := int(s["by"])
        if by != 0:
            var o := instance_from_id(by)
            if o != null and is_instance_valid(o) and o is Townsfolk and int((o as Townsfolk)._seat_i) == i:
                continue
            s["by"] = 0
        var sp: Vector3 = s["p"]
        var d := Vector2(sp.x - near.x, sp.z - near.z).length()
        if d < bd:
            bd = d
            best = i
    return best

## where the crier, the bard, the priest and the beggar stand (docs/NPC_STANDING_SPOTS.md); street furniture keeps 3.2 m off
## them, and standing_spot_check() reports it if anything solid still ends up closer than SPOT_CLEAR
const NPC_SPOTS := [Vector2(0.0, 0.2), Vector2(52.1, -23.0), Vector2(52.1, -22.2), Vector2(-30.35, 40.25), Vector2(80.0, -42.0)]
func _near_npc_spot(p: Vector3, r := 3.2) -> bool:
    for s: Vector2 in NPC_SPOTS:
        if Vector2(p.x - s.x, p.z - s.y).length() < r:
            return true
    return false

func _planter(p: Vector3, yaw: float, wood: Material) -> void:
    if _near_npc_spot(p):
        return
    var g := height_at(p.x, p.z)
    # D91: the planter (and the bush in it) is a body's obstacle - a wizard
    # had been standing inside one
    _solid_of(_box(Vector3(1.1, 0.45, 0.45), Vector3(p.x, g + 0.22, p.z), wood, yaw))
    var soil := StandardMaterial3D.new()
    soil.albedo_color = Color(0.22, 0.15, 0.10)
    _box(Vector3(1.0, 0.04, 0.36), Vector3(p.x, g + 0.44, p.z), soil, yaw)
    var nm: String = ["Flower_3_Group", "Flower_4_Group", "Bush_Common_Flowers"][int(absf(p.x * 7.0 + p.z * 3.0)) % 3]
    _spawn_raw(NATURE, nm, Vector3(p.x, g + 0.45, p.z), yaw, 0.55 if nm != "Bush_Common_Flowers" else 0.35)
    _objs.append([p, 0.7])

func _street_furniture() -> void:
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    wood.uv1_scale = Vector3(0.35, 0.35, 0.35)
    wood.albedo_color = Color(0.55, 0.42, 0.30)
    var lamps := 0
    var benches := 0
    var planters := 0
    # lamps: walk every road link, one side then the other, ~20 m apart
    var done := {}
    var k := 0
    for sg in _road_segs:
        var a: Vector3 = sg[0]
        var b: Vector3 = sg[1]
        var hw: float = float(sg[2])
        var d := b - a
        d.y = 0.0
        var L := d.length()
        if L < 4.0 or hw < 4.0:
            continue          # skip paved patches and narrow outside tracks
        var t := d / L
        var n := Vector3(-t.z, 0, t.x)
        var mid := (a + b) * 0.5
        var key := "%d,%d" % [int(mid.x / 9.0), int(mid.z / 9.0)]
        if done.has(key):
            continue
        done[key] = true
        k += 1
        var sd := 1.0 if k % 2 == 0 else -1.0
        var lp := mid + n * sd * (hw + 1.0)
        if _kerb_ok(lp, 0.35):
            var c := _cell_near(lp)
            var lv: String = String(livery_of.get(district_of.get(c, ""), "red"))
            _lamp_post(lp, -n * sd, lv, k % 4 < 2)
            lamps += 1
    # benches: two along each edge of the square, backs to the street, facing in
    if _square_rect.size.x > 0.0:
        var lo := _square_rect.position + Vector2(2.2, 2.2)
        var hi := _square_rect.end - Vector2(2.2, 2.2)
        for f: float in [0.3, 0.7]:
            var x := lerpf(lo.x, hi.x, f)
            var z := lerpf(lo.y, hi.y, f)
            for spot: Array in [[Vector3(x, 0, lo.y), Vector3(0, 0, 1)], [Vector3(x, 0, hi.y), Vector3(0, 0, -1)],
                    [Vector3(lo.x, 0, z), Vector3(1, 0, 0)], [Vector3(hi.x, 0, z), Vector3(-1, 0, 0)]]:
                var bp: Vector3 = spot[0]
                var ok := not _in_house(bp, 1.0)
                for o in _objs:
                    if Vector2(bp.x - (o[0] as Vector3).x, bp.z - (o[0] as Vector3).z).length() < float(o[1]) + 1.2:
                        ok = false
                if ok:
                    _bench(bp, spot[1])
                    benches += 1
    # planters beside front doors of street-facing houses
    var rng := RandomNumberGenerator.new()
    rng.seed = 2121
    for plot in plots:
        if not plot.has("door") or plot.has("back") or plot.has("shop") or rng.randf() > 0.45:
            continue
        var f := _fwd(plot)
        var side := Vector3(-f.z, 0, f.x)
        var door: Vector3 = plot["door"]
        var pp := door - f * 0.9 + side * (1.6 if rng.randf() < 0.5 else -1.6)
        if road_dist(pp) > 0.4:
            var clash := false
            for o in _objs:
                if Vector2(pp.x - (o[0] as Vector3).x, pp.z - (o[0] as Vector3).z).length() < float(o[1]) + 0.6:
                    clash = true
            if not clash:
                _planter(pp, atan2(side.x, side.z), wood)
                planters += 1
    _furniture = {"lamps": lamps, "benches": benches, "planters": planters}

## ---------------------------------------------------------------- meadow
## Grass tufts, clover and wildflowers across the countryside, as MultiMeshes
## (thousands of instances, a handful of draw calls). Never on a road, track,
## the river, or inside the wall.
func _mesh_of(path: String) -> Mesh:
    if not ResourceLoader.exists(path):
        return null
    var n: Node = (load(path) as PackedScene).instantiate()
    var st: Array = [n]
    var found: Mesh = null
    while not st.is_empty() and found == null:
        var c: Node = st.pop_back()
        if c is MeshInstance3D:
            found = (c as MeshInstance3D).mesh
        for g in c.get_children():
            st.append(g)
    n.free()
    return found

func _meadow() -> void:
    if not _wall_info.has("ax"):
        return
    var ax: float = float(_wall_info["ax"]) + 6.0
    var az: float = float(_wall_info["az"]) + 6.0
    ## scales: these Quaternius tufts are modelled ~1.5-3 m tall, knee height wants ~0.3
    var kinds := [["Grass_Common_Short", 12000, 0.35], ["Grass_Wispy_Tall", 5000, 0.28], ["Grass_Common_Tall", 3500, 0.28],
                  ["Clover_1", 2000, 0.35], ["Flower_3_Group", 1400, 0.32], ["Flower_4_Group", 1400, 0.32],
                  ["Fern_1", 400, 0.4], ["Mushroom_Common", 120, 0.35]]
    var rng := RandomNumberGenerator.new()
    rng.seed = 4242
    var total := 0
    for kd in kinds:
        var mesh := _mesh_of(NATURE + String(kd[0]) + ".gltf")
        if mesh == null:
            continue
        var xs: Array[Transform3D] = []
        var tries := 0
        while xs.size() < int(kd[1]) and tries < int(kd[1]) * 4:
            tries += 1
            # bias toward the near country, where the camera usually is
            var r := pow(rng.randf(), 1.8) * 360.0 + 8.0
            var ang := rng.randf() * TAU
            var p := Vector3(cos(ang) * (ax + r), 0, sin(ang) * (az + r))
            if river_dist(p.x, p.z) < RIVER_W + 2.0:
                continue
            if height_at(p.x, p.z) > 60.0:
                continue
            if road_dist(p) < 0.4 or _in_field(p, 0.5):
                continue
            if Vector2(p.x - ARENA_C.x, p.z - ARENA_C.y).length() < ARENA_R + 0.5:
                continue                      # the arena floor is bare sand
            if _scar != Vector3.ZERO and Vector2(p.x - _scar.x, p.z - _scar.z).length() < 34.0:
                continue
            var sc := rng.randf_range(0.7, 1.3) * float(kd[2])
            var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc))
            xs.append(Transform3D(b, Vector3(p.x, height_at(p.x, p.z), p.z)))
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = mesh
        mm.instance_count = xs.size()
        for i in range(xs.size()):
            mm.set_instance_transform(i, xs[i])
        var mmi := MultiMeshInstance3D.new()
        mmi.multimesh = mm
        mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mmi.visibility_range_end = 260.0
        add_child(mmi)
        total += xs.size()
    _furniture["meadow"] = total

## ---------------------------------------------------------------- A3 the scar
## Lore: "A botched casting scars the ground. Inside a scar every spell misfires
## in turn. The dungeon is one enormous scar - that is why a meadow sits under a
## mountain." The scar opens where the valley floor meets the mountain, north of
## town; the Delvers' Road runs to it from a north gate. Whether Jests made it by
## accident or on purpose is NOT answered here - nothing on screen says.
const SCAR_R := 30.0
const SCAR_D := 250.0
const SCAR_PAD := Vector2(24.25, -284.97)   # the mouth, on the flat; the wall rises behind it

func in_scar(p: Vector3) -> bool:
    return _scar != Vector3.ZERO and Vector2(p.x - _scar.x, p.z - _scar.z).length() < SCAR_R

func _find_scar() -> void:
    # Mr E Dec 15: the scar sat on a steep slope, heroes climbed it on their faces. The scar now sits on the
    # flat floor (SCAR_D out), the mouth at the foot of the wall, and height_at flattens a pad there.
    var dir := Vector3(MOUNTAIN.x, 0, MOUNTAIN.z).normalized()
    _scar = dir * SCAR_D
    _scar.y = height_at(_scar.x, _scar.z)

func _pick_north_road() -> void:
    if _auth_on:
        return
    var dir := Vector3(_scar.x, 0, _scar.z).normalized()
    var best := 1e9
    for cell in road_cells:
        var c := Hex.pos(cell.x, cell.y)
        # the ring road's northern side, on the line toward the scar
        var d := c.distance_to(dir * 70.0)
        if d < best:
            best = d
            _north_from = c

func _glow_crystal(n: Node, col: Color, e: float) -> void:
    if n is MeshInstance3D:
        var mi: MeshInstance3D = n
        if mi.mesh:
            for i in range(mi.mesh.get_surface_count()):
                var m := StandardMaterial3D.new()
                m.albedo_color = col.darkened(0.35)
                m.emission_enabled = true
                m.emission = col
                m.emission_energy_multiplier = e
                m.roughness = 0.15
                m.metallic = 0.2
                mi.set_surface_override_material(i, m)
    for c in n.get_children():
        _glow_crystal(c, col, e)

func _build_scar() -> void:
    if _scar == Vector3.ZERO:
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = 1313
    var dir := Vector3(_scar.x, 0, _scar.z).normalized()     # town -> mountain
    var side := Vector3(-dir.z, 0, dir.x)
    var face := atan2(-dir.x, -dir.z)                       # looking back at town
    var cols := [Color(0.62, 0.32, 1.0), Color(0.30, 0.85, 1.0), Color(1.0, 0.35, 0.75), Color(0.45, 1.0, 0.55)]
    # scar-glass breaking out of the ground; colours disagree with each other
    for i in range(34):
        var a := rng.randf() * TAU
        var r := pow(rng.randf(), 0.7) * (SCAR_R - 2.0)
        var cp := _scar + Vector3(cos(a), 0, sin(a)) * r
        if road_dist(cp) < 6.0:      # Mr E: the big solid pillars stood IN the dirt road to the dungeon and adventurers jammed on them
            continue
        var n := _spawn_raw("res://assets/fishing/", "detail_crystal", Vector3(cp.x, height_at(cp.x, cp.z) - 0.4, cp.z),
                            rng.randf() * TAU, rng.randf_range(5.0, 16.0) * (1.4 - r / SCAR_R * 0.6))
        if n == null:
            continue
        n.rotation.x = rng.randf_range(-0.55, 0.55)
        n.rotation.z = rng.randf_range(-0.55, 0.55)
        _glow_crystal(n, cols[rng.randi() % cols.size()], rng.randf_range(0.8, 2.4))
        # D16c: scar-glass is solid - folk walked through it on the Delvers'
        # Road (the mouth itself lies beyond the glass, SCAR_R + 6 out)
        _solid_of(n)
    # warped trees round the rim
    for i in range(30):
        var a := rng.randf() * TAU
        var r := rng.randf_range(SCAR_R + 2.0, SCAR_R + 26.0)
        var tp := _scar + Vector3(cos(a), 0, sin(a)) * r
        var nm: String = ["DeadTree_1", "DeadTree_2", "DeadTree_3", "DeadTree_4", "DeadTree_5", "TwistedTree_1",
                          "TwistedTree_3", "TwistedTree_5"][rng.randi() % 8]
        if road_dist(tp) > 2.0:
            _spawn_raw(NATURE, nm, Vector3(tp.x, height_at(tp.x, tp.z), tp.z), rng.randf() * TAU, rng.randf_range(0.9, 1.6))
            _objs.append([tp, 1.6])
    # lights that pulse out of step with each other
    for i in range(5):
        var a := TAU * float(i) / 5.0 + 0.4
        var lp := _scar + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, 16.0)
        var l := OmniLight3D.new()
        l.light_color = cols[i % cols.size()]
        l.light_energy = 2.2
        l.omni_range = 16.0
        l.position = Vector3(lp.x, height_at(lp.x, lp.z) + 2.5, lp.z)
        add_child(l)
        _pulses.append([l, 2.2, rng.randf_range(1.2, 3.4), rng.randf() * TAU])
    # motes rising off the scar; their hue wanders - every spell misfires in turn
    var gp := GPUParticles3D.new()
    gp.amount = 140
    gp.lifetime = 7.0
    gp.preprocess = 7.0
    var pm := ParticleProcessMaterial.new()
    pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
    pm.emission_sphere_radius = SCAR_R * 0.8
    pm.direction = Vector3(0, 1, 0)
    pm.spread = 30.0
    pm.initial_velocity_min = 0.3
    pm.initial_velocity_max = 1.4
    pm.gravity = Vector3(0, 0.2, 0)
    pm.scale_min = 0.5
    pm.scale_max = 1.0
    pm.color = Color(0.7, 0.45, 1.0)
    pm.hue_variation_min = -0.35
    pm.hue_variation_max = 0.35
    gp.process_material = pm
    var qd := SphereMesh.new()
    qd.radius = 0.07
    qd.height = 0.14
    qd.radial_segments = 6
    qd.rings = 3
    var qm := StandardMaterial3D.new()
    qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    qm.vertex_color_use_as_albedo = true
    qm.emission_enabled = true
    qm.emission = Color(0.7, 0.5, 1.0)
    qm.emission_energy_multiplier = 2.5
    qd.material = qm
    gp.draw_pass_1 = qd
    gp.visibility_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 50, 80))
    gp.position = _scar + Vector3(0, 1.0, 0)
    add_child(gp)
    # THE MOUTH: cut into the slope at the scar's far edge, framed in fallen rock
    var mouth := _scar + dir * (SCAR_R + 6.0)
    var mg := height_at(mouth.x, mouth.z)
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color(0.015, 0.01, 0.02)
    _box(Vector3(7.0, 6.5, 9.0), Vector3(mouth.x, mg + 2.6, mouth.z) + dir * 2.5, dark, face)
    for i in range(18):
        var t := float(i) / 17.0
        var ang := PI * t                                  # arch: left foot -> over the top -> right foot
        var off := side * (cos(ang) * 5.4) + Vector3(0, sin(ang) * 6.2, 0) - dir * rng.randf_range(0.0, 1.4)
        var rp := mouth + off
        var nm: String = ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"][rng.randi() % 3]
        _spawn_raw(NATURE, nm, Vector3(rp.x, mg + off.y - 0.6, rp.z), rng.randf() * TAU, rng.randf_range(2.0, 3.4))
    for i in range(10):
        var rp := mouth + side * rng.randf_range(-12.0, 12.0) + dir * rng.randf_range(1.0, 6.0)
        if absf((rp - mouth).dot(side)) < 6.0:
            continue
        _spawn_raw(NATURE, "Rock_Medium_" + str(1 + rng.randi() % 3), Vector3(rp.x, height_at(rp.x, rp.z) - 0.8, rp.z), rng.randf() * TAU, rng.randf_range(3.0, 5.0))
    var deep := OmniLight3D.new()
    deep.light_color = Color(0.55, 0.30, 1.0)
    deep.light_energy = 3.0
    deep.omni_range = 12.0
    deep.position = Vector3(mouth.x, mg + 2.0, mouth.z) + dir * 1.5
    add_child(deep)
    _pulses.append([deep, 3.0, 0.9, 0.0])
    _objs.append([mouth, 9.0])
    _objs.append([_scar, SCAR_R])
    # THE GUILD POST on the road before the scar: "KEEP THE DOOR."
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    wood.uv1_scale = Vector3(0.35, 0.35, 0.35)
    wood.albedo_color = Color(0.50, 0.38, 0.27)
    var post := _scar - dir * (SCAR_R + 12.0)
    var pg := height_at(post.x, post.z)
    for sgn in [-1.0, 1.0]:
        var pp := post + side * (2.6 * float(sgn))
        _box(Vector3(0.35, 3.4, 0.35), Vector3(pp.x, pg + 1.7, pp.z), wood, face)
        # torches on the posts
        var fl := StandardMaterial3D.new()
        fl.albedo_color = Color(1.0, 0.6, 0.2)
        fl.emission_enabled = true
        fl.emission = Color(1.0, 0.55, 0.15)
        fl.emission_energy_multiplier = 4.0
        var flame := MeshInstance3D.new()
        var fm := SphereMesh.new()
        fm.radius = 0.16
        fm.height = 0.42
        flame.mesh = fm
        flame.material_override = fl
        flame.position = Vector3(pp.x, pg + 3.6, pp.z)
        add_child(flame)
        var tl := OmniLight3D.new()
        tl.light_color = Color(1.0, 0.62, 0.3)
        tl.light_energy = 1.4
        tl.omni_range = 9.0
        tl.position = Vector3(pp.x, pg + 3.7, pp.z)
        add_child(tl)
        _pulses.append([tl, 1.4, 7.0, float(sgn)])
    # a barrier pole across the road, raised at one end
    var bar := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(5.6, 0.18, 0.18)
    bar.mesh = bm
    var stripe := StandardMaterial3D.new()
    stripe.albedo_color = Color(0.70, 0.16, 0.12)
    bar.material_override = stripe
    bar.position = Vector3(post.x, pg + 2.55, post.z)     # Mr E: at 1.2 m everyone walked THROUGH the pole; raised so they pass under it
    bar.rotation.y = face
    add_child(bar)
    var sign := Label3D.new()
    sign.text = "KEEP THE DOOR."
    sign.font_size = 72
    sign.pixel_size = 0.009
    sign.modulate = Color(0.95, 0.88, 0.68)
    sign.outline_size = 16
    sign.outline_modulate = Color(0.1, 0.06, 0.03)
    # Mr E 16 Dec: the K hid behind the left post - the words fit between the posts and sit proud of them
    var words := ThemeDB.fallback_font.get_string_size(sign.text, HORIZONTAL_ALIGNMENT_CENTER, -1, sign.font_size).x
    sign.pixel_size = minf(sign.pixel_size, 4.3 / maxf(words, 1.0))
    sign.position = Vector3(post.x, pg + 3.35, post.z) - dir * 0.24
    sign.rotation.y = face
    add_child(sign)
    _box(Vector3(5.6, 0.7, 0.12), Vector3(post.x, pg + 3.35, post.z) - dir * 0.15, wood, face)
    _livery_banner(post + side * 2.6 - dir * 0.25, face, String(livery_of.get("garrison", "blue")), pg + 3.0)
    _objs.append([post, 4.0])
    _post_comforts(post, -dir, side, pg)
    # Mr E 16 Dec: the guards stood knee-deep in meadow - the ground round the post is trodden bare
    _keep_grass_out([Vector3(post.x, post.z, 7.0)])
    # the Delvers' Road: from the north gate's cobbles on to the guild post, then
    # a worn track the last stretch to the mouth
    var gate := Vector3.ZERO
    for g in _wall_info.get("gates", []):
        var gv: Vector3 = g
        if gv.dot(dir) > 0.0 and (gate == Vector3.ZERO or gv.dot(dir) > gate.dot(dir)):
            gate = gv
    var start := gate + dir * 2.0 if gate != Vector3.ZERO else _north_from
    _road_strip([start, post - dir * 2.0], 6.0, true)
    _road_strip([post + dir * 2.0, mouth - dir * 1.5], 4.0, true)
    # the inner end of the road, ring -> north gate, in cobble
    if gate != Vector3.ZERO:
        _road_strip([_north_from, gate + dir * 2.0], 7.5)
    _scar_info = {"pos": _scar, "mouth": mouth, "post": post, "fwd": -dir, "gate": gate}
    _muster_area(mouth, -dir)

## ---------------------------------------------------------------- C1: the muster at the scar mouth
## Mr E 17 Dec: heroes who reach the scar stood in a row on bare ground, doing nothing, until the party left. Now there is
## somewhere to wait: two benches facing each other, a brazier, a notice board and a few barrels to the side of the
## waiting spots (the heroes stand 6-8 m up the track from the mouth, within 2.4 m of its centre line), nothing within
## 5 m of the stairhead. Waiting heroes sit, talk and check their gear; one says who they are waiting for.
const MUSTER_CAP := 50.0              # s, from the first arrival: the party goes down with whoever is there
var _muster_props: Array = []         # [pos, radius, kind] - the automated check reads these
var _muster_fire := Vector3.ZERO      # the brazier the benches face
var _muster_act := {}                 # uid -> {"until": s, "what": kind}
var _muster_tick_t := 0.0
var _muster_say_t := 0.0
var _muster_idle := {}                # uid -> s spent idle near the scar outside a muster
var muster_fails := 0

func _muster_area(mouth: Vector3, fw: Vector3) -> void:
    var side := Vector3(-fw.z, 0.0, fw.x)
    # trodden ground where people wait: no meadow up through the benches
    _keep_grass_out([Vector3(mouth.x + fw.x * 7.0 - side.x * 5.8, mouth.z + fw.z * 7.0 - side.z * 5.8, 4.5)])
    _refresh_grass_mask.call_deferred()
    # a brazier: an iron basket with a flame and a light, off to one side of the waiting spots
    var fp := mouth + fw * 7.0 - side * 5.8
    fp.y = height_at(fp.x, fp.z)
    _muster_fire = fp
    # three benches round the brazier, each facing it (two seats a bench)
    for off: Vector3 in [fw * 2.4, -fw * 2.4, -side * 2.4]:
        var bp := fp + off
        bp.y = height_at(bp.x, bp.z)
        _bench(bp, -off.normalized())
        _muster_props.append([bp, 1.3, "bench"])
    var iron := _iron()
    var flame := StandardMaterial3D.new()
    flame.albedo_color = Color(1.0, 0.55, 0.15)
    flame.emission_enabled = true
    flame.emission = Color(1.0, 0.45, 0.10)
    flame.emission_energy_multiplier = 3.0
    for leg in 3:
        var a := TAU * float(leg) / 3.0
        _box(Vector3(0.07, 0.9, 0.07), fp + Vector3(cos(a) * 0.22, 0.45, sin(a) * 0.22), iron, 0.0)
    _box(Vector3(0.62, 0.16, 0.62), fp + Vector3(0, 0.95, 0), iron, 0.0)
    var cm := CylinderMesh.new()
    cm.top_radius = 0.02
    cm.bottom_radius = 0.24
    cm.height = 0.55
    var fl := MeshInstance3D.new()
    fl.mesh = cm
    fl.material_override = flame
    fl.position = fp + Vector3(0, 1.3, 0)
    add_child(fl)
    var lt := OmniLight3D.new()
    lt.light_color = Color(1.0, 0.62, 0.30)
    lt.light_energy = 1.3
    lt.omni_range = 9.0
    lt.position = fp + Vector3(0, 1.6, 0)
    add_child(lt)
    _objs.append([fp, 0.6])
    _muster_props.append([fp, 0.7, "brazier"])
    # the notice board, facing the track
    var np := mouth + fw * 12.5 + side * 9.5
    np.y = height_at(np.x, np.z)
    var wood := StandardMaterial3D.new()
    wood.albedo_color = Color(0.36, 0.24, 0.13)
    var yaw := atan2(fw.x, fw.z)
    for sx in [-0.8, 0.8]:
        _box(Vector3(0.12, 2.2, 0.12), np + side * float(sx) + Vector3(0, 1.1, 0), wood, yaw)
    _box(Vector3(1.9, 1.1, 0.08), np + Vector3(0, 1.5, 0), wood, yaw)
    var lb := Label3D.new()
    lb.text = "THE MUSTER\nSpend the Join the delve\nreward to go down\nwith the next party."
    lb.font_size = 40
    lb.pixel_size = 0.0042
    lb.modulate = Color(0.98, 0.93, 0.78)
    lb.outline_size = 8
    lb.position = np + fw * 0.07 + Vector3(0, 1.5, 0)
    lb.rotation.y = yaw
    add_child(lb)
    _objs.append([np, 1.3])
    _muster_props.append([np, 1.3, "board"])
    # barrels and a crate by the board
    for i in 3:
        var q := np + side * (1.6 + float(i % 2) * 0.9) + fw * (0.4 + float(i / 2) * 0.8)
        q.y = height_at(q.x, q.z)
        if _spawn(PROPS, "Barrel" if i != 2 else "Crate_Wooden", q, float(i) * 1.1):
            _objs.append([q, 0.55])
            _muster_props.append([q, 0.55, "barrel"])
    print("[MUSTER-AREA] mouth=", mouth, " props=", _muster_props.size())

## every 2 s: the waiting heroes do something, one says who they wait for, and a hero idling near the scar for 90 s
## with no muster to explain it is reported (the automated check)
func _muster_life(delta: float) -> void:
    _muster_tick_t -= delta
    if _muster_tick_t > 0.0 or _scar_info.is_empty():
        return
    _muster_tick_t = 2.0
    var mouth: Vector3 = _scar_info["mouth"]
    var fw: Vector3 = _scar_info["fwd"]
    var now := float(Time.get_ticks_msec()) / 1000.0
    var on_road := 0
    for uid in chat.away:
        if String(chat.away[uid]) == "on the road to the scar":
            on_road += 1
    var waiting: Array = []
    for uid in _at_mouth:
        if heroes.has(uid) and is_instance_valid(heroes[uid]) and (heroes[uid] as Node3D).visible:
            waiting.append(uid)
    for uid in waiting:
        var b: HeroBody = heroes[uid]
        var act: Dictionary = _muster_act.get(uid, {})
        if now < float(act.get("until", 0.0)):
            continue
        if bool(b._sat):
            b._idle_t = 99999.0
            continue                     # seated: the sit routine stands them when its time is up
        if b._seat_i >= 0 and not b._route.is_empty():
            continue                     # still walking to a seat: leave them to it (a new act here used to cancel it)
        b.stay = true
        var what := ""
        var pick := (hash(String(uid)) + int(now / 6.0)) % 3
        if true:                                   # a free seat by the fire is taken first
            var si := free_seat(_muster_fire, 5.0)
            if si >= 0:
                var s: Dictionary = seats[si]
                var sp: Vector3 = s["p"]
                var app: Vector3 = sp + (s["f"] as Vector3) * 0.75
                # straight there: these few strides of open ground are not on the town's walk mesh, and route() came back with a 150-node detour
                if b.global_position.distance_to(app) < 14.0:
                    var r: Array = [app]
                    s["by"] = b.get_instance_id()
                    b._seat_i = si
                    b._seat_for = randf_range(35.0, 60.0)
                    r.append(sp)
                    b._idle_t = 99999.0
                    b.stay = false
                    b._route = r
                    what = "sit"
        if what == "" and pick != 2 and waiting.size() > 1:
            var mate = null
            var md := 1e9
            for o in waiting:
                if o == uid:
                    continue
                var d := (heroes[o] as Node3D).global_position.distance_to(b.global_position)
                if d < md:
                    md = d
                    mate = o
            if mate != null and md < 6.0:
                var mb: Node3D = heroes[mate]
                b.rotation.y = atan2(mb.global_position.x - b.global_position.x, mb.global_position.z - b.global_position.z)
                b.face_yaw = b.rotation.y
                Rig.play(b._anim, "Idle_Talk")
                what = "chat"
        if what == "":
            Rig.play(b._anim, "Interact")      # checking straps and gear
            what = "gear"
        if what != "sit":
            _muster_act[uid] = {"until": now + randf_range(3.5, 6.0), "what": what}
        else:
            _muster_act[uid] = {"until": now + 8.0, "what": what}
    # one of them says who they are waiting for
    if not waiting.is_empty() and now >= _muster_say_t:
        _muster_say_t = now + 14.0
        var talker: HeroBody = heroes[waiting[randi() % waiting.size()]]
        if on_road > 0:
            talker.say_once("Waiting for %d more." % on_road)
        elif delve == null:
            talker.say_once("That's everyone - down in %d s." % maxi(1, int(MUSTER_CAP - _muster_t)))
        else:
            talker.say_once("The last party is still below.")
    # the check: a hero loitering near the scar for 90 s with nothing to wait for
    for uid in heroes.keys():
        var hb = heroes[uid]
        if not is_instance_valid(hb) or not hb.visible or hb.global_position.y < -50.0:
            _muster_idle.erase(uid)
            continue
        var near_scar := Vector2(hb.global_position.x - mouth.x, hb.global_position.z - mouth.z).length() < 30.0
        var excused := String(chat.away.get(uid, "")).contains("road") or solo_delves.has(uid) or _solo_walking.has(uid) \
            or (_at_mouth.has(uid) and delve != null)
        if near_scar and not excused:
            _muster_idle[uid] = float(_muster_idle.get(uid, 0.0)) + 2.0
            if float(_muster_idle[uid]) > 90.0 and float(_muster_idle[uid]) < 92.1:
                muster_fails += 1
                push_error("MUSTER-FAIL: %s has idled within 30 m of the scar for 90 s with no muster to wait for" % hb.person_name)
                print("[MUSTER-FAIL] ", hb.person_name, " idle near the scar > 90 s")
        else:
            _muster_idle.erase(uid)

## ---------------------------------------------------------------- B1: familiars
const Familiars := preload("res://scripts/familiars.gd")
var _pets := {}                       # uid -> Animal
var _pet_t := 2.0

func _familiar_tick(delta: float) -> void:
    _pet_t -= delta
    if _pet_t > 0.0 or roster == null:
        return
    _pet_t = 3.0
    for uid in _pets.keys():
        var pa = _pets[uid]
        if not is_instance_valid(pa) or not heroes.has(uid):
            if is_instance_valid(pa):
                pa.queue_free()
            _pets.erase(uid)
    for uid in heroes.keys():
        var hb = heroes[uid]                       # untyped: it may have been freed this frame
        var hd: Dictionary = roster.get_hero(String(uid))
        var fam: Dictionary = hd.get("familiar", {})
        if fam.is_empty() or not is_instance_valid(hb):
            continue
        var kind := String(fam.get("kind", ""))
        if not Familiars.KINDS.has(kind):
            continue
        var cur = _pets.get(uid)
        if cur != null and is_instance_valid(cur) and String(cur.get_meta("fam_kind", "")) == kind and String(cur.get_meta("fam_name", "")) == String(fam.get("name", "")):
            continue
        if cur != null and is_instance_valid(cur):
            cur.queue_free()
        var key: String = Familiars.KINDS[kind]
        var d: Array = ANIMALS[key]
        var a := Animal.new()
        a.model = d[0]
        a.scale_f = float(d[1]) * float(Familiars.SIZE.get(kind, 1.0))
        a.speed = float(d[2])
        a.town = self
        a.kind = key
        a.follow = true
        a.pet_of = hb
        a.centre = hb.global_position
        a.hw = 4.0
        a.hd = 4.0
        var at := keep_walkable(hb.global_position + Vector3(1.2, 0, 1.2))
        a.position = Vector3(at.x, height_at(at.x, at.z), at.z)
        a.name = "Familiar_" + String(fam.get("name", kind))
        a.set_meta("fam_kind", kind)
        a.set_meta("fam_name", String(fam.get("name", "")))
        add_child(a)
        for ch in a.get_children():
            if ch is Node3D and not (ch is Label3D):
                (ch as Node3D).position.y += float(Familiars.LIFT.get(kind, 0.0))
        var lb := Label3D.new()
        lb.text = String(fam.get("name", kind))
        lb.font_size = 30
        lb.pixel_size = 0.006
        lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        lb.modulate = Color(1.0, 0.92, 0.7)
        lb.outline_size = 8
        lb.position = Vector3(0, 1.15, 0)
        a.add_child(lb)
        if bool(fam.get("hat", false)) and point_shows != null:
            point_shows.hat(a)
        _pets[uid] = a

## ---------------------------------------------------------------- D1: the standing spots stay clear
## Mr E 17 Dec rule (docs/NPC_STANDING_SPOTS.md): nothing solid - furniture, stalls, benches, barrels, statues - within
## SPOT_CLEAR (1.5 m) of the place the crier, the bard, the priest or the beggar stands. A bench on the crier's spot made
## him abandon his path (log: PATH-ABANDON role=crier). Returns the violations as [role, spot, blocker radius-adjusted gap].
const SPOT_ROLES := ["crier", "bard", "priest", "beggar"]
const SPOT_CLEAR := 1.5
func standing_spot_check() -> Array:
    var bad: Array = []
    for pp in people:
        if not is_instance_valid(pp) or not (pp is Townsfolk):
            continue
        var tf: Townsfolk = pp
        if not SPOT_ROLES.has(tf.role) or festival or not tf._route.is_empty():
            continue                           # someone on their way somewhere is not standing on their spot
        var spot: Vector3 = tf.global_position
        if not tf.stops.is_empty():
            spot = tf.stops[0][0]
        for o in _objs:
            var op: Vector3 = o[0]
            var gap := Vector2(op.x - spot.x, op.z - spot.z).length() - float(o[1])
            if gap < SPOT_CLEAR:
                bad.append([tf.role, spot, snappedf(gap, 0.01), op])
    print("[STANDING-SPOT] ", "OK - all four spots clear of ", _objs.size(), " solid objects" if bad.is_empty() else "FAIL %d" % bad.size())
    for b in bad:
        push_error("STANDING-SPOT: %s's spot %s has furniture %.2f m from it (needs %.1f) at %s" % [b[0], b[1], b[2], SPOT_CLEAR, b[3]])
    return bad

## brief B2: the post is somewhere men stand all night - a fire in an iron basket on each side and a bench
var _post_spots: Array = []          # [spot, yaw] for the three who keep the door: two at the bar, one warming
var _post_turn := 0

func _post_comforts(post: Vector3, fwd: Vector3, side: Vector3, pg: float) -> void:
    var iron := _iron()
    var flame := StandardMaterial3D.new()
    flame.albedo_color = Color(1.0, 0.55, 0.15)
    flame.emission_enabled = true
    flame.emission = Color(1.0, 0.45, 0.10)
    flame.emission_energy_multiplier = 3.0
    for sgn: float in [-1.0, 1.0]:
        var p := post + side * (5.0 * sgn) - fwd * 1.2
        p.y = height_at(p.x, p.z)
        for leg in 3:
            var a := TAU * float(leg) / 3.0
            _box(Vector3(0.07, 0.9, 0.07), p + Vector3(cos(a) * 0.22, 0.45, sin(a) * 0.22), iron, 0.0)
        _box(Vector3(0.62, 0.16, 0.62), p + Vector3(0, 0.95, 0), iron, 0.0)
        var cm := CylinderMesh.new()
        cm.top_radius = 0.02
        cm.bottom_radius = 0.24
        cm.height = 0.55
        var fl := MeshInstance3D.new()
        fl.mesh = cm
        fl.material_override = flame
        fl.position = p + Vector3(0, 1.3, 0)
        add_child(fl)
        var l := OmniLight3D.new()
        l.light_color = Color(1.0, 0.62, 0.30)
        l.light_energy = 1.3
        l.omni_range = 9.0
        l.position = p + Vector3(0, 1.6, 0)
        add_child(l)
        _objs.append([p, 0.6])
    var bench := post - side * 5.2 + fwd * 1.3
    bench.y = height_at(bench.x, bench.z)
    _bench(bench, side)

## the watch changes: each in turn takes the warm place by the fire
func _post_relief() -> void:
    var men: Array = people.filter(func(p): return is_instance_valid(p) and p.has_meta("scar_guard"))
    if men.size() < 3 or _post_spots.size() < 3:
        return
    _post_turn += 1
    for i in 3:
        var g: Townsfolk = men[i]
        var s: Array = _post_spots[(i + _post_turn) % 3]
        g.stay = false
        g.face_yaw = float(s[1])
        g.stops = [[s[0], Vector3.ZERO, 100000.0]]
        g._stop_i = 0
        g._route = []
        g._wait = 0.0
    if _post_turn % 3 == 1:
        chronicle_line("The watch changes at the guild post. Somebody else gets the fire.", "town")

## ---------------------------------------------------------------- A3 fields
func _in_field(p: Vector3, pad: float) -> bool:
    for f in _fields:
        var c: Vector3 = f[0]
        var fw: Vector3 = f[1]
        var sd: Vector3 = f[2]
        var d := p - c
        if absf(d.dot(sd)) < float(f[3]) + pad and absf(d.dot(fw)) < float(f[4]) + pad:
            return true
    return false

## Mr E 15 Dec: farms stood in the forests, on the roads and beside the bandit camps. Fields are laid out before
## the valley (its forests, camps and roads), so the valley's plan is written down here and the fields keep clear of it.
## [centre x, centre z, radius]: the four woods, the camps, and the corridors of the valley roads and hamlets.
const FOREST_ZONES := [[-258.0, 45.0, 62.0, 330], [-175.0, -205.0, 62.0, 300], [268.0, 0.0, 52.0, 220], [140.0, 245.0, 55.0, 190]]
const CAMP_SPOTS := [[-270.0, -150.0], [-150.0, -250.0], [262.0, -120.0], [262.0, 200.0]]
const ROAD_KEEPOUT := [[0.0, 170.0, 24.0], [0.0, 200.0, 24.0], [0.0, 230.0, 24.0], [-78.0, 200.0, 48.0], [212.0, 70.0, 48.0],
    [28.0, 242.0, 42.0], [-88.0, -178.0, 38.0], [-60.0, 120.0, 30.0], [88.0, 196.0, 40.0], [88.0, -158.0, 34.0]]

func _valley_keepout(q: Vector3) -> bool:
    for z in FOREST_ZONES:
        if Vector2(q.x - float(z[0]), q.z - float(z[1])).length() < float(z[2]) + 24.0:
            return true
    for c in CAMP_SPOTS:
        if Vector2(q.x - float(c[0]), q.z - float(c[1])).length() < 80.0:
            return true
    for r in ROAD_KEEPOUT:
        if Vector2(q.x - float(r[0]), q.z - float(r[1])).length() < float(r[2]):
            return true
    return false

func _field_ok(c: Vector3, fw: Vector3, sd: Vector3, hw: float, hd: float) -> bool:
    if _valley_keepout(c):
        return false
    var lo := 1e9
    var hi := -1e9
    for i in range(-2, 3):
        for j in range(-2, 3):
            var q := c + sd * (hw * float(i) / 2.0) + fw * (hd * float(j) / 2.0)
            if not is_clear(q, 1.2):
                return false
            if road_dist(q) < 2.5 or _in_field(q, 3.0):
                return false
            if _scar != Vector3.ZERO and q.distance_to(Vector3(_scar.x, q.y, _scar.z)) < 75.0:
                return false
            var h := height_at(q.x, q.z)
            lo = minf(lo, h)
            hi = maxf(hi, h)
    return hi - lo < 4.0 and hi < 26.0

func _ground_patch(c: Vector3, fw: Vector3, sd: Vector3, hw: float, hd: float, mat: Material) -> void:
    var nx := int(hw * 2.0)
    var nz := int(hd * 2.0)
    var verts := PackedVector3Array()
    var uvs := PackedVector2Array()
    var idx := PackedInt32Array()
    for j in range(nz + 1):
        for i in range(nx + 1):
            var q := c + sd * (-hw + float(i) * hw * 2.0 / float(nx)) + fw * (-hd + float(j) * hd * 2.0 / float(nz))
            verts.append(Vector3(q.x, height_at(q.x, q.z) + 0.06, q.z))
            uvs.append(Vector2(float(i), float(j)) * 0.5)
    for j in range(nz):
        for i in range(nx):
            var a := j * (nx + 1) + i
            idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
    var arr := []
    arr.resize(Mesh.ARRAY_MAX)
    arr[Mesh.ARRAY_VERTEX] = verts
    arr[Mesh.ARRAY_TEX_UV] = uvs
    arr[Mesh.ARRAY_INDEX] = idx
    var m := ArrayMesh.new()
    m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
    var st := SurfaceTool.new()
    st.create_from(m, 0)
    st.generate_normals()
    var mi := MeshInstance3D.new()
    mi.mesh = st.commit()
    mi.material_override = mat
    add_child(mi)

func _build_fields() -> void:
    if not _wall_info.has("ax"):
        return
    var ax: float = float(_wall_info["ax"])
    var az: float = float(_wall_info["az"])
    var rng := RandomNumberGenerator.new()
    rng.seed = 515
    var soil: StandardMaterial3D = (_mat.get("MI_Dirt") as StandardMaterial3D).duplicate()
    soil.albedo_color = Color(0.55, 0.42, 0.30)
    soil.cull_mode = BaseMaterial3D.CULL_DISABLED
    var wheat_mesh := _mesh_of(NATURE + "Grass_Wispy_Tall.gltf")
    var wheat := StandardMaterial3D.new()
    wheat.albedo_color = Color(0.86, 0.70, 0.32)
    wheat.roughness = 0.9
    wheat.cull_mode = BaseMaterial3D.CULL_DISABLED
    var veg_mesh := _mesh_of(NATURE + "Plant_1.gltf")
    var fence_mesh := _mesh_of(MKPROPS + "Prop_WoodenFence_Single.gltf")
    var fence_len := 2.0
    if fence_mesh:
        var fa := fence_mesh.get_aabb()
        fence_len = maxf(fa.size.x, fa.size.z)
    var tries := 0
    while _fields.size() < 8 and tries < 600:
        tries += 1
        var a := rng.randf() * TAU
        var e := rng.randf_range(1.12, 1.75)
        var c := Vector3(cos(a) * ax * e, 0, sin(a) * az * e)
        var yaw := a + (PI * 0.5 if rng.randf() < 0.5 else 0.0)
        var fw := Vector3(sin(yaw), 0, cos(yaw))
        var sd := Vector3(-fw.z, 0, fw.x)
        var hw := rng.randf_range(10.0, 16.0)
        var hd := rng.randf_range(8.0, 12.0)
        if not _field_ok(c, fw, sd, hw, hd):
            continue
        var is_wheat := _fields.size() % 3 != 2
        _fields.append([c, fw, sd, hw, hd])
        _ground_patch(c, fw, sd, hw, hd, soil)
        # crop rows along the long side
        var mesh: Mesh = wheat_mesh if is_wheat else veg_mesh
        if mesh:
            var xs: Array[Transform3D] = []
            var row := -hd + 1.0
            while row < hd - 0.8:
                var col := -hw + 0.8
                while col < hw - 0.6:
                    var q := c + sd * (col + rng.randf_range(-0.12, 0.12)) + fw * row
                    var sc := rng.randf_range(0.26, 0.34) if is_wheat else rng.randf_range(0.30, 0.42)
                    var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * (1.25 if is_wheat else 1.0), sc))
                    xs.append(Transform3D(b, Vector3(q.x, height_at(q.x, q.z) + 0.05, q.z)))
                    col += 0.42 if is_wheat else 0.9
                row += 1.1
            var mm := MultiMesh.new()
            mm.transform_format = MultiMesh.TRANSFORM_3D
            mm.mesh = mesh
            mm.instance_count = xs.size()
            for i in range(xs.size()):
                mm.set_instance_transform(i, xs[i])
            var mmi := MultiMeshInstance3D.new()
            mmi.multimesh = mm
            if is_wheat:
                mmi.material_override = wheat
            mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            mmi.visibility_range_end = 320.0
            add_child(mmi)
        # fence round it, a gap on the side nearest town for the gate
        if fence_mesh:
            var fx: Array[Transform3D] = []
            var corners := [[-1.0, -1.0, 1.0, -1.0], [1.0, -1.0, 1.0, 1.0], [1.0, 1.0, -1.0, 1.0], [-1.0, 1.0, -1.0, -1.0]]
            var to_town := -c.normalized()
            for cr in corners:
                var p0 := c + sd * (hw * float(cr[0])) + fw * (hd * float(cr[1]))
                var p1 := c + sd * (hw * float(cr[2])) + fw * (hd * float(cr[3]))
                var L := p0.distance_to(p1)
                var dirv := (p1 - p0) / L
                var outward := ((p0 + p1) * 0.5 - c).normalized()
                var gate_side := outward.dot(to_town) > 0.7
                var n := int(L / fence_len)
                for k in range(n):
                    if gate_side and absf(float(k) - float(n) * 0.5) < 1.0:
                        continue
                    var q := p0 + dirv * (fence_len * (float(k) + 0.5))
                    var b := Basis(Vector3.UP, atan2(dirv.z, -dirv.x) * -1.0)
                    if absf(dirv.x) < absf(dirv.z):
                        b = Basis(Vector3.UP, PI * 0.5)
                    b = Basis(Vector3.UP, atan2(dirv.x, dirv.z) - PI * 0.5)
                    fx.append(Transform3D(b, Vector3(q.x, height_at(q.x, q.z), q.z)))
                    fence_solid(q, b.get_euler().y)
            var fmm := MultiMesh.new()
            fmm.transform_format = MultiMesh.TRANSFORM_3D
            fmm.mesh = fence_mesh
            fmm.instance_count = fx.size()
            for i in range(fx.size()):
                fmm.set_instance_transform(i, fx[i])
            var fmi := MultiMeshInstance3D.new()
            fmi.multimesh = fmm
            add_child(fmi)
        _objs.append([c, sqrt(hw * hw + hd * hd)])

## A farmstead beside some of the fields: farmhouse, barn, haystacks, a cart,
## and a track to the nearest road. Farmers work here.
func _nearest_road_point(p: Vector3) -> Vector3:
    var best := Vector3.ZERO
    var bd := 1e9
    for sg in _road_segs:
        if float(sg[2]) < 3.0:
            continue
        var a: Vector3 = sg[0]
        var b: Vector3 = sg[1]
        var ab := Vector2(b.x - a.x, b.z - a.z)
        var ap := Vector2(p.x - a.x, p.z - a.z)
        var t := 0.0
        if ab.length_squared() > 0.001:
            t = clampf(ap.dot(ab) / ab.length_squared(), 0.0, 1.0)
        var q := a.lerp(b, t)
        var d := Vector2(q.x - p.x, q.z - p.z).length()
        if d < bd:
            bd = d
            best = q
    return best

## a farm track that would run into the town wall ends short of it instead
func _stop_at_wall(from: Vector3, to: Vector3) -> Array[Vector3]:
    var flat := Vector2(to.x - from.x, to.z - from.z)
    var steps := maxi(1, int(flat.length()))
    var end := from
    for i in range(1, steps + 1):
        var q := from.lerp(to, float(i) / float(steps))
        var hit := false
        for piece: Array in _wall_solid:
            var w: Vector3 = piece[0]
            if Vector2(w.x - q.x, w.z - q.z).length_squared() < 16.0:
                hit = true
                break
        if hit:
            break
        end = q
    var out: Array[Vector3] = [from, from.lerp(end, 0.5), end]
    return out

func _build_farms() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 616
    var hay := StandardMaterial3D.new()
    hay.albedo_color = Color(0.85, 0.70, 0.36)
    hay.roughness = 1.0
    for f in _fields:
        if farms.size() >= 3:
            break
        var c: Vector3 = f[0]
        var fw: Vector3 = f[1]
        var sd: Vector3 = f[2]
        for sgn in [1.0, -1.0]:
            var hp: Vector3 = c + sd * (float(f[3]) + 11.0) * float(sgn)
            var ok := true
            for t in [hp, hp + fw * 8.0, hp - fw * 8.0]:
                var tv: Vector3 = t
                if not is_clear(tv, 5.0) or road_dist(tv) < 4.0 or _in_field(tv, 2.0):
                    ok = false
            if not ok:
                continue
            var road := _nearest_road_point(hp)
            var to_road := (road - hp)
            to_road.y = 0.0
            to_road = to_road.normalized()
            var house_path: String = String(HOUSES["d"]["path"])
            var h: Node3D = (load(house_path) as PackedScene).instantiate()
            var house_pos := hp + fw * 5.0
            h.position = Vector3(house_pos.x, height_at(house_pos.x, house_pos.z), house_pos.z)
            h.rotation.y = atan2(to_road.x, to_road.z)
            add_child(h)
            _dress(h, "green")
            var barn: Node3D = (load(String(HOUSES["lm_granary"]["path"])) as PackedScene).instantiate()
            var barn_pos := hp - fw * 7.0
            barn.position = Vector3(barn_pos.x, height_at(barn_pos.x, barn_pos.z), barn_pos.z)
            barn.rotation.y = atan2(to_road.x, to_road.z)
            add_child(barn)
            _dress(barn, "red")
            if not is_instance_valid(_granary_node):
                _granary_node = barn    # S187: the town's only granary when the mill hex has no room for one
            # haystacks
            for k in range(4):
                var sp := hp + sd * (float(sgn) * rng.randf_range(6.0, 9.0)) + fw * rng.randf_range(-8.0, 8.0)
                var stack := MeshInstance3D.new()
                var cm := CylinderMesh.new()
                cm.top_radius = 0.3
                cm.bottom_radius = 1.4
                cm.height = 2.4
                stack.mesh = cm
                stack.material_override = hay
                stack.position = Vector3(sp.x, height_at(sp.x, sp.z) + 1.1, sp.z)
                add_child(stack)
            var cart := hp + to_road * 6.0 + fw * 2.0
            # SV-211-E: farmyard wagon - supply crates.
            var _wag_c2 := _spawn_raw(MKPROPS, "Prop_Wagon", Vector3(cart.x, height_at(cart.x, cart.z), cart.z), rng.randf() * TAU, 0.75, true)
            _attach_wagon_cargo(_wag_c2, "supply")
            var door := house_pos + to_road * (_depth_of("d") * 0.5 + 1.4)
            _road_strip(_stop_at_wall(door, road), 3.0, true)
            _objs.append([hp, 14.0])
            farms.append(hp)
            _farm_frames.append([hp, fw, sd, float(sgn), to_road])
            _sites.append({"landmark": "farm", "door": door, "door_in": door - to_road * 1.8, "pos": door})
            break

## ---------------------------------------------------------------- A4 animals
## Quaternius Farm Animals (converted from .blend, every action kept) and
## GobKit duck/corgi/fox. Real sizes: the source files are all over the place
## (a 9 m cow, a 400 m duck), so each gets a scale to a real body length.
const ANIMALS := {
    "Cow":   ["res://assets/animals/Cow.glb", 0.25, 0.9],
    "Horse": ["res://assets/animals/Horse.glb", 0.27, 1.1],
    "Pig":   ["res://assets/animals/Pig.glb", 0.145, 0.8],
    "Sheep": ["res://assets/animals/Sheep.glb", 0.22, 0.8],
    "Llama": ["res://assets/animals/Llama.glb", 0.36, 0.9],
    "Pug":   ["res://assets/animals/Pug.glb", 0.17, 1.4],
    "Duck":  ["res://assets/animals/Duck.glb", 0.0019, 0.5],
    "Corgi": ["res://assets/animals/Corgi.glb", 0.0019, 1.5],
    "Fox":   ["res://assets/animals/uaa/Fox.gltf", 0.17, 1.3],    # S108: UAA (System 11) replaces GobKit Red
    # S108 System 11 - Quaternius Ultimate Animated Animals (CC0), scale = real body length / mesh length
    "Alpaca": ["res://assets/animals/uaa/Alpaca.gltf", 0.33, 0.9],
    "Bull":   ["res://assets/animals/uaa/Bull.gltf", 0.32, 0.8],
    "Donkey": ["res://assets/animals/uaa/Donkey.gltf", 0.38, 0.9],
    "Deer":   ["res://assets/animals/uaa/Deer.gltf", 0.39, 1.3],
    "Stag":   ["res://assets/animals/uaa/Stag.gltf", 0.41, 1.2],
    "Wolf":   ["res://assets/animals/uaa/Wolf.gltf", 0.27, 1.4],
    "Husky":  ["res://assets/animals/uaa/Husky.gltf", 0.28, 1.5],
    "Shiba":  ["res://assets/animals/uaa/ShibaInu.gltf", 0.22, 1.4],
    "Foal":  ["res://assets/animals/Horse.glb", 0.17, 0.9],
    "Penguin":  ["res://assets/animals/Penguin.glb", 0.73, 0.8],
    "Lamb":     ["res://assets/animals/Sheep.glb", 0.126, 1.0],
    "HuskyPup": ["res://assets/animals/uaa/Husky.gltf", 0.20, 1.5],
    "Fawn":     ["res://assets/animals/uaa/Deer.gltf", 0.187, 1.3],
    "PolarCub": ["res://assets/animals/PolarBear.glb", 0.75, 0.9],
    "Drake":    ["res://addons/quaternius_monsters/Dragon.glb", 0.23, 1.6],
    "Hen":   ["proc:hen", 1.0, 0.7],
    "Cat":   ["proc:cat", 1.0, 0.9],
}
var _flock_pens := []         # [centre, fw, sd, hw, hd] of each sheep pen (D5 sheepdogs)
var _paddock := []            # [centre, fw, sd] of the horse paddock

func _animal(kind: String, c: Vector3, fw: Vector3, sd: Vector3, hw: float, hd: float, at: Vector3, float_y := INF) -> void:
    var a := Animal.new()
    var d: Array = ANIMALS[kind]
    a.model = d[0]
    a.scale_f = float(d[1])
    a.speed = float(d[2])
    a.town = self
    a.kind = kind
    a.centre = c
    a.fwd = fw
    a.side = sd
    a.hw = hw
    a.hd = hd
    a.float_y = float_y
    if float_y == INF:
        at = keep_walkable(at)            # never start inside a stall or a house
    a.position = Vector3(at.x, float_y if float_y != INF else height_at(at.x, at.z), at.z)
    a.rotation.y = randf() * TAU
    a.name = kind
    add_child(a)
    animals.append(a)

func _pen(c: Vector3, fw: Vector3, sd: Vector3, hw: float, hd: float, gate_dir: Vector3) -> void:
    # SV-175 MultiMesh: one MM per pen (was ~30 draw calls / pen -> 1)
    var _pen_fence_mesh := _mesh_of(MKPROPS + "Prop_WoodenFence_Single.gltf")
    var _pen_fx: Array[Transform3D] = []
    var corners := [[-1.0, -1.0, 1.0, -1.0], [1.0, -1.0, 1.0, 1.0], [1.0, 1.0, -1.0, 1.0], [-1.0, 1.0, -1.0, -1.0]]
    for cr in corners:
        var p0 := c + sd * (hw * float(cr[0])) + fw * (hd * float(cr[1]))
        var p1 := c + sd * (hw * float(cr[2])) + fw * (hd * float(cr[3]))
        var L := p0.distance_to(p1)
        var dirv := (p1 - p0) / L
        var outward := ((p0 + p1) * 0.5 - c).normalized()
        var gate_side := outward.dot(gate_dir) > 0.7
        var n := int(L / 2.0)
        for k in range(n):
            if gate_side and absf(float(k) - float(n) * 0.5) < 0.6:
                continue
            var q := p0 + dirv * (2.0 * (float(k) + 0.5))
            var _pen_b := Basis(Vector3.UP, atan2(dirv.x, dirv.z) - PI * 0.5)
            _pen_fx.append(Transform3D(_pen_b, Vector3(q.x, height_at(q.x, q.z), q.z)))
            fence_solid(q, atan2(dirv.x, dirv.z) - PI * 0.5)
    if _pen_fence_mesh and not _pen_fx.is_empty():
        var _pen_mm := MultiMesh.new()
        _pen_mm.transform_format = MultiMesh.TRANSFORM_3D
        _pen_mm.mesh = _pen_fence_mesh
        _pen_mm.instance_count = _pen_fx.size()
        for i in range(_pen_fx.size()):
            _pen_mm.set_instance_transform(i, _pen_fx[i])
        var _pen_mmi := MultiMeshInstance3D.new()
        _pen_mmi.multimesh = _pen_mm
        add_child(_pen_mmi)
    # trough + hay inside
    var tr := c + sd * (hw - 1.2) + fw * (hd - 1.4)
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    wood.albedo_color = Color(0.5, 0.38, 0.27)
    # SV-176 e6: the trough body is 1.8x0.45x0.6 at Y=base+0.22, so its TOP
    # face is at Y=base+0.445. The water body (1.6x0.03x0.42) was at
    # Y=base+0.43, which put its TOP face at Y=base+0.445 - EXACTLY the
    # trough's rim height. Identical Y's co-planar faces z-fight, which is
    # the "water glitching in pen troughs" Mr E has been reporting: the
    # painted water surface and the wood rim flicker against each other
    # whenever the camera moves. Dropping the water box by 3 cm puts its
    # top at base+0.415, well under the rim so the wood frames the water
    # from above as intended. Still above the trough interior floor
    # (base+0.22-0.225=base-0.005), so water remains visible.
    _box(Vector3(1.8, 0.45, 0.6), Vector3(tr.x, height_at(tr.x, tr.z) + 0.22, tr.z), wood, atan2(sd.x, sd.z))
    var wtr := StandardMaterial3D.new()
    wtr.albedo_color = Color(0.15, 0.3, 0.38)
    wtr.roughness = 0.1
    _box(Vector3(1.6, 0.03, 0.42), Vector3(tr.x, height_at(tr.x, tr.z) + 0.40, tr.z), wtr, atan2(sd.x, sd.z))
    _pens.append(c)

func _spawn_animals() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 7070
    # one pen per farmstead, on the far side from the house's road
    var herds := [["Cow", 4], ["Sheep", 6], ["Pig", 4]]
    # SV-176 e5: the pen is 8x6, half-diagonal sqrt(64+36) = 10 m. The old
    # checks used radius 6 m, which was inside the pen itself - so a pen's
    # footprint could land right under a house, and Mr E has seen one
    # fenced around a building. Use 10 m (the pen's actual footprint) for
    # every placement gate, and re-check the FALLBACK position too: when
    # the first slot (21 m to one side of the farmhouse) failed, the old
    # path trusted `hp - to_road * 16.0` without re-running is_clear, so
    # the fallback could still fence a house. Now the fallback is checked
    # the same way, and the pen is skipped if neither slot is clear.
    var hw := 8.0
    var hd := 6.0
    var pen_r := sqrt(hw * hw + hd * hd)        # ~10 m, matches the pen
    for i in range(_farm_frames.size()):
        var ff: Array = _farm_frames[i]
        var hp: Vector3 = ff[0]
        var fw: Vector3 = ff[1]
        var sd: Vector3 = ff[2]
        var sg: float = float(ff[3])
        var to_road: Vector3 = ff[4]
        var pc := hp + sd * (sg * 21.0)          # clear of the farmhouse wall
        if not is_clear(pc, pen_r) or _in_house(pc, pen_r) or _in_field(pc, pen_r) or road_dist(pc) < pen_r:
            pc = hp - to_road * 16.0
        if not is_clear(pc, pen_r) or _in_house(pc, pen_r) or _in_field(pc, pen_r) or road_dist(pc) < pen_r \
                or river_dist(pc.x, pc.z) < RIVER_W + RIVER_BANK + 10.0:
            continue
        _pen(pc, fw, sd, hw, hd, (hp - pc).normalized())
        _objs.append([pc, 10.0])
        var hk: Array = herds[i % herds.size()]
        var hm := Animal.HerdMind.new()
        hm.centre = pc
        hm.fwd = fw
        hm.side = sd
        hm.hw = hw - 1.4
        hm.hd = hd - 1.4
        hm.start()
        _herds.append(hm)
        if String(hk[0]) == "Sheep":
            _flock_pens.append([pc, fw, sd, hw - 1.4, hd - 1.4, hm])
        for k in range(int(hk[1])):
            var at := pc + sd * rng.randf_range(-hw + 1.5, hw - 1.5) + fw * rng.randf_range(-hd + 1.5, hd - 1.5)
            _animal(String(hk[0]), pc, fw, sd, hw - 1.4, hd - 1.4, at)
            (animals[animals.size() - 1] as Animal).herd = hm
    # horses + llamas grazing loose in the meadow by the first farm (a paddock)
    if not _farm_frames.is_empty():
        var hp0: Vector3 = _farm_frames[0][0]
        var out := Vector3(hp0.x, 0, hp0.z).normalized()
        var pd := hp0 + out * 34.0
        if river_dist(pd.x, pd.z) < RIVER_W + RIVER_BANK + 16.0:
            pd = hp0 - out * 30.0 + Vector3(-out.z, 0, out.x) * 26.0
        if road_dist(pd) > 12.0 and not _in_field(pd, 10.0) and river_dist(pd.x, pd.z) > RIVER_W + RIVER_BANK + 16.0:
            var pfw := out
            var psd := Vector3(-out.z, 0, out.x)
            _pen(pd, pfw, psd, 13.0, 10.0, -out)
            _paddock = [pd, pfw, psd]
            var pm := Animal.HerdMind.new()
            pm.centre = pd
            pm.fwd = pfw
            pm.side = psd
            pm.hw = 11.5
            pm.hd = 8.5
            pm.start()
            _herds.append(pm)
            _paddock.append(pm)
            _objs.append([pd, 16.0])
            for k in range(3):
                _animal("Horse", pd, pfw, psd, 11.5, 8.5, pd + psd * rng.randf_range(-8, 8) + pfw * rng.randf_range(-6, 6))
                (animals[animals.size() - 1] as Animal).herd = pm
            for k in range(2):
                _animal("Llama", pd, pfw, psd, 11.5, 8.5, pd + psd * rng.randf_range(-8, 8) + pfw * rng.randf_range(-6, 6))
                (animals[animals.size() - 1] as Animal).herd = pm
            for kk in ["Donkey", "Alpaca", "Bull"]:      # S108 System 11: UAA stock in the paddock
                _animal(kk, pd, pfw, psd, 11.5, 8.5, pd + psd * rng.randf_range(-8, 8) + pfw * rng.randf_range(-6, 6))
                (animals[animals.size() - 1] as Animal).herd = pm
    # ducks on the slow water, a little flotilla at a few spots
    for xx in [-80.0, 12.0, 95.0, -150.0]:
        var x: float = float(xx)
        var rz := river_z(x)
        var c := Vector3(x, 0, rz)
        for k in range(rng.randi_range(3, 5)):
            _animal("Duck", c, Vector3(0, 0, 1), Vector3(1, 0, 0), 9.0, RIVER_W * 0.55,
                    c + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-2, 2)), WATER_Y + 0.02)
    # dogs about town: round the square and the streets near it
    if _market_pos != Vector3.ZERO:
        for k in range(4):
            var kind: String = ["Pug", "Corgi", "Husky", "Shiba"][k % 4]   # S108: UAA dogs join the square
            _animal(kind, _market_pos, Vector3(0, 0, 1), Vector3(1, 0, 0), 9.0, 9.0,
                    _market_pos + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)))
            (animals[animals.size() - 1] as Animal).follow = true
    # a fox at the edge of the lumber mill's woods
    if landmarks.has("lm_sawmill"):
        var sw: Vector3 = landmarks["lm_sawmill"][0]
        var fc := sw + Vector3(-18, 0, 30)
        _animal("Fox", fc, Vector3(0, 0, 1), Vector3(1, 0, 0), 10.0, 8.0, fc)
        # S108 System 11: deer and a stag graze the same woods' edge, a lone wolf further out
        var dc := sw + Vector3(-30, 0, 44)
        # Mr E 16 Dec: this meadow lay in the river channel and the herd grazed under water
        var away := signf(dc.z - river_z(dc.x))
        while river_dist(dc.x, dc.z) < RIVER_W + 15.0:
            dc.z += 3.0 * (away if away != 0.0 else 1.0)
        for kk in ["Deer", "Deer", "Stag"]:
            _animal(kk, dc, Vector3(0, 0, 1), Vector3(1, 0, 0), 12.0, 9.0, dc + Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-6, 6)))
        var wc := sw + Vector3(-48, 0, 62)
        _animal("Wolf", wc, Vector3(0, 0, 1), Vector3(1, 0, 0), 12.0, 10.0, wc)
    # birds: flocks that wheel and migrate over the valley, crows over the scar (D20c)
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color(0.08, 0.08, 0.1)
    dark.cull_mode = BaseMaterial3D.CULL_DISABLED
    var spots := [[Vector3(0, 42, 0), 70.0, 6], [Vector3(-160, 34, 70), 40.0, 4], [_scar + Vector3(0, 24, 0), 22.0, 5]]
    for sp in spots:
        _add_flock(sp[0] as Vector3, float(sp[1]) * 0.8, int(sp[2]), 1.4, dark, rng)
    _spawn_more_animals(dark)

## D5: hens in a fenced run by each farmhouse, a sheepdog walking the edge of
## each flock, more horses and a foal in the paddock, cats about the streets,
## crows wheeling over the fields. Own rng so the older herds stay where they were.
func _spawn_more_animals(dark: StandardMaterial3D) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 5055
    for i in range(_farm_frames.size()):
        var ff: Array = _farm_frames[i]
        var hp: Vector3 = ff[0]
        var fw: Vector3 = ff[1]
        var sd: Vector3 = ff[2]
        var sg: float = float(ff[3])
        var to_road: Vector3 = ff[4]
        var run := Vector3.INF
        # (the farm's own yard is in _objs, so is_clear() refuses all of it: test
        # the footprints, the other pens, the fields, the road and the river instead)
        for cand in [hp - sd * (sg * 13.0), hp + fw * 13.0, hp - fw * 13.0, hp - to_road * 13.0,
                     hp - sd * (sg * 17.0), hp + fw * 17.0, hp - fw * 17.0, hp - to_road * 17.0]:
            var cv: Vector3 = cand
            var near_pen := false
            for pc in _pens:
                if Vector2(cv.x - (pc as Vector3).x, cv.z - (pc as Vector3).z).length() < 15.0:
                    near_pen = true
            if not near_pen and not _in_field(cv, 4.0) and road_dist(cv) > 6.0 \
                    and river_dist(cv.x, cv.z) > RIVER_W + RIVER_BANK + 5.0 and solid_at(cv, 6.5).is_empty():
                run = cv
                break
        if run == Vector3.INF:
            continue
        _pen(run, fw, sd, 3.5, 3.0, (hp - run).normalized())
        _objs.append([run, 5.0])
        for k in range(rng.randi_range(5, 7)):
            _animal("Hen", run, fw, sd, 2.7, 2.2, run + sd * rng.randf_range(-2.4, 2.4) + fw * rng.randf_range(-1.9, 1.9))
    # a sheepdog with every flock, working the fence line
    for fp in _flock_pens:
        var c: Vector3 = fp[0]
        _animal("Corgi", c, fp[1], fp[2], float(fp[3]), float(fp[4]), c + (fp[2] as Vector3) * float(fp[3]))
        var sdog := animals[animals.size() - 1] as Animal
        sdog.edge = true
        if fp.size() > 5 and fp[5] != null:      # D20c: work the flock, not the fence
            sdog.herd = fp[5]
            sdog.orbit = true
    # the paddock: two more horses and a foal (five grown horses in all)
    if not _paddock.is_empty():
        var pd: Vector3 = _paddock[0]
        var pfw: Vector3 = _paddock[1]
        var psd: Vector3 = _paddock[2]
        var pm2 = _paddock[3] if _paddock.size() > 3 else null
        for kind in ["Horse", "Horse", "Foal"]:
            _animal(String(kind), pd, pfw, psd, 11.5, 8.5, pd + psd * rng.randf_range(-8, 8) + pfw * rng.randf_range(-6, 6))
            if pm2 != null:
                (animals[animals.size() - 1] as Animal).herd = pm2
    # cats about the streets and doorsteps inside the town
    if _market_pos != Vector3.ZERO:
        var cats := 0
        var tries := 0
        while cats < 8 and tries < 600:
            tries += 1
            var a := rng.randf() * TAU
            var r := rng.randf_range(16.0, 62.0)
            var p := _market_pos + Vector3(cos(a) * r, 0.0, sin(a) * r)
            if road_dist(p) > 3.5 or not solid_at(p, 1.2).is_empty() or river_dist(p.x, p.z) < RIVER_W + RIVER_BANK + 3.0:
                continue
            _animal("Cat", p, Vector3(0, 0, 1), Vector3(1, 0, 0), 4.0, 4.0, p)
            cats += 1
    # crows over the fields - a small flock each (D20c)
    var fi := 0
    for f in _fields:
        if fi >= 5:
            break
        fi += 1
        var fc: Vector3 = f[0]
        var top := fc + Vector3(0, height_at(fc.x, fc.z) + 15.0, 0)
        var rad := 8.0 + maxf(float(f[3]), float(f[4])) * 0.35
        _add_flock(top, rad * 0.85, 3, 1.3, dark, rng)

## D20c: a flock of birds wheels AND migrates together - one shared centre that
## ambles between waypoints (they travel as a group), one shared turn direction
## (they bank the same way), and each bird a small angle offset so they bunch into
## a loose knot instead of spreading evenly round a ring.
func _add_flock(home: Vector3, rad: float, n: int, scl: float, dark: StandardMaterial3D, rng: RandomNumberGenerator) -> void:
    var w := rng.randf_range(0.14, 0.26) * (1.0 if rng.randf() < 0.5 else -1.0)
    var fl := {"home": home, "centre": home, "to": home, "t": 0.0, "w": w,
               "phase": rng.randf() * TAU, "r": maxf(4.0, rad), "span": maxf(6.0, rad * 0.7), "moved": 0.0}
    _flocks.append(fl)
    for k in range(n):
        var b := _make_bird(dark, scl)
        add_child(b)
        _birds.append([b, fl, rng.randf_range(-rad * 0.16, rad * 0.16), rng.randf_range(-0.7, 0.7), rng.randf() * TAU])

func _make_bird(dark: StandardMaterial3D, scl: float) -> Node3D:
    var b := Node3D.new()
    for side_s in [-1.0, 1.0]:
        var wing := MeshInstance3D.new()
        var wm := BoxMesh.new()
        wm.size = Vector3(0.55, 0.03, 0.22)
        wing.mesh = wm
        wing.material_override = dark
        wing.position = Vector3(0.28 * float(side_s), 0, 0)
        b.add_child(wing)
    var body := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(0.12, 0.1, 0.35)
    body.mesh = bm
    body.material_override = dark
    b.add_child(body)
    b.scale = Vector3.ONE * scl
    return b

## ---------------------------------------------------------------- fishing
## Timber docks on the town bank, a fisher on each. Fishing rules are in
## scripts/fishing.gd, the visible cast/bite/reel in scripts/angler.gd.
const DOCK_Y := 0.35

func river_z(x: float) -> float:
    var best := 1e9
    var bz := 0.0
    var z := 40.0
    while z < 240.0:
        var d := river_dist(x, z)
        if d < best:
            best = d
            bz = z
        z += 0.5
    return bz

func _build_docks() -> void:
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    wood.uv1_scale = Vector3(0.35, 0.35, 0.35)
    wood.albedo_color = Color(0.55, 0.42, 0.30)
    for xx in [-30.0, 34.0]:
        var x: float = float(xx)
        var rz := river_z(x)
        var land := Vector3(x, 0, rz - RIVER_W - RIVER_BANK - 1.5)
        var end := Vector3(x, 0, rz - RIVER_W * 0.25)
        if not is_clear(land, 2.0):
            land.x += 8.0
            end.x += 8.0
        var fw := Vector3(0, 0, 1)
        var L := end.z - land.z
        var mid := (land + end) * 0.5
        _box(Vector3(3.0, 0.22, L), Vector3(mid.x, DOCK_Y, mid.z), wood)
        # planks read as planks: thin dark gaps across the deck
        var gap := StandardMaterial3D.new()
        gap.albedo_color = Color(0.16, 0.11, 0.07)
        var zz := land.z + 0.6
        while zz < end.z:
            _box(Vector3(3.02, 0.03, 0.05), Vector3(mid.x, DOCK_Y + 0.11, zz), gap)
            zz += 0.6
        # piles down into the water, a mooring post at the end
        zz = land.z + 3.0
        while zz <= end.z:
            for sx in [-1.35, 1.35]:
                _box(Vector3(0.28, 3.6, 0.28), Vector3(mid.x + float(sx), DOCK_Y - 1.7, zz), wood)
            zz += 3.0
        _box(Vector3(0.3, 1.2, 0.3), Vector3(end.x + 1.35, DOCK_Y + 0.6, end.z - 0.3), wood)
        # a bucket for the catch, a barrel, and a rowboat tied alongside
        var bp := end - fw * 2.2 + Vector3(-0.9, 0, 0)
        _spawn_raw("res://assets/fishing/", "Bucket_Wooden_1", Vector3(bp.x, DOCK_Y + 0.11, bp.z), 0.0, PROP_SCALE)
        var bb := end - fw * 4.5 + Vector3(0.95, 0, 0)
        _spawn_raw("res://assets/fishing/", "Barrel", Vector3(bb.x, DOCK_Y + 0.11, bb.z), 0.3, PROP_SCALE)
        var boat_path := "res://assets/fishing/boat_small.gltf"
        if ResourceLoader.exists(boat_path):
            var bt: Node3D = (load(boat_path) as PackedScene).instantiate()
            var boatp := end - fw * 3.0 + Vector3(3.3, 0, 0)
            bt.position = Vector3(boatp.x, WATER_Y - 0.15, boatp.z)
            bt.rotation.y = PI * 0.5
            bt.scale = Vector3.ONE * 0.55
            add_child(bt)
        _objs.append([mid, L * 0.5 + 2.0])
        docks.append([Vector3(end.x, 0, end.z), fw])
        _decks.append([mid.x, 1.5, land.z, end.z, DOCK_Y + 0.11])
    # lily pads drift in the slow water near the banks, away from docks and bridge
    var rng := RandomNumberGenerator.new()
    rng.seed = 909
    for i in range(70):
        var x := rng.randf_range(-260.0, 260.0)
        if absf(x) < 12.0 or absf(x + 30.0) < 8.0 or absf(x - 34.0) < 8.0:
            continue
        var side := -1.0 if rng.randf() < 0.5 else 1.0
        var lp := Vector3(x, 0, river_z(x) + side * rng.randf_range(RIVER_W * 0.55, RIVER_W * 0.95))
        var nm := "waterlily_A" if rng.randf() < 0.5 else "waterlily_B"
        _spawn_raw("res://assets/fishing/", nm, Vector3(lp.x, WATER_Y + 0.02, lp.z), rng.randf_range(0, TAU), rng.randf_range(1.2, 2.2))

func _on_caught(item: Dictionary, who: String) -> void:
    fishing_log.append({"who": who, "id": item.get("id"), "name": item.get("name"),
                        "rarity": item.get("rarity"), "value": item.get("value", 0)})

## Chat / hero entry point (!fish): roll a cast with the hero's luck and lure,
## and if a dock is free play it out there so the stream sees the catch.
var _fish_rng := RandomNumberGenerator.new()      # FX-55: the roll for bone shards and reeds
func go_fish(hero_name: String, luck := 0, lure := 0, hook_bonus := Fishing.DOCK_HAND) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    var res := Fishing.cast_result(rng, luck, lure, hook_bonus)
    if bool(res.get("caught", false)):
        for an in anglers:
            if is_instance_valid(an) and an.state == Angler.S.WAIT and an.forced.is_empty():
                an.forced = res["item"]
                an.who = hero_name
                break
        _on_caught(res["item"], hero_name)
    return res

## D20b: the signals the townsfolk read each frame.
## The first time a body is dressed in plate, the clothing under it is re-cut to fit (up to 1.5 s); after that it is
## kept. Done once here, during start-up, so buying armour mid-stream does not freeze the picture.
func _prewarm_fit() -> void:
    if not UniversalBody.available():
        return
    var t0 := Time.get_ticks_msec()
    for cls in ["knight", "warden", "paladin", "cleric", "ranger", "mage"]:
        for female in [false, true]:
            var b := UniversalBody.hero(cls, female, 1)
            if b == null:
                continue
            add_child(b)
            for tier in [0, 3]:
                UniversalBody.dress(b, {"class": cls, "armour": tier, "cos": {}})
            b.queue_free()
    print("[FIT] armour fit prepared in ", Time.get_ticks_msec() - t0, " ms")

func is_raid_on() -> bool:
    return raids != null and bool(raids._live)

func is_festival() -> bool:
    return festival

## the nearest house a frightened body with no home of its own can duck into -
## a built residential plot's door + just-inside point
func flee_refuge(pos: Vector3) -> Array:
    var best := INF
    var out: Array = []
    for pl in plots:
        if pl.has("back") or pl.has("shop") or pl.has("landmark") or pl.has("special") \
                or pl.get("unbuilt", false) or not pl.has("door"):
            continue
        var d: Vector3 = pl["door"]
        var dist := Vector2(d.x - pos.x, d.z - pos.z).length()
        if dist < best:
            best = dist
            out = [d, pl.get("door_in", Vector3.ZERO)]
    return out

## D20b: a festival now and then draws the town to the square (never during a
## raid or the deep night). Townsfolk._maybe_gather reads is_festival/festival_at.
## D60: tag the line just appended to feed (see feed_tags). `who` = the HEROES the line is
## about, by the name the hub shows; omit it for a line about townsfolk or about nobody.
## The town's own day rides along, taken now, when the line is raised.
func tag_feed(kind: String, who: Array = []) -> void:
    if feed.is_empty():
        return
    var t := {"kind": kind}
    if not who.is_empty():
        t["who"] = who.duplicate()
    if economy:
        t["day"] = int(economy.day)
    var k := str(feed.back())
    feed_tags.erase(k)                  # re-insert: newest last, so the trim below drops the oldest
    feed_tags[k] = t
    while feed_tags.size() > FEED_TAG_MAX:
        feed_tags.erase(feed_tags.keys()[0])

## FX-18 L: rally.gd, bets.gd and retreat.gd all announce through town.feed_line(), which did not
## exist, so every rally / bet / retreat line was silently dropped (has_method false). Wired to the Chronicle.
func feed_line(line: String) -> void:
    if line.is_empty():
        return
    var k := "rally"
    if line.to_lower().contains("bet"):
        k = "town"
    chronicle_line(line, k)
    print("[CHRONICLE-WIRE] ", line.left(80))

func chronicle_line(text: String, kind := "town", who: Array = []) -> void:
    # SV-199-J: chronicle entry sfx (throttled 1s inside AudioBank)
    AudioBank.play_chronicle_entry()
    # SV-178-A4: push a line into the Chronicle with an explicit kind + who. Appends to
    # feed (so snapshot_pub picks it up on the next scan) and raises a tag so the hub's
    # Chronicle categorizes it distinctly rather than falling back to kind_of() keyword
    # matching. No-op on an empty text.
    if text.is_empty():
        return
    feed.append(text)
    tag_feed(kind, who)
    print("FEED ", text)

# ========== SV-191: Jestiny raid UI + ambience helpers ===================
## Called from raids.gd across the Jestiny raid lifecycle. Each helper is a
## best-effort no-op when its dependency isn't present (missing WorldEnvironment,
## missing HUD root), so a partial build still runs clean.

## SV-191-G/S/U: canonical town-centre position (market plaza). Used for her
## phase 3 teleport (SV-191-S) and the loss tableau (SV-191-U).
func _town_center() -> Vector3:
    return _market_pos

## SV-191-I: ambience shift during a bits_summon raid. Deep red sky, lowered sun
## intensity, raised fog. Reverts on `on == false`. Re-finds the WorldEnvironment
## node each call rather than caching (Godot can rebuild it on scene reload).
var _raid_amb_saved: Dictionary = {}

## A shockwave ring over the whole picture, under the HUD. Mr E 16 Dec: it used to ask the Reeboo pack, whose
## shader includes files from addons/ that are not there - it never showed. This is the project's own.
func _screen_shockwave() -> void:
    var layer := CanvasLayer.new()
    layer.layer = -1
    var rect := ColorRect.new()
    rect.set_anchors_preset(Control.PRESET_FULL_RECT)
    rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var mat := ShaderMaterial.new()
    mat.shader = load("res://assets/shaders/shockwave.gdshader")
    rect.material = mat
    layer.add_child(rect)
    add_child(layer)
    var tw := layer.create_tween()
    tw.tween_method(func(p: float) -> void: mat.set_shader_parameter("progress", p), 0.0, 1.0, 1.1)
    tw.tween_callback(layer.queue_free)

func _set_raid_ambience(on: bool) -> void:
    if on:
        _screen_shockwave()
    var we: WorldEnvironment = null
    for c in get_children():
        if c is WorldEnvironment:
            we = c
            break
    if we == null or we.environment == null:
        return
    var e: Environment = we.environment
    var sun: DirectionalLight3D = null
    for c in get_children():
        if c is DirectionalLight3D:
            sun = c
            break
    if on:
        if _raid_amb_saved.is_empty():
            _raid_amb_saved = {
                "fog_light_color": e.fog_light_color,
                "fog_density":     e.fog_density,
                "ambient_energy":  e.ambient_light_energy,
                "sun_energy":      sun.light_energy if sun else 1.5,
            }
            var sm := e.sky.sky_material if e.sky else null
            if sm is ProceduralSkyMaterial:
                _raid_amb_saved["sky_top"] = (sm as ProceduralSkyMaterial).sky_top_color
                _raid_amb_saved["sky_horizon"] = (sm as ProceduralSkyMaterial).sky_horizon_color
        e.fog_light_color = Color(0.70, 0.18, 0.14)
        e.fog_density = maxf(e.fog_density, 0.0024)
        e.ambient_light_energy = clampf(e.ambient_light_energy * 0.6, 0.0, 1.5)
        if sun != null:
            sun.light_energy = sun.light_energy * 0.6
        var sm2 := e.sky.sky_material if e.sky else null
        if sm2 is ProceduralSkyMaterial:
            (sm2 as ProceduralSkyMaterial).sky_top_color = Color(0.46, 0.08, 0.08)
            (sm2 as ProceduralSkyMaterial).sky_horizon_color = Color(0.68, 0.32, 0.22)
    else:
        if _raid_amb_saved.is_empty():
            return
        e.fog_light_color = _raid_amb_saved.get("fog_light_color", e.fog_light_color)
        e.fog_density = float(_raid_amb_saved.get("fog_density", e.fog_density))
        e.ambient_light_energy = float(_raid_amb_saved.get("ambient_energy", e.ambient_light_energy))
        if sun != null:
            sun.light_energy = float(_raid_amb_saved.get("sun_energy", sun.light_energy))
        var sm3 := e.sky.sky_material if e.sky else null
        if sm3 is ProceduralSkyMaterial and _raid_amb_saved.has("sky_top"):
            (sm3 as ProceduralSkyMaterial).sky_top_color = _raid_amb_saved["sky_top"]
            (sm3 as ProceduralSkyMaterial).sky_horizon_color = _raid_amb_saved["sky_horizon"]
        _raid_amb_saved.clear()

## SV-191-L: persistent credit banner at the top of the screen during the raid.
## Lives on a dedicated CanvasLayer added under the town node. Lazily created.
## set to "" to hide.
var _summon_banner_layer: CanvasLayer = null
var _summon_banner_label: Label = null
func _set_summon_banner(credit: String) -> void:
    if credit == "":
        if _summon_banner_label != null and is_instance_valid(_summon_banner_label):
            _summon_banner_label.visible = false
        return
    if _summon_banner_layer == null:
        _summon_banner_layer = CanvasLayer.new()
        _summon_banner_layer.layer = 18
        add_child(_summon_banner_layer)
    if _summon_banner_label == null:
        _summon_banner_label = Label.new()
        _summon_banner_label.anchor_left = 0.5
        _summon_banner_label.anchor_right = 0.5
        _summon_banner_label.anchor_top = 0.0
        _summon_banner_label.anchor_bottom = 0.0
        _summon_banner_label.offset_top = 20
        _summon_banner_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
        _summon_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _summon_banner_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
        _summon_banner_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
        _summon_banner_label.add_theme_constant_override("outline_size", 6)
        _summon_banner_label.add_theme_font_size_override("font_size", 36)
        _summon_banner_layer.add_child(_summon_banner_label)
    _summon_banner_label.text = "⚔ SUMMONED BY @%s" % credit
    _summon_banner_label.visible = true

## SV-191-M: scoreboard-style HUD overlay. Jestiny HP + host count + defenders +
## elapsed. Lazily created; updated by _raid_hud_tick called from _process.
var _raid_hud_layer: CanvasLayer = null
var _raid_hud_label: Label = null
var _raid_hud_on := false
func _show_raid_hud(on: bool) -> void:
    _raid_hud_on = on
    if not on:
        if _raid_hud_label != null and is_instance_valid(_raid_hud_label):
            _raid_hud_label.visible = false
        return
    if _raid_hud_layer == null:
        _raid_hud_layer = CanvasLayer.new()
        _raid_hud_layer.layer = 17
        add_child(_raid_hud_layer)
    if _raid_hud_label == null:
        _raid_hud_label = Label.new()
        _raid_hud_label.offset_left = 20
        _raid_hud_label.offset_top = 80
        _raid_hud_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
        _raid_hud_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
        _raid_hud_label.add_theme_constant_override("outline_size", 5)
        _raid_hud_label.add_theme_font_size_override("font_size", 22)
        _raid_hud_layer.add_child(_raid_hud_label)
    _raid_hud_label.visible = true
    _raid_hud_update()

func _raid_hud_update() -> void:
    if not _raid_hud_on or _raid_hud_label == null:
        return
    var rd = get("raids")
    if rd == null:
        return
    var raiders: Array = []
    var raw = rd.get("raiders")
    if raw is Array:
        raiders = raw
    # Find Jestiny for HP, count the rest for host.
    var j_hp := 0.0
    var j_max := 1.0
    var host_count := 0
    for r in raiders:
        if not (r is Dictionary):
            continue
        if String(r.get("kind", "")) == "jestiny":
            j_hp = float(r.get("hp", 0.0))
            j_max = maxf(1.0, float(r.get("max", 1.0)))
        else:
            host_count += 1
    var heroes_v = get("heroes")
    var defenders := 0
    if heroes_v is Dictionary:
        for uid in (heroes_v as Dictionary).keys():
            var b = (heroes_v as Dictionary)[uid]
            if is_instance_valid(b) and (b as Node3D).is_inside_tree():
                defenders += 1
    var started_at := float(rd.get("_bits_summon_started_at")) if rd.get("_bits_summon_started_at") != null else 0.0
    var now := float(rd.get("_clock")) if rd.get("_clock") != null else 0.0
    var secs := int(maxf(0.0, now - started_at))
    var elapsed := "%d:%02d" % [secs / 60, secs % 60]
    var hp_pct := int(round(j_hp / j_max * 100.0))
    _raid_hud_label.text = "JESTINY %d%%  |  HOST %d  |  DEFENDERS %d  |  %s" % [hp_pct, host_count, defenders, elapsed]

## SV-191-T: end-of-raid summary card. Shown for 15 s, then dismissed.
var _raid_summary_layer: CanvasLayer = null
func _show_raid_summary(info: Dictionary) -> void:
    if _raid_summary_layer != null and is_instance_valid(_raid_summary_layer):
        _raid_summary_layer.queue_free()
    _raid_summary_layer = CanvasLayer.new()
    _raid_summary_layer.layer = 19
    add_child(_raid_summary_layer)
    var panel := PanelContainer.new()
    panel.anchor_left = 0.5
    panel.anchor_right = 0.5
    panel.anchor_top = 0.5
    panel.anchor_bottom = 0.5
    panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
    panel.grow_vertical = Control.GROW_DIRECTION_BOTH
    _raid_summary_layer.add_child(panel)
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(0.08, 0.05, 0.05, 0.92)
    sb.border_color = Color(0.86, 0.72, 0.30)
    sb.set_border_width_all(3)
    sb.set_corner_radius_all(8)
    sb.content_margin_left = 32
    sb.content_margin_right = 32
    sb.content_margin_top = 20
    sb.content_margin_bottom = 20
    panel.add_theme_stylebox_override("panel", sb)
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 6)
    panel.add_child(vb)
    var title := Label.new()
    title.text = "THE HOST IS DRIVEN OFF" if String(info.get("outcome", "")) == "victory" else "BELLMIRE HAS FALLEN"
    title.add_theme_font_size_override("font_size", 40)
    title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    vb.add_child(title)
    var dur := int(info.get("duration_s", 0))
    var dur_str := "%d:%02d" % [dur / 60, dur % 60]
    var meta := Label.new()
    meta.text = "Duration %s  |  Raiders felled %d" % [dur_str, int(info.get("raiders_killed_total", 0))]
    meta.add_theme_font_size_override("font_size", 20)
    meta.add_theme_color_override("font_color", Color(0.85, 0.85, 0.80))
    meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    vb.add_child(meta)
    var kb := String(info.get("killing_blow", ""))
    var fh := String(info.get("first_hit", ""))
    if kb != "" or fh != "":
        var hon := Label.new()
        var line := ""
        if fh != "":
            line += "First Blood @%s" % fh
        if kb != "":
            if line != "":
                line += "  |  "
            line += "Killing Blow @%s" % kb
        hon.text = line
        hon.add_theme_font_size_override("font_size", 20)
        hon.add_theme_color_override("font_color", Color(1.0, 0.75, 0.25))
        hon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        vb.add_child(hon)
    var top: Array = info.get("top_damage", [])
    if top.size() > 0:
        var lh := Label.new()
        lh.text = "— TOP DAMAGE —"
        lh.add_theme_font_size_override("font_size", 18)
        lh.add_theme_color_override("font_color", Color(0.90, 0.78, 0.40))
        lh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        vb.add_child(lh)
        for row in top:
            var r: Dictionary = row
            var rl := Label.new()
            rl.text = "@%s — %d" % [String(r.get("name", "")), int(r.get("dmg", 0))]
            rl.add_theme_font_size_override("font_size", 20)
            rl.add_theme_color_override("font_color", Color(1.0, 1.0, 0.95))
            rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            vb.add_child(rl)
    var layer_id := _raid_summary_layer.get_instance_id()
    get_tree().create_timer(15.0).timeout.connect(func() -> void:
        var o := instance_from_id(layer_id)
        if o != null and is_instance_valid(o):
            (o as Node).queue_free())

## SV-191-Y: villager panic flag. Villagers (non-hero townsfolk) check this to
## route into a flee / cower state. Full state wiring is in townsfolk.gd; here
## we just set a boolean the villager tick reads.
var _raid_panic_on := false
func _raid_panic(on: bool) -> void:
    _raid_panic_on = on
# ========== end SV-191 Jestiny raid helpers ===============================

## D63: THE FESTIVAL IS AN EVENT, NOT A BOOLEAN. A festival has a REASON (the
## quiet market-day timer stays as the baseline; a raid beaten back, the town
## growing a level, a hero home from the scar and a viewer's gift cause one), it
## DRESSES the square (bunting stall to stall and in over the well, pennons,
## lanterns lit after dark - built here, struck when it ends, never solid, so the
## navmesh is untouched), it TRADES (the market sells food off the stores into the
## treasury while it runs) and it calls a caravan in (a festival is a good hour for
## one - D39's chance, not a new mechanic). A festival a viewer PAID for is theirs:
## named in the Chronicle, longer, and dressed bigger and in gold.
## Words: lore_lines.json "festivals" (C6, read by _fest_pool - see D63b below),
## with {who} {buyer} {town}; else the short fallbacks. All reads go through _fest_pick.
var fest_reason := ""            # market / raid / level / hero / gift
var fest_who: Array = []         # the heroes it is for (D60 `who`)
var fest_buyer := ""             # D63.7: the viewer who paid for it
var fest_big := false
var fest_trades := 0             # D63.5: lots sold on the square this festival
var fest_gold := 0
var fest_log: Array = []         # tools/_d63_fest.gd: [reason, big, buyer] per festival begun
var _fest_pending := {}          # a paid festival waiting out a raid
var _fest_dress: Node3D = null
var _fest_lights: Array = []     # OmniLights: lit after dark (always for a gift)
var _fest_trade_t := 0.0
var _fest_gap := 999.0           # seconds since the last festival ended
var _fest_lore := {}
var _fest_lore_ok := false
## S220: quest board — lazy-loaded from lore_lines.json quest_board, deterministic
## daily rotation of ~6 quests seeded by economy.day, filtered by town-level rank cap.
## Only quests with mechanic_state == "exists" are posted; "needs_build" stay in the pool
## for content to wire later. One quest per hero at a time (future: hero._qb_active).
var _qb_data: Dictionary = {}       # the full quest_board dict from lore_lines
var _qb_loaded := false
var _qb_posted: Array = []          # today's posted quests (Array of quest dicts)
var _qb_day := -1                   # the economy.day when _qb_posted was built
## Rank cap per town level: level 1-2 = F, 3-4 = E, 5-6 = D, 7-8 = C, 9-10 = B, 11-12 = A, 13+ = S
const QB_RANK_ORDER := ["F", "E", "D", "C", "B", "A", "S"]
const QB_BOARD_SIZE := 6            # quests posted per rotation

func _qb_load() -> void:
    if _qb_loaded:
        return
    _qb_loaded = true
    var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
    if f:
        var d = JSON.parse_string(f.get_as_text())
        if d is Dictionary and (d as Dictionary).get("quest_board") is Dictionary:
            _qb_data = d["quest_board"]

## Town level -> highest quest rank the board will post.
static func _qb_rank_cap(lvl: int) -> String:
    var idx := clampi((lvl - 1) / 2, 0, QB_RANK_ORDER.size() - 1)
    return QB_RANK_ORDER[idx]

## Deterministic daily rotation: pick QB_BOARD_SIZE quests from the "exists" pool,
## seeded by economy.day, filtered by rank <= rank_cap(town_level).
## Called once per day change (economy.day != _qb_day).
func _qb_rotate() -> void:
    _qb_load()
    var day := int(economy.day) if economy else 1
    var lvl := int(economy.town_level) if economy else 1
    if day == _qb_day and not _qb_posted.is_empty():
        return
    _qb_day = day
    var cap := _qb_rank_cap(lvl)
    var cap_idx := QB_RANK_ORDER.find(cap)
    var pool: Array = []
    var quests = _qb_data.get("quests", [])
    if quests is Array:
        for q in quests:
            if not (q is Dictionary):
                continue
            if String((q as Dictionary).get("mechanic_state", "")) != "exists":
                continue
            var ri := QB_RANK_ORDER.find(String((q as Dictionary).get("rank", "F")))
            if ri >= 0 and ri <= cap_idx:
                pool.append(q)
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("qb:%d" % day)
    # Shuffle pool deterministically, then take the first QB_BOARD_SIZE
    var shuffled: Array = pool.duplicate()
    for i in range(shuffled.size() - 1, 0, -1):
        var j := rng.randi_range(0, i)
        var tmp = shuffled[i]
        shuffled[i] = shuffled[j]
        shuffled[j] = tmp
    _qb_posted = shuffled.slice(0, mini(QB_BOARD_SIZE, shuffled.size()))


## S220: quest starters — lazy-loaded from lore_lines.json quest_starters (C-299).
## Eight starter quests tied to town works features, gated by town level.
## Shape per entry: {id, name, desc, reward_text, level_req, works}.
var _qs_data: Dictionary = {}
var _qs_loaded := false

func _qs_load() -> void:
    if _qs_loaded:
        return
    _qs_loaded = true
    var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
    if f:
        var d = JSON.parse_string(f.get_as_text())
        if d is Dictionary and (d as Dictionary).get("quest_starters") is Dictionary:
            _qs_data = d["quest_starters"]

## Available starter quests at the current town level, sorted by level_req ascending.
func _qs_available(lvl: int) -> Array:
    _qs_load()
    var out: Array = []
    for key in _qs_data:
        if key is String and (key as String).begins_with("_"):
            continue
        var q = _qs_data[key]
        if not (q is Dictionary):
            continue
        if int((q as Dictionary).get("level_req", 99)) <= lvl:
            out.append({"id": key, "name": String(q.get("name", "")),
                "desc": String(q.get("desc", "")),
                "reward_text": String(q.get("reward_text", "")),
                "level_req": int(q.get("level_req", 1)),
                "works": String(q.get("works", ""))})
    out.sort_custom(func(a, b): return int(a["level_req"]) < int(b["level_req"]))
    return out

## S249: hub action queue — quest acceptance. Called by HubActions.decide() for
## quest_accept rows; there is no !quest chat command (the board is a hub feature).
## Validates against today's posted quests (by id or title) and starter quests
## (by id or name). One active quest per hero. Returns "" on no match.
func quest_accept(uid: String, quest_key: String) -> String:
    _qb_rotate()
    var key := quest_key.to_lower().strip_edges()
    if key == "":
        return ""
    # match posted quests by id or title
    var matched: Dictionary = {}
    for q: Dictionary in _qb_posted:
        if String(q.get("id", "")).to_lower() == key or String(q.get("title", "")).to_lower() == key:
            matched = q
            break
    # match starter quests by id or name
    if matched.is_empty():
        var lvl := int(economy.town_level) if economy else 1
        for q: Dictionary in _qs_available(lvl):
            if String(q.get("id", "")).to_lower() == key or String(q.get("name", "")).to_lower() == key:
                matched = q
                break
    if matched.is_empty():
        return ""
    var h := roster.get_hero(uid)
    if h.is_empty() or not roster.is_alive(uid):
        return ""
    if String(h.get("quest", "")) != "":
        return "Already on a quest: %s. Finish or abandon it first." % String(h.get("quest", ""))
    var qname := String(matched.get("title", matched.get("name", "")))
    if qname == "":
        return ""
    h["quest"] = qname
    roster.save_all()
    return "Took the quest: %s." % qname

const FEST_GAP := 240.0          # a caused festival (not level/gift) needs this quiet first
const FEST_LEN := {"market": [55.0, 85.0], "raid": [80.0, 110.0], "level": [100.0, 130.0],
    "hero": [70.0, 95.0], "gift": [160.0, 200.0], "grand": [170.0, 210.0]}
const FEST_OPEN := {
    "market": ["A festival gathers in the market square - music, stalls, and a crowd!"],
    "raid": ["The gates held. Bellmire pours into the square to drink to the Watch."],
    "level": ["Bellmire is {town} now, and the square says so with music and bunting."],
    "hero": ["{who} comes home from the scar, and the square turns out to welcome them."],
    "gift": ["A Festival of Plenty, the gift of {buyer}! The square is strung with gold and the town drinks their health."],
    "grand": ["The Grand Festival of Bellmire! A stage goes up, the bard takes it, the maypole turns and the tables groan - the whole town is out."],
}
const FEST_CLOSE := ["The festival in the square winds down; folk drift back to their work."]
const FEST_GIFT_CLOSE := ["The lanterns of {buyer}'s festival burn down, and Bellmire will talk of it for days."]

## D63b: C6 shipped in its own shape - reasons{harvest, raid_survived, lord_felled,
## hero_home, town_level, viewer_gift}, crowd, toasts, stalls, notables[{who,line}],
## e3po, closings, and viewer_paid{openings, crowd, toasts, stalls, e3po, notables,
## closings} carrying {buyer}. The game's reasons map onto it (the timed market
## festival is the harvest feast). The D63a shape (openings.<reason>, gift_*) is
## still read, and the short code lines below are the last fallback.
const FEST_REASON_KEY := {"market": "harvest", "raid": "raid_survived", "level": "town_level",
    "hero": "hero_home", "gift": "viewer_gift", "lord": "lord_felled"}
const FEST_CROWD := ["Make way for the dancers!", "Another round over here!"]
const FEST_TOAST := ["To Bellmire!", "To the Watch, and the wall!"]

func _fest_load() -> void:
    if _fest_lore_ok:
        return
    _fest_lore_ok = true
    var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
    if f:
        var d = JSON.parse_string(f.get_as_text())
        if d is Dictionary and (d as Dictionary).get("festivals") is Dictionary:
            _fest_lore = d["festivals"]

func _fest_arr(src) -> Array:
    var out: Array = []
    if src is Array:
        for x in src:
            if x is String and String(x) != "":
                out.append(x)
            elif x is Dictionary and String((x as Dictionary).get("line", "")) != "":
                out.append(String(x["line"]))     # notables: {who, line}
    return out

func _fest_dig(path: Array):
    var at = _fest_lore
    for k in path:
        if not (at is Dictionary):
            return null
        at = (at as Dictionary).get(k)
    return at

## the pool for one kind of line. A paid festival reads viewer_paid first.
func _fest_pool(key: String, sub := "") -> Array:
    _fest_load()
    var vp := fest_reason == "gift" or key.begins_with("gift_")
    var tries: Array = []
    match key:
        "openings":
            tries = [["reasons", FEST_REASON_KEY.get(sub, "harvest")], ["openings", sub]]
        "gift_openings":
            tries = [["viewer_paid", "openings"], ["gift_openings"], ["reasons", "viewer_gift"]]
        "closings":
            tries = [["closings"]]
        "gift_closings":
            tries = [["viewer_paid", "closings"], ["gift_closings"], ["closings"]]
        _:     # crowd, toasts, stalls, notables, e3po
            tries = ([["viewer_paid", key]] if vp else []) + [[key]]
    for t in tries:
        var pool := _fest_arr(_fest_dig(t))
        if not pool.is_empty():
            return pool
    match key:
        "openings": return FEST_OPEN.get(sub, FEST_OPEN["market"])
        "closings": return FEST_CLOSE
        "gift_openings": return FEST_OPEN["gift"]
        "gift_closings": return FEST_GIFT_CLOSE
        "crowd": return FEST_CROWD
        "toasts": return FEST_TOAST
    return []

func _fest_pick(key: String, sub := "") -> String:
    var pool := _fest_pool(key, sub)
    if pool.is_empty():
        return ""
    var who := ", ".join(fest_who.map(func(x) -> String: return str(x)))
    var tn: String = String(economy.get("town_name")) if economy else "Bellmire"
    return String(pool[randi() % pool.size()]).format({"who": who if who != "" else "a hero",
        "buyer": fest_buyer if fest_buyer != "" else "a generous stranger", "town": tn})

## D63b: the festival TALKS while it runs. Festival-goers in the square raise a
## cup in their own bubble (crowd / toasts - never the feed, so the Chronicle is
## not flooded); every 16-34 s the Chronicle gets one line that rotates stalls ->
## a notable -> E3PO (who says his in his own bubble too).
var fest_barks := 0
var fest_news := 0
var _fest_bark_t := 2.0
var _fest_news_t := 12.0
var _fest_news_i := 0
const FEST_NEWS_ORDER := ["stalls", "notables", "e3po"]

func _fest_talk(delta: float) -> void:
    _fest_bark_t -= delta
    if _fest_bark_t <= 0.0:
        _fest_bark_t = randf_range(4.0, 7.0) if fest_big else randf_range(6.0, 10.0)
        var near: Array = []
        for p in people:
            if is_instance_valid(p) and p.visible and not p.inside and p.rank < 0 \
                    and p.shout_lines.is_empty() and p.global_position.distance_to(festival_at) < 22.0:
                near.append(p)
        if not near.is_empty():
            var ln := _fest_pick("toasts" if randf() < 0.4 else "crowd")
            if ln != "":
                (near[randi() % near.size()] as Townsfolk).say_once(ln)
                fest_barks += 1
    _fest_news_t -= delta
    if _fest_news_t <= 0.0:
        _fest_news_t = randf_range(16.0, 24.0) if fest_big else randf_range(24.0, 34.0)
        var k: String = FEST_NEWS_ORDER[_fest_news_i % FEST_NEWS_ORDER.size()]
        _fest_news_i += 1
        var ln := _fest_pick(k)
        if ln == "":
            return
        if k == "e3po" and notables and notables.has_method("e3po_line") and notables.e3po_line(ln):
            pass
        else:
            feed.append(ln)
        tag_feed("festival", fest_who)
        fest_news += 1

## Begin a festival. `who` = hero names it is for; `buyer` = a viewer who paid
## (a gift is never refused: under a raid it waits, at night it is lit). A caused
## festival respects FEST_GAP and the night; the market one is the old timer.
func start_festival(reason: String, who: Array = [], buyer := "") -> bool:
    if economy == null or _market_pos == Vector3.ZERO:
        return false
    var paid := reason == "gift"
    if is_raid_on():
        if paid:
            _fest_pending = {"who": who.duplicate(), "buyer": buyer}
        return false
    if festival:
        if not paid:
            return false
        # a viewer's gift lands on a festival already running: it becomes theirs
        fest_reason = "gift"
        festival_name = String(FEST_NAMES["gift"])
        fest_buyer = buyer
        fest_who = who.duplicate()
        fest_big = true
        _fest_left = maxf(_fest_left, randf_range(160.0, 200.0))
        _dress_festival(true)
        # SV-212-A: a gift lands on a running festival -> promote to big
        # with the full upgrade dressing (fireworks + confetti + banner).
        _festival_dress_upgrade(true, buyer)
        feed.append(_fest_pick("gift_openings"))
        tag_feed("festival", fest_who)
        fest_log.append([reason, true, buyer])
        return true
    if not paid and economy.is_night():
        return false
    if reason in ["raid", "hero"] and _fest_gap < FEST_GAP:
        return false
    festival = true
    festival_at = _market_pos
    fest_reason = reason
    festival_name = String(FEST_NAMES.get(reason, "Town Festival"))
    fest_who = who.duplicate()
    fest_buyer = buyer
    fest_big = paid or reason == "grand"
    fest_trades = 0
    fest_gold = 0
    _fest_trade_t = 4.0
    _fest_bark_t = 2.0
    _fest_news_t = 8.0 if paid else 12.0
    _fest_news_i = 0
    var ln: Array = FEST_LEN.get(reason, FEST_LEN["market"])
    _fest_left = randf_range(float(ln[0]), float(ln[1]))
    _fest_t = randf_range(260.0, 420.0)     # a caused festival replaces the next timed one
    fests += 1
    _festival_call_heroes()
    _dress_festival(fest_big)
    # SV-212-A: visible festival upgrade on top of _dress_festival's pennons.
    # Fireworks, confetti, forge boost, banner (when paid), fanfare.
    _festival_dress_upgrade(fest_big, buyer)
    # SV-213-E: swap to festival music bed.
    _music_bed("res://assets/audio/music/music_victory.wav", 2.0)        # FX-18 I: every festival has its music, not only gifted ones
    if reason == "grand":      # a real dance tune, looped for the length of the day (the victory jingle stops after a few seconds)
        var tune: AudioStream = load("res://assets/audio/music/day_minstrel_dance.ogg")
        if tune != null:
            tune.set("loop", true)
            _music_bed("res://assets/audio/music/day_minstrel_dance.ogg", 2.0)
    get_tree().create_timer(2.5).timeout.connect(func() -> void:
        print("[FESTIVAL-MUSIC] bed_playing=", _music_bed_player != null and _music_bed_player.playing, " path=", _music_bed_current_path))
    feed.append(_fest_pick("gift_openings") if paid else _fest_pick("openings", reason))
    tag_feed("festival", fest_who)
    fest_log.append([reason, fest_big, buyer])
    # D63.5: a festival is a good hour for a caravan (D39's chance, sooner)
    if _caravans.is_empty() and _caravan_t > 15.0:
        _caravan_t = randf_range(6.0, 15.0)
    return true

## Mr E 15 Dec: "nobody is walking towards the festival, my character is not going either". A festival now CALLS every
## hero who is out in the town (not below in the scar, not at the muster, not fighting the arena beast) to the square.
func _festival_call_heroes() -> void:
    var n := 0
    for uid in heroes.keys():
        var b: HeroBody = heroes[uid]
        if not is_instance_valid(b) or not b.visible or b.global_position.y < -50.0:
            continue
        if solo_delves.has(uid) or _solo_walking.has(uid) or _at_mouth.has(uid) or chat.delve_queue.has(uid):
            continue
        if String(chat.away.get(uid, "")).contains("scar"):
            continue
        if rally != null and bool(rally.get("active")) and (rally.get("participants") as Dictionary).has(uid):
            continue
        var a := float(hash(String(uid)) % 628) / 100.0
        var dest := festival_at + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 10.0)
        b.go(dest, "festival", func() -> void:
            if is_instance_valid(b):
                b.errand = ""
                b.stay = true
                b._idle_t = 1.0)
        n += 1
    print("[FESTIVAL-CALL] ", n, " heroes called to the square")

func _end_festival() -> void:
    festival = false
    if events_pub != null:      # FX-26: tell the Events feed before the name is cleared
        events_pub.festival_ended(festival_name)
    festival_name = ""
    _strike_festival()
    # SV-213-E: stop festival music bed; town ambience returns.
    _music_bed_stop(3.0)
    var ln := _fest_pick("gift_closings") if fest_reason == "gift" else _fest_pick("closings")
    if fest_trades > 0:
        ln += "  (%d lots sold on the square, %d gold to the treasury)" % [fest_trades, fest_gold]
    feed.append(ln)
    tag_feed("festival", fest_who)
    _fest_gap = 0.0
    fest_reason = ""
    fest_who = []
    fest_buyer = ""
    fest_big = false

## D63.5: goods change hands - the square sells food off the stores while it runs
func _fest_trade(delta: float) -> void:
    _fest_trade_t -= delta
    if _fest_trade_t > 0.0:
        return
    _fest_trade_t = 3.0 if fest_big else 6.0
    if economy.has_method("trade_blocked") and economy.trade_blocked():
        return
    if economy.take("food", 1.0):
        var g := maxi(1, int(round(economy.price("food"))))
        economy.treasury += g
        fest_trades += 1
        fest_gold += g

func _festival_pass(delta: float) -> void:
    if economy == null:
        return
    if festival:
        _fest_census_t -= delta
        if _fest_census_t <= 0.0:                    # FX-18 I: evidence line - who is actually celebrating
            _fest_census_t = 20.0
            var _acts := {"dance": 0, "drink": 0, "haggle": 0, "cheer": 0}
            var _near := 0
            for _fc in get_children():
                if _fc is Townsfolk:
                    var _tf := _fc as Townsfolk
                    if Vector2(_tf.global_position.x - festival_at.x, _tf.global_position.z - festival_at.z).length() <= 30.0:
                        _near += 1
                    if _tf._at_fest and _acts.has(_tf._fest_act):
                        _acts[_tf._fest_act] += 1
            print("[FESTIVAL] celebrating acts=", _acts, " within30m=", _near, " caravans=", _caravans.size(), " reason=", fest_reason)
        _fest_left -= delta
        _fest_trade(delta)
        _fest_talk(delta)
        _fest_light_pass()
        if _fest_left <= 0.0 or is_raid_on():
            _end_festival()
        return
    _fest_gap += delta
    if not _fest_pending.is_empty() and not is_raid_on():
        var p: Dictionary = _fest_pending
        _fest_pending = {}
        start_festival("gift", p.get("who", []), String(p.get("buyer", "")))
        return
    if is_raid_on() or economy.is_night():
        return
    _fest_t -= delta
    if _fest_t <= 0.0:
        _fest_t = randf_range(260.0, 420.0)
        # SV-214-C: auto-firing market festival is gated off for launch. Only
        # viewer-triggered paths (bits tier gift, which falls through to the
        # `start_festival("gift", ...)` branch above with a real buyer) may
        # start a festival. Leaving the branch and the timer in place so a
        # later cycle can re-enable by flipping ALLOW_AUTO_FESTIVAL to true.
        if ALLOW_AUTO_FESTIVAL:
            print("[FESTIVAL-GATE] auto market festival firing (ALLOW_AUTO_FESTIVAL=true)")
            _grand_count += 1
            start_festival("grand" if _grand_count % 4 == 0 else "market")      # B4: every fourth is the Grand Festival
        else:
            print("[FESTIVAL-GATE] auto market festival SKIPPED (gated for launch)")

var _grand_count := 0
## ---- B4: the Grand Festival's extras: a stage with the bard on it, a maypole with ribbons, food tables and games
func _grand_extras(root: Node3D) -> void:
    var c := _market_pos
    var stage_c := c + Vector3(12.0, 0.0, -25.0)
    stage_c.y = height_at(stage_c.x, stage_c.z)
    var wood := _fest_mat(Color(0.42, 0.29, 0.17))
    var cloth := _fest_mat(Color(0.75, 0.15, 0.15))
    var gold := _fest_mat(Color(0.95, 0.78, 0.25))
    var bx := func(size: Vector3, pos: Vector3, mat: Material) -> void:
        var m := MeshInstance3D.new()
        var b := BoxMesh.new()
        b.size = size
        m.mesh = b
        m.material_override = mat
        m.position = pos
        root.add_child(m)
    # the stage: a platform, two posts and a hung curtain, facing the square
    bx.call(Vector3(8.0, 0.5, 5.0), stage_c + Vector3(0, 0.25, 0), wood)
    for sx in [-3.8, 3.8]:
        bx.call(Vector3(0.2, 3.2, 0.2), stage_c + Vector3(sx, 1.6 + 0.5, -2.2), wood)
    bx.call(Vector3(8.0, 2.2, 0.08), stage_c + Vector3(0, 2.0, -2.3), cloth)
    bx.call(Vector3(8.2, 0.25, 0.3), stage_c + Vector3(0, 3.3, -2.2), gold)
    var sl := OmniLight3D.new()
    sl.light_color = Color(1.0, 0.85, 0.55)
    sl.light_energy = 2.2
    sl.omni_range = 14.0
    sl.position = stage_c + Vector3(0, 3.6, 0.5)
    root.add_child(sl)
    var pole_at := stage_c + Vector3(11.5, 0, 8.0)        # clear of the well
    pole_at.y = height_at(pole_at.x, pole_at.z)
    # food tables: three trestles with bread, apples and pies (boxes and spheres), east of the stage
    for k in 3:
        var tp := stage_c + Vector3(-8.0 + float(k) * 8.0, 0.0, 12.0 + float(k % 2) * 1.5)
        tp.y = height_at(tp.x, tp.z)
        bx.call(Vector3(3.0, 0.08, 1.0), tp + Vector3(0, 0.9, 0), wood)
        for lx in [-1.3, 1.3]:
            bx.call(Vector3(0.08, 0.9, 0.8), tp + Vector3(lx, 0.45, 0), wood)
        for j in 4:
            var fm := MeshInstance3D.new()
            var sm := SphereMesh.new()
            sm.radius = 0.13
            sm.height = 0.26
            fm.mesh = sm
            fm.material_override = _fest_mat([Color(0.8, 0.2, 0.15), Color(0.85, 0.6, 0.25), Color(0.9, 0.75, 0.4), Color(0.55, 0.75, 0.25)][j])
            fm.position = tp + Vector3(-1.0 + float(j) * 0.65, 1.07, 0)
            root.add_child(fm)
    # games: an archery target on hay and a ring-toss post
    var ga := stage_c + Vector3(-14.0, 0.0, 6.0)
    ga.y = height_at(ga.x, ga.z)
    bx.call(Vector3(1.4, 1.0, 0.7), ga + Vector3(0, 0.5, 0), _fest_mat(Color(0.8, 0.7, 0.35)))
    var tgt := MeshInstance3D.new()
    var tm := CylinderMesh.new()
    tm.top_radius = 0.6
    tm.bottom_radius = 0.6
    tm.height = 0.08
    tgt.mesh = tm
    tgt.material_override = _fest_mat(Color(0.9, 0.2, 0.2))
    tgt.position = ga + Vector3(0, 1.4, 0.38)
    tgt.rotation.x = PI * 0.5
    root.add_child(tgt)
    bx.call(Vector3(0.1, 1.2, 0.1), ga + Vector3(3.0, 0.6, 0), wood)
    # ribbons, dancers, the crowd and the bard on the boards: scripts/festival_show.gd
    var show: Node3D = load("res://scripts/festival_show.gd").new()
    root.add_child(show)
    show.setup(self, stage_c, pole_at)
    print("[GRAND] stage at ", stage_c, " maypole ", pole_at)

## ---- D63.1: the square dresses itself
const FEST_COLS := [Color(0.82, 0.16, 0.13), Color(0.95, 0.76, 0.20), Color(0.16, 0.36, 0.78),
    Color(0.20, 0.58, 0.28), Color(0.93, 0.91, 0.84)]
const FEST_GOLD := [Color(0.98, 0.80, 0.22), Color(0.86, 0.16, 0.14), Color(0.98, 0.92, 0.70)]

func _strike_festival() -> void:
    if is_instance_valid(_fest_dress):
        _fest_dress.queue_free()
    _fest_dress = null
    _fest_lights = []

func _fest_mat(col: Color, glow := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = col
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    m.vertex_color_use_as_albedo = true
    if glow > 0.0:
        m.emission_enabled = true
        m.emission = col
        m.emission_energy_multiplier = glow
    return m

func _fest_mesh(root: Node3D, mesh: Mesh, pos: Vector3, mat: Material, yaw := 0.0) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = mat
    mi.position = pos
    mi.rotation.y = yaw
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mi.visibility_range_end = 180.0
    root.add_child(mi)
    return mi

## pennants hanging along a sagging line from a to b, into the multimesh lists
func _bunting(xf: Array, cols: Array, a: Vector3, b: Vector3, palette: Array, sag: float) -> void:
    var d := b - a
    var n := maxi(3, int(Vector2(d.x, d.z).length() / 0.85))
    var yaw := atan2(d.x, d.z) + PI * 0.5
    for i in range(1, n):
        var t := float(i) / float(n)
        var p := a + d * t
        p.y -= sag * 4.0 * t * (1.0 - t)
        var bs := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), PI)   # point hangs down
        xf.append(Transform3D(bs, p + Vector3(0, -0.22, 0)))
        cols.append(palette[i % palette.size()])

func _dress_festival(big: bool) -> void:
    _strike_festival()
    var root := Node3D.new()
    root.name = "FestivalDressing"
    add_child(root)
    _fest_dress = root
    if fest_reason == "grand":
        _grand_extras(root)
    var c := _market_pos
    var g0 := height_at(c.x, c.z)
    var pal: Array = FEST_GOLD if big else FEST_COLS
    var wood := _fest_mat(Color(0.42, 0.29, 0.17))
    var pole := CylinderMesh.new()
    pole.top_radius = 0.07
    pole.bottom_radius = 0.09
    pole.height = 5.6 if big else 5.0
    var tops: Array = []
    var xf: Array = []
    var cols: Array = []
    var i := 0
    for st in _stalls:
        var sp: Vector3 = st[0]
        var dir := Vector3(sp.x - c.x, 0.0, sp.z - c.z).normalized()
        var side := Vector3(-dir.z, 0.0, dir.x)
        var pp := sp + dir * 1.7 + side * 2.7
        var g := height_at(pp.x, pp.z)
        _fest_mesh(root, pole, Vector3(pp.x, g + pole.height * 0.5, pp.z), wood)
        var top := Vector3(pp.x, g + pole.height - 0.1, pp.z)
        tops.append(top)
        # a pennon down each pole, in the festival's colour
        var cloth := QuadMesh.new()
        cloth.size = Vector2(0.9, 2.2) if big else Vector2(0.6, 1.5)
        var col: Color = pal[i % pal.size()]
        var pn := _fest_mesh(root, cloth, top + side * (0.5 if big else 0.35) - Vector3(0, cloth.size.y * 0.5 + 0.2, 0),
            _fest_mat(col), atan2(side.x, side.z) + PI * 0.5)
        pn.set_meta("cloth", true)
        # a lantern at the top of every other pole (every pole for a gift)
        if big or i % 2 == 0:
            var lm := SphereMesh.new()
            lm.radius = 0.18
            lm.height = 0.36
            _fest_mesh(root, lm, top + Vector3(0, -0.45, 0) - dir * 0.35, _fest_mat(Color(1.0, 0.78, 0.40), 3.0))
            var ol := OmniLight3D.new()
            ol.light_color = Color(1.0, 0.72, 0.38)
            ol.omni_range = 11.0 if big else 9.0
            ol.light_energy = 1.6
            ol.shadow_enabled = false
            ol.position = top + Vector3(0, -0.6, 0) - dir * 0.35
            ol.visible = false
            root.add_child(ol)
            _fest_lights.append(ol)
        i += 1
    if tops.is_empty():
        return
    # bunting: stall pole to stall pole round the ring, and in to a crown over the well
    var crown := Vector3(c.x, g0 + (7.4 if big else 6.6), c.z)
    for k in range(tops.size()):
        _bunting(xf, cols, tops[k], tops[(k + 1) % tops.size()], pal, 0.7)
        _bunting(xf, cols, tops[k], crown, pal, 0.5)
        if big:
            _bunting(xf, cols, tops[k] - Vector3(0, 1.1, 0), tops[(k + 1) % tops.size()] - Vector3(0, 1.1, 0), FEST_COLS, 0.5)
    var pm := PrismMesh.new()
    pm.size = Vector3(0.34, 0.44, 0.02) * (1.25 if big else 1.0)
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors = true
    mm.mesh = pm
    mm.instance_count = xf.size()
    for k in range(xf.size()):
        mm.set_instance_transform(k, xf[k])
        mm.set_instance_color(k, cols[k])
    var mmi := MultiMeshInstance3D.new()
    mmi.multimesh = mm
    mmi.material_override = _fest_mat(Color.WHITE)
    mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mmi.visibility_range_end = 180.0
    root.add_child(mmi)
    # the crown: a ring of lanterns hung where the lines meet
    var lm2 := SphereMesh.new()
    lm2.radius = 0.24
    lm2.height = 0.48
    _fest_mesh(root, lm2, crown - Vector3(0, 0.5, 0), _fest_mat(Color(1.0, 0.80, 0.45), 4.0))
    var cl := OmniLight3D.new()
    cl.light_color = Color(1.0, 0.70, 0.36)
    cl.omni_range = 16.0 if big else 12.0
    cl.light_energy = 2.0
    cl.shadow_enabled = false
    cl.position = crown - Vector3(0, 0.8, 0)
    cl.visible = false
    root.add_child(cl)
    _fest_lights.append(cl)
    fest_dress_n = xf.size()
    _fest_light_pass()

var fest_dress_n := 0            # pennants hung (tests)

func _fest_light_pass() -> void:
    var lit: bool = fest_big or (economy != null and (economy.is_night() or economy.hour() >= 18.0 or economy.hour() < 6.5))
    for l in _fest_lights:
        if is_instance_valid(l) and (l as OmniLight3D).visible != lit:
            (l as OmniLight3D).visible = lit

func _work_sounds(delta: float) -> void:
    # D29: a working town is never silent. The smith rings his anvil; the market
    # chinks with trade. Daytime only - under a raid the forge is banked and the
    # stalls shut (is_raid_on), and at night the town is abed (economy.is_night).
    if economy == null or is_raid_on() or economy.is_night():
        return
    _work_t -= delta
    if _work_t > 0.0:
        return
    _work_t = randf_range(1.6, 3.4)
    # the smith: a single hammer-ring on the anvil - one blow, paced, not a fight
    if _shop_frame.has("blacksmith"):
        var fr: Array = _shop_frame["blacksmith"]
        var anv: Vector3 = fr[0] + fr[1] * 0.6 + fr[2] * 0.4   # the anvil (see _yard "Anvil")
        anv.y = height_at(anv.x, anv.z) + 0.9
        Sfx.at("hit", anv, -7.0)
        work_plays += 1
    # the market: coins and trade spread across the paved square, a touch less often
    if _market_pos != Vector3.ZERO and randf() < 0.55:
        var st: Vector3 = _market_pos + Vector3(randf_range(-7.0, 7.0), 1.0, randf_range(-7.0, 7.0))
        Sfx.at("coin", st, -9.0)
        work_plays += 1

## D22a: the town's LAYERED AMBIENCE - looped beds that live in the world (Sfx.bed),
## so the camera hears the place it is looking at. The river along its banks (one
## emitter every 40 m of the reach the town sees), the market's murmur over the
## paved square, the forge's fire at the smith's anvil. Sfx fades each by day,
## night and raid; the discrete sounds (anvil rings, coins, footfalls) sit on top.
func _lay_sound_beds() -> void:
    var sfx := Sfx.live()
    if sfx == null:
        return
    var x := -120.0
    while x <= 120.0:
        sfx.bed("river", Vector3(x, WATER_Y + 0.4, river_z_fast(x)), -2.0)
        x += 40.0
    if _market_pos != Vector3.ZERO:
        var m := _market_pos
        m.y = height_at(m.x, m.z) + 1.6
        sfx.bed("market", m, 0.0)
    if _shop_frame.has("blacksmith"):
        var fr: Array = _shop_frame["blacksmith"]
        var anv: Vector3 = fr[0] + fr[1] * 0.6 + fr[2] * 0.4
        anv.y = height_at(anv.x, anv.z) + 1.0
        sfx.bed("forge", anv, -1.0)

var _fish_t := 0.0
func _process(delta: float) -> void:
    MeshMerge.tick()
    _cls_t += delta
    if _cls_t >= 1.5:
        _cls_t = 0.0
        _class_sync_tick()
    _fish_t += delta
    if _fish_t >= 4.0:
        _fish_t = 0.0
        if not fish_pending.is_empty():
            _fish_pending_tick()
    _bunching_pass(delta)
    _lookout_shifts(delta)
    _roof_tier_clock += delta
    if _roof_tier_clock >= 2.0:
        _roof_tier_clock = 0.0
        _apply_roof_tier()
    _destack_pass(delta)
    if economy:
        _caravan_pass(delta)
    _update_crier_lines()          # S209: swap the crier's shout_lines on dawn/noon/dusk/night
    if chat:
        _viewer_muster(delta)
        _muster_life(delta)
        _road_watch(delta)
        _porter_tick(delta)
        _familiar_tick(delta)
    _festival_pass(delta)
    # SV-205-E: wipe detector. When no hero body in the people list has hp > 0
    # during an active bits_summon raid, fire raids.on_jestiny_loss() exactly
    # once (raids._wipe_fired resets at raid start). Lets the TOWN_WIPE
    # soft-loss consolation path (SV-204-10 Option B) actually land.
    if raids != null and bool(raids.get("_bits_summon_active")) and not bool(raids.get("_wipe_fired")):
        if _alive_defender_count() == 0:
            print("[WIPE-DETECTOR] all defenders down - firing on_jestiny_loss")
            raids.set("_wipe_fired", true)
            if raids.has_method("on_jestiny_loss"):
                raids.call("on_jestiny_loss")
    # SV-191-M: tick the Jestiny-raid HUD overlay. Guarded internally by
    # _raid_hud_on so the no-op cost is one bool read per frame otherwise.
    if _raid_hud_on:
        _raid_hud_update()
    _work_sounds(delta)
    if persist:
        _save_t -= delta
        if _save_t <= 0.0:
            _save_t = 30.0
            roster.save_all()
            _save_rep_sinks()
    var tnow := Time.get_ticks_msec() / 1000.0
    for fl in _flocks:
        fl["phase"] = float(fl["phase"]) + float(fl["w"]) * delta
        fl["t"] = float(fl["t"]) - delta
        var fc: Vector3 = fl["centre"]
        var fto: Vector3 = fl["to"]
        if float(fl["t"]) <= 0.0 or fc.distance_to(fto) < 2.0:
            fl["t"] = randf_range(5.0, 12.0)
            var home: Vector3 = fl["home"]
            var span: float = fl["span"]
            fto = home + Vector3(randf_range(-span, span), randf_range(-span * 0.3, span * 0.3), randf_range(-span, span))
            fl["to"] = fto
        var step: Vector3 = fc.move_toward(fto, delta * 2.2)   # the flock drifts across the sky
        fl["moved"] = float(fl["moved"]) + fc.distance_to(step)
        fl["centre"] = step
    for b in _birds:
        var bn: Node3D = b[0]
        var fl2: Dictionary = b[1]
        var r: float = float(fl2["r"]) + float(b[2])
        var a := float(fl2["phase"]) + float(b[3])
        var ctr: Vector3 = fl2["centre"]
        bn.position = ctr + Vector3(cos(a) * r, sin(tnow * 0.7 + float(b[4])) * 1.6, sin(a) * r)
        bn.rotation.y = -a + (PI if float(fl2["w"]) > 0.0 else 0.0)
        var flap := sin(tnow * 9.0 + float(b[4])) * 0.6
        (bn.get_child(0) as Node3D).rotation.z = flap
        (bn.get_child(1) as Node3D).rotation.z = -flap
    for pl in _pulses:
        var lt: OmniLight3D = pl[0]
        # uneven, stuttering pulse: the scar never settles into a rhythm
        lt.light_energy = float(pl[1]) * (0.65 + 0.35 * sin(tnow * float(pl[2]) + float(pl[3])) * sin(tnow * 0.37 * float(pl[2]) + 1.7))
    for sp in _spinners:
        var n: Node3D = sp[0]
        n.rotate_object_local(sp[1], float(sp[2]) * delta)
    for h in _herds:
        h.tick(delta)
    _lod_t -= delta
    if _lod_t <= 0.0:
        _lod_t = LOD_EVERY
        _lod_pass()

## ---- D7: far-away LOD. Townsfolk past LOD_NEAR from the camera step and
## animate every 2nd physics tick, past LOD_FAR every 4th (townsfolk.gd set_lod).
## Viewers' heroes and the mounted watch always run full; so does every defender
## raids.gd is moving in a fight (raids._fighters).
## D23: "the camera" is every view that is actually DRAWING - the eye's own camera
## when the main view draws 3D, plus each visible spotlight pane's camera (the L32
## 2x2 grid is the resting state, and with it up the eye draws no 3D at all, so
## the old eye-only distance was measuring from a camera nobody sees). A body in
## no drawing camera's view (outside every frustum, past its far, behind it) is
## LOD 3: logic and pose every 8th tick - unseen, so the cost buys nothing. The
## near tiers go by how big the body is ON SCREEN (lod_px), not raw metres. The
## pass runs every 0.15 s so a pane cut promotes its new subjects within ~9 frames.
## Animals take the same LOD (animal.gd set_lod).
const LOD_NEAR := 60.0
const LOD_FAR := 120.0
const LOD_EVERY := 0.15
var _lod_t := 0.0
var lod_counts := [0, 0, 0, 0]
var lod_on := true          # tools compare FPS with it off
var lod_unseen := true      # D23: tools A/B the unseen tier

## SV-205-E: count living viewer-owned heroes (HeroBody with .npc=false and
## .fallen=false). Does NOT count NPC townsfolk or monsters. Used by the
## wipe detector in _process to fire raids.on_jestiny_loss() exactly once
## when all defenders go down during a bits_summon raid.
func _alive_defender_count() -> int:
    var _adc := 0
    if people is Array:
        for p in people:
            if is_instance_valid(p) and p is HeroBody and not (p as HeroBody).npc \
                    and not (p as HeroBody).fallen:
                _adc += 1
    return _adc

## D23: the cameras that are drawing right now: [cam, tan(v_half_fov), aspect, px high]
func lod_cams() -> Array:
    var out: Array = []
    if not is_inside_tree():
        return out
    var vp := get_viewport()
    var main := vp.get_camera_3d()
    if main != null and not vp.disable_3d:
        var sz := vp.get_visible_rect().size
        out.append([main, tan(deg_to_rad(main.fov) * 0.5), sz.x / maxf(1.0, sz.y), sz.y])
    for c in get_children():
        if c is Spotlight:
            var panes = c.get("_panes")
            if not (panes is Dictionary):
                break
            for k in panes:
                var pd: Dictionary = panes[k]
                var box = pd.get("box")
                var cam = pd.get("cam")
                var sv = pd.get("vp")
                if box == null or cam == null or sv == null or not is_instance_valid(cam):
                    continue
                if not (box as Control).is_visible_in_tree() or not (cam as Camera3D).is_inside_tree():
                    continue
                var ssz: Vector2i = (sv as SubViewport).size
                out.append([cam, tan(deg_to_rad((cam as Camera3D).fov) * 0.5), float(ssz.x) / maxf(1.0, float(ssz.y)), float(ssz.y)])
            break
    return out

## D23: how tall (px) the body stands in the drawing camera that shows it biggest;
## -1 when no drawing camera can see it (a body near a frustum edge counts as seen:
## 1.6 m of slack each side). A pane is ~960x540, so "60 m" was a 17 px figure.
const LOD_PX_FULL := 60.0       # >= this many pixels tall: every tick (lod 0)
const LOD_PX_MID := 12.0        # >= this: logic every 2nd tick, pose every tick (lod 1)
static func lod_px(cams: Array, p: Vector3) -> float:
    var best := -1.0
    var q := p + Vector3(0, 0.9, 0)
    for c in cams:
        var cam: Camera3D = c[0]
        var l: Vector3 = cam.global_transform.affine_inverse() * q
        var z := -l.z
        if l.length() < 6.0:
            return 9999.0
        if z <= 0.0 or z > cam.far:
            continue
        var tv: float = float(c[1])
        if absf(l.y) <= z * tv + 1.6 and absf(l.x) <= z * tv * float(c[2]) + 1.6:
            best = maxf(best, float(c[3]) * 1.8 / (2.0 * z * tv))
    return best

func _lod_level(cams: Array, p: Vector3) -> int:
    var px := lod_px(cams, p)
    if px < 0.0:
        if lod_unseen:
            return 3
        px = 0.0
    return 0 if px >= LOD_PX_FULL else (1 if px >= LOD_PX_MID else 2)

func _lod_pass() -> void:
    var cams := lod_cams()
    var fighters: Dictionary = {}
    if raids != null and not (raids as Raids).raiders.is_empty():
        fighters = raids.get("_fighters")
    # 18 Dec: whoever a camera is following moves every tick - a stepped walk under a following camera shakes
    var watched := {}
    for c in get_children():
        if c is RtsCamera and c.get("selected") != null:
            watched[c.get("selected")] = true
    var sp = HudDock.spot(self)
    if sp != null:
        for k in Spotlight.LANES:
            var w = sp._target(k)
            if w != null:
                watched[w] = true
    lod_counts = [0, 0, 0, 0]
    for p in people:
        if not is_instance_valid(p) or not (p is Townsfolk):
            continue
        var v: Townsfolk = p
        var l := 0
        if lod_on and not cams.is_empty() and not (v is HeroBody) and not (v is Cavalry) and not fighters.has(v) and not watched.has(v):
            l = _lod_level(cams, v.global_position)
        v.set_lod(l)
        lod_counts[l] += 1
    for a in animals:
        if not is_instance_valid(a) or not a.has_method("set_lod"):
            continue
        a.call("set_lod", _lod_level(cams, (a as Node3D).global_position) if lod_on and not cams.is_empty() else 0)

## ---------------------------------------------------------------- placement
## ONE rule for everything that stands on the ground: not in a carriageway,
## not inside a house, not on the square, not on another structure, not in
## the wall or the river. A tree in the middle of a road was a bug in every
## scatter pass that had its own ad-hoc test; they all use this now.
func _collect_road_segs() -> void:
    if _auth_on:
        return
    var done := {}
    for cell in road_cells:
        for n in Hex.neighbours(cell):
            if not road_cells.has(n):
                continue
            var key := "%d,%d|%d,%d" % [mini(cell.x, n.x), mini(cell.y, n.y), maxi(cell.x, n.x), maxi(cell.y, n.y)]
            if done.has(key):
                continue
            done[key] = true
            _road_segs.append([Hex.pos(cell.x, cell.y), Hex.pos(n.x, n.y), ROAD_W * 0.5])
    # a road cell with no road neighbour is still a paved patch
    for cell in road_cells:
        var c := Hex.pos(cell.x, cell.y)
        _road_segs.append([c, c, ROAD_W * 0.5])

func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
    var ab := Vector2(b.x - a.x, b.z - a.z)
    var ap := Vector2(p.x - a.x, p.z - a.z)
    var l2 := ab.length_squared()
    var t := 0.0
    if l2 > 0.0001:
        t = clampf(ap.dot(ab) / l2, 0.0, 1.0)
    return (ap - ab * t).length()

## distance from p to the nearest road EDGE (negative = on the road)
func road_dist(p: Vector3) -> float:
    var best := 1e9
    for sg in _road_segs:
        var d: float = _seg_dist(p, sg[0], sg[1]) - float(sg[2])
        if d < best:
            best = d
    return best

## D42: what a foot lands on here, for footstep sounds (Townsfolk._gait_step).
## The river bridge is wood, the open water its own splash, the cobbled streets
## and the market paving stone, everything else grass. Cheap - once a stride.
func surface_at(p: Vector3) -> String:
    var rd := river_dist(p.x, p.z)
    if absf(p.z - _bridge_z) < RIVER_W + 2.0 and absf(p.x) < 6.0 and rd < RIVER_W + RIVER_BANK:
        return "wood"
    if rd < RIVER_W:
        return "water"
    if road_dist(p) < 0.4:
        return "stone"
    if _market_pos != Vector3.ZERO and Vector2(p.x - _market_pos.x, p.z - _market_pos.z).length() < 20.0:
        return "stone"
    return "grass"

func _plot_r(plot: Dictionary) -> float:
    var sh: String = String(plot.get("shape", "a"))
    var dep: float = float((HOUSES.get(sh, {"depth": 10.0}) as Dictionary)["depth"])
    return dep * 0.5 + 1.2

func is_clear(p: Vector3, r: float, near_facade := false) -> bool:
    if road_dist(p) < r + 0.5:
        return false
    if _market_pos != Vector3.ZERO and Vector2(p.x - _market_pos.x, p.z - _market_pos.z).length() < 20.0 + r:
        return false
    if not near_facade:
        for plot in plots:
            var pp: Vector3 = plot["pos"]
            if Vector2(p.x - pp.x, p.z - pp.z).length() < _plot_r(plot) + r:
                return false
    for o in _objs:
        var op: Vector3 = o[0]
        if Vector2(p.x - op.x, p.z - op.z).length() < float(o[1]) + r:
            return false
    if river_pts.size() > 1 and river_dist(p.x, p.z) < RIVER_W + 1.5 + r:
        return false
    if _wall_info.has("ax"):
        var ax: float = float(_wall_info["ax"])
        var az: float = float(_wall_info["az"])
        var e := sqrt(pow(p.x / ax, 2.0) + pow(p.z / az, 2.0))
        if absf(e - 1.0) * minf(ax, az) < 3.5 + r:
            return false
    return true

## Countryside: trees on the hills outside the wall, never on the gate roads.
func _scatter_country() -> void:
    if not _wall_info.has("ax"):
        return
    var ax: float = float(_wall_info["ax"])
    var az: float = float(_wall_info["az"])
    var rng := RandomNumberGenerator.new()
    rng.seed = 808
    var ext: float = maxf(Hex.COLS * Hex.COL_W, Hex.ROWS * Hex.ROW_H) * 0.78
    var made := 0
    var tries := 0
    while made < 170 and tries < 2500:
        tries += 1
        var p := Vector3(rng.randf_range(-ext, ext), 0.0, rng.randf_range(-ext, ext))
        if sqrt(pow(p.x / ax, 2.0) + pow(p.z / az, 2.0)) < 1.08:
            continue
        var is_tree := rng.randf() < 0.8
        var r := 1.8 if is_tree else 0.9
        if not is_clear(p, r):
            continue
        var pool: Array = TREES if is_tree else BUSHES
        var nm: String = String(pool[rng.randi() % pool.size()])
        if _spawn(NATURE, nm, p, rng.randf_range(0.0, TAU),
                rng.randf_range(0.9, 1.5) if is_tree else rng.randf_range(0.8, 1.2)):
            _objs.append([p, r])
            made += 1
            _nature_made += 1

## ---------------------------------------------------------------- shops
## A shop is a house that WORKS: its frontage, a yard beside it where the
## trade happens in the open, and a sign at the street. The yard takes the
## place of the next plot along, so nothing is built on top of it.
const SHOP_PLAN := [
    ["blacksmith", "craft", "Blacksmith"],
    ["blacksmith", "craft", "Blacksmith"],
    ["armorer", "craft", "Armourer"],
    ["armorer", "garrison", "Armourer"],
    ["apothecary", "temple", "Apothecary"],
    ["apothecary", "market", "Potions & Remedies"],
    ["store", "market", "General Store"],
    ["store", "homes_s", "General Store"],
    ["tavern", "market", "Tavern & Inn"],
    ["tavern", "homes_w", "Tavern & Inn"],
]
const SHOP_TINT := {"blacksmith": Color(0.95, 0.55, 0.25), "armorer": Color(0.75, 0.80, 0.90),
    "apothecary": Color(0.55, 0.95, 0.55), "store": Color(0.95, 0.85, 0.55), "tavern": Color(0.95, 0.70, 0.45)}

func _fwd(plot: Dictionary) -> Vector3:
    var yaw: float = float(plot["yaw"])
    return Vector3(sin(yaw), 0.0, cos(yaw))

func _pick_shops() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 3131
    for row in SHOP_PLAN:
        var kind: String = row[0]
        var dist: String = row[1]
        var cands: Array = []
        for plot in plots:
            if plot.has("shop") or plot.has("landmark") or String(plot["district"]) != dist:
                continue
            # street-facing ones only (the back rank faces away from the road)
            var door: Vector3 = plot["pos"] + _fwd(plot) * (_plot_r(plot) + 1.0)
            if road_dist(door) > 3.5:
                continue
            cands.append(plot)
        if cands.is_empty():
            continue
        # shops crowd toward the market; craft trades anywhere in their quarter
        if kind == "store" or kind == "tavern" or kind == "apothecary":
            cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
                return _dist_to_market(a["pos"]) < _dist_to_market(b["pos"]))
        var placed := false
        for i in range(mini(cands.size(), 12)):
            var plot: Dictionary = cands[i] if kind != "blacksmith" and kind != "armorer" else cands[rng.randi() % cands.size()]
            var f := _fwd(plot)
            var side := Vector3(-f.z, 0.0, f.x)
            for sgn in [1.0, -1.0]:
                var yard: Vector3 = plot["pos"] + side * (float(sgn) * 9.0) + f * 1.0
                if road_dist(yard) < 4.6:
                    continue
                if _dist_to_market(yard) < 24.0:
                    continue
                if river_dist(yard.x, yard.z) < RIVER_W + RIVER_BANK + 4.0:
                    continue
                var clash := false
                for o in _objs:
                    if (o[0] as Vector3).distance_to(yard) < float(o[1]) + 6.0:
                        clash = true
                var _yr0 := [Vector2(yard.x, yard.z), Vector2(side.x, side.z), Vector2(f.x, f.z), Vector2(4.6, 4.6)]
                for other in plots:
                    if other.has("landmark") and _rects_overlap(_yr0, _rect(other)):
                        clash = true      # v3: a shop yard never takes a landmark's ground (the Chief's Hall was cleared by one)
                for other in plots:
                    if other != plot and other.has("shop") and (other["pos"] as Vector3).distance_to(yard) < 12.0:
                        clash = true
                if clash:
                    continue
                # clear the yard: any house standing on it goes
                var kept := []
                for other in plots:
                    var yr := [Vector2(yard.x, yard.z), Vector2(side.x, side.z), Vector2(f.x, f.z), Vector2(4.6, 4.6)]
                    if other == plot or not _rects_overlap(yr, _rect(other)):
                        kept.append(other)
                plots = kept
                plot["shop"] = kind
                plot["sign"] = row[2]
                plot["yard"] = yard
                plot["side"] = side * float(sgn)
                _objs.append([yard, 4.6])
                placed = true
                break
            if placed:
                break

func _dist_to_market(p: Vector3) -> float:
    return Vector2(p.x - _market_pos.x, p.z - _market_pos.z).length()

## place a prop in a yard's own frame: x along the street, z toward it
func _yard(nm: String, y: Vector3, side: Vector3, f: Vector3, x: float, z: float,
           yaw_off: float = 0.0, dir: String = PROPS) -> Node3D:
    var p := y + side * x + f * z
    var yaw := atan2(f.x, f.z) + yaw_off
    var path := dir + nm + ".gltf"
    if not ResourceLoader.exists(path):
        return null
    if not _scene.has(path):
        _scene[path] = load(path)
    var n: Node3D = _scene[path].instantiate()
    if dir == PROPS:
        n.scale = Vector3.ONE * PROP_SCALE
    n.position = Vector3(p.x, height_at(p.x, p.z), p.z)
    n.rotation.y = yaw
    add_child(n)
    Rig.fix_vcol(n)
    if nm.begins_with("Banner"):
        _rest_on_ground(n)
    if dir == MKPROPS:
        _dress(n, "red")
    _props_made += 1
    _solid_of(n)
    return n

## Mr E 14 Dec: banner stands stood half through the ground. Lift a placed prop so
## the lowest point of its meshes rests on the terrain under it (never lowers it).
func _rest_on_ground(n: Node3D) -> void:
    var low := 1e9
    var st: Array = [n]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is MeshInstance3D:
            var mi: MeshInstance3D = c
            var ab: AABB = mi.global_transform * mi.get_aabb()
            low = minf(low, ab.position.y)
        for g in c.get_children():
            st.append(g)
    if low > 1e8:
        return
    var gy := float(height_at(n.global_position.x, n.global_position.z))
    if low < gy - 0.03:
        n.position.y += gy - low

## top of a placed model, so things can sit ON a table instead of in it
func _top(n: Node3D) -> float:
    var top := -1e9
    var st: Array = [n]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is MeshInstance3D:
            var mi: MeshInstance3D = c
            var ab: AABB = mi.global_transform * mi.get_aabb()
            top = maxf(top, ab.end.y)
        for g in c.get_children():
            st.append(g)
    return top

func _on_top(nm: String, table: Node3D, dx: float, dz: float, yaw: float = 0.0) -> void:
    if table == null:
        return
    var path := PROPS + nm + ".gltf"
    if not ResourceLoader.exists(path):
        return
    if not _scene.has(path):
        _scene[path] = load(path)
    var n: Node3D = _scene[path].instantiate()
    n.scale = Vector3.ONE * PROP_SCALE
    var b := table.global_transform.basis
    var p := table.global_position + b.x.normalized() * dx + b.z.normalized() * dz
    n.position = Vector3(p.x, _top(table) - 0.02, p.z)
    n.rotation.y = table.rotation.y + yaw
    add_child(n)
    Rig.fix_vcol(n)
    _props_made += 1

## Mr E 14 Dec: the cart stalls had no merchandise. Counter height = the highest wide, flat
## piece of the stall that sits well under its awning/posts (fallback: a metre up).
func _counter_y(n: Node3D) -> float:
    var gy := float(height_at(n.global_position.x, n.global_position.z))
    var flat := _flat_top(n, gy + 0.6, gy + 1.7)
    if flat > -1e8:
        return flat
    var top := _top(n)
    var best := -1e9
    var st: Array = [n]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is MeshInstance3D:
            var mi: MeshInstance3D = c
            var ab: AABB = mi.global_transform * mi.get_aabb()
            if ab.size.y < 0.45 and maxf(ab.size.x, ab.size.z) > 0.9 and ab.end.y > gy + 0.5 and ab.end.y < gy + (top - gy) * 0.7:
                best = maxf(best, ab.end.y)
        for g in c.get_children():
            st.append(g)
    return best if best > -1e8 else gy + 1.0

## Mr E 13 Dec / audit: a counter held one to three small things and the stalls read as empty. Each trade now
## fills its counter end to end and stands a crate or a barrel at its front corners.
## the height between lo and hi that carries the most upward-facing surface: a counter or a table top, even when
## the whole stall is one mesh
func _flat_top(n: Node3D, lo: float, hi: float) -> float:
    var area := {}
    var all: Array = n.find_children("*", "MeshInstance3D", true, false)
    if n is MeshInstance3D:
        all.append(n)
    for mi: MeshInstance3D in all:
        if mi.mesh == null:
            continue
        var f := mi.mesh.get_faces()
        for i in range(0, f.size() - 2, 3):
            var a: Vector3 = mi.global_transform * f[i]
            var b: Vector3 = mi.global_transform * f[i + 1]
            var c: Vector3 = mi.global_transform * f[i + 2]
            var cr := (b - a).cross(c - a)
            var sz := cr.length()
            if sz < 0.0001 or absf(cr.y) < sz * 0.9 or a.y < lo or a.y > hi:
                continue
            var k := roundi(a.y * 20.0)
            area[k] = float(area.get(k, 0.0)) + sz * 0.5
    var best := -1e9
    var most := 0.25                    # a rail or a peg is not a counter
    for k in area:
        var total: float = float(area[k])
        # tops and undersides weigh the same here (either winding), so take the higher face of a board
        if total > most or (total > most * 0.8 and float(k) / 20.0 > best):
            most = maxf(most, total)
            best = float(k) / 20.0
    return best

const STALL_WARES := [
    ["FarmCrate_Apple", "FarmCrate_Carrot", "Bag", "FarmCrate_Apple", "Bucket_Wooden_1"],   # greengrocer
    ["Potion_1", "SmallBottles_1", "Potion_2", "Potion_4", "SmallBottles_1"],               # apothecary
    ["Pot_1", "Mug", "Vase_2", "Vase_4", "Bag"],                                            # potter
    ["CandleStick_Triple", "Coin_Pile", "Chalice", "Book_Stack_1", "Scroll_1"],             # curios
    ["Pouch_Large", "Rope_1", "Bucket_Metal", "Bag", "Chain_Coil"],                         # chandler
    ["Carrot", "FarmCrate_Carrot", "Mug", "Bottle_1", "FarmCrate_Apple"],                   # farm table
]
const STALL_FRONT := [["FarmCrate_Apple", "FarmCrate_Carrot"], ["Barrel", "Crate_Wooden"], ["Pot_1", "Barrel"],
    ["Crate_Wooden", "Chest_Wood"], ["Barrel", "Bag"], ["Barrel_Apples", "FarmCrate_Carrot"]]

func _stock_stall(n: Node3D, seed_v: int) -> void:
    if n == null or not is_instance_valid(n):
        return
    var r := RandomNumberGenerator.new()
    r.seed = 7000 + seed_v
    var cy := _counter_y(n)
    var bx := n.global_transform.basis.x.normalized()
    var bz := n.global_transform.basis.z.normalized()
    var wares: Array = STALL_WARES[seed_v % STALL_WARES.size()]
    for i in range(wares.size()):
        var x := (float(i) - 2.0) * 0.38
        var p := n.global_position + bx * x + bz * r.randf_range(-0.04, 0.10)
        _stall_item(String(wares[i]), Vector3(p.x, cy - 0.02, p.z), n.rotation.y + r.randf_range(-0.4, 0.4), 0.38)
    var front: Array = STALL_FRONT[seed_v % STALL_FRONT.size()]
    for k in range(2):
        var q := n.global_position + bx * (1.35 if k == 0 else -1.35) + bz * 0.75
        _stall_item(String(front[k]), Vector3(q.x, height_at(q.x, q.z), q.z), n.rotation.y + r.randf_range(-0.5, 0.5), 0.8)

## one prop, shrunk to at most `wide` metres across and set with its foot at `at`
func _stall_item(nm: String, at: Vector3, yaw: float, wide: float) -> void:
    var path := PROPS + nm + ".gltf"
    if not ResourceLoader.exists(path):
        return
    if not _scene.has(path):
        _scene[path] = load(path)
    var g: Node3D = _scene[path].instantiate()
    add_child(g)
    var box := AABB()
    var first := true
    var all: Array = g.find_children("*", "MeshInstance3D", true, false)
    if g is MeshInstance3D:
        all.append(g)
    for m: MeshInstance3D in all:
        var ab: AABB = g.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
        box = ab if first else box.merge(ab)
        first = false
    var k := PROP_SCALE * 0.85
    if not first:
        k = minf(k, wide / maxf(maxf(box.size.x, box.size.z), 0.05))
    g.scale = Vector3.ONE * k
    g.position = at - Vector3(0, box.position.y * k, 0)
    g.rotation.y = yaw
    Rig.fix_vcol(g)
    _props_made += 1

func _glow(pos: Vector3, col: Color, energy: float, rng_m: float) -> void:
    var l := OmniLight3D.new()
    l.light_color = col
    l.light_energy = energy
    l.omni_range = rng_m
    l.position = pos
    add_child(l)

var _keepers_posted := 0   # FX-17 #12: shopkeepers set at their counters

## FX-18 D: which townsfolk still render pale? Every body's surfaces AFTER the mayo fallback ran: role, model, mesh,
## texture or not, albedo. Prints one [MAYO-AUDIT] line per pale-looking untextured surface plus a per-model summary.
## FX-21: one fake viewer enlists and takes the first posted job through the real Errand.accept path (what the hub's
## order desk calls), so the per-hero errand block and the claim/complete lines are exercised. Offline, saves nothing.
func _selftest_errand() -> void:
    get_tree().create_timer(6.0, true, false, true).timeout.connect(func() -> void: chat_line("2001", "ErrandTester", "!enlist knight"))
    get_tree().create_timer(15.0, true, false, true).timeout.connect(func() -> void:
        var board: Array = errand.posted()
        if board.is_empty():
            print("[SELFTEST] errand: board empty")
            return
        print("[SELFTEST] errand accept -> ", errand.accept("2001", String((board[0] as Dictionary).get("id", "")))))
    # real viewer wins: a second hero takes a job an NPC already holds (NPC claims land from ~8 s on)
    get_tree().create_timer(21.0, true, false, true).timeout.connect(func() -> void: chat_line("2002", "ErrandRival", "!enlist knight"))
    _errand_rival_poll(0)

## FX-19: a bogus-hero reclaim redemption through the real handler (no socket, no Helix: offline), and the J dump on a merchant
func _selftest_reclaim() -> void:
    var es := TwitchEventSub.new()
    es.name = "SelftestEventSub"
    add_child(es)
    es.town = self
    es.offline = true
    es.reward_ids = {"reclaim": "selftest-rid"}
    es.handle_event("channel.channel_points_custom_reward_redemption.add", {"user_id": "fx19-selftest", "user_name": "FX19Tester", "user_login": "",
            "user_input": "Nobody The Bogus", "reward": {"id": "selftest-rid", "title": "Bellmire: Reclaim My Hero's Bag", "cost": 500}, "id": ""})
    print("[SELFTEST] bogus reclaim sent")

## FX-19 B: three civilians stood in a row, photographed SIDE-ON by a throwaway camera (the panes are top-down)
func _selftest_lineup() -> void:
    var folks: Array = []
    for c in get_children():
        if c is Townsfolk and (c as Townsfolk).rank < 0 and (c as Townsfolk).visible and not (c as Townsfolk).inside:
            if String((c as Townsfolk).role) == "merchant":
                folks.push_front(c)
            else:
                folks.append(c)
    if folks.size() < 3:
        print("[SELFTEST] lineup: only ", folks.size(), " civilians")
        return
    var base: Vector3 = _market_pos + Vector3(14.0, 0.0, 10.0)
    base = call("keep_walkable", base)
    var shown: Array = []
    for i in range(3):
        var f: Townsfolk = folks[i]
        f.process_mode = Node.PROCESS_MODE_DISABLED
        f.global_position = Vector3(base.x + (i - 1) * 1.7, height_at(base.x, base.z), base.z)
        f.rotation.y = 0.0
        shown.append("%s(%s)" % [f.name, f.role])
    var vp := SubViewport.new()
    vp.size = Vector2i(1200, 500)
    vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    add_child(vp)
    var cam := Camera3D.new()
    cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # cameras move in _process; bodies are interpolated
    cam.fov = 38.0
    vp.add_child(cam)
    cam.global_position = Vector3(base.x, height_at(base.x, base.z) + 1.15, base.z + 5.2)
    cam.look_at(Vector3(base.x, height_at(base.x, base.z) + 0.9, base.z))
    cam.make_current()
    await get_tree().create_timer(0.6, true, false, true).timeout
    var img := vp.get_texture().get_image()
    var dir := OS.get_environment("JESTS_SHOT")
    if dir == "":
        dir = "user://"
    DirAccess.make_dir_recursive_absolute(dir)
    var path := dir + "/side_on_three_civilians.png"
    print("[SELFTEST] lineup ", shown, " saved=", img.save_png(path), " ", path)
    vp.queue_free()

func _selftest_dump() -> void:
    var eye: Node = null
    for c in get_children():
        if c is RtsCamera:
            eye = c
    var pick: Node3D = null
    for c in get_children():
        if c is Townsfolk and String((c as Townsfolk).role) == "merchant" and (c as Townsfolk).visible:
            pick = c
            break
    if eye == null or pick == null:
        print("[SELFTEST] dump: no camera/merchant (eye=", eye != null, " merchant=", pick != null, ")")
        return
    eye.selected = pick
    print("[SELFTEST] J on merchant ", pick.name)
    eye._dump_mesh_color()

func _save_shot(dir: String, secs: int) -> void:
    var img := get_viewport().get_texture().get_image()
    if img == null:
        print("[SHOT] FAILED no image at ", secs)
        return
    DirAccess.make_dir_recursive_absolute(dir)
    var path := "%s/shot_%03ds.png" % [dir, secs]
    var err := img.save_png(path)
    print("[SHOT] saved ", path, " err=", err, " size=", img.get_size())

func _audit_mayo() -> void:
    var by_model := {}
    var bad := 0
    for v in people:
        if not is_instance_valid(v):
            continue
        var key := "%s|%s" % [v.model, v.role]
        if not by_model.has(key):
            by_model[key] = {"bodies": 0, "pale": 0}
        by_model[key]["bodies"] += 1
        var st: Array = [v]
        while not st.is_empty():
            var n: Node = st.pop_back()
            for ch in n.get_children():
                st.append(ch)
            if not (n is MeshInstance3D) or (n as MeshInstance3D).mesh == null:
                continue
            var mi := n as MeshInstance3D
            for i in mi.mesh.get_surface_count():
                var m: Material = mi.get_active_material(i)
                var tex := false
                var c := Color(1, 1, 1)
                if m is StandardMaterial3D:
                    tex = (m as StandardMaterial3D).albedo_texture != null
                    c = (m as StandardMaterial3D).albedo_color
                elif m == null:
                    c = Color(1, 1, 1)
                else:
                    continue
                var mx := maxf(maxf(c.r, c.g), c.b)
                var mn := minf(minf(c.r, c.g), c.b)
                var sat := 0.0 if mx <= 0.0 else (mx - mn) / mx
                if not tex and mx > 0.6 and sat < 0.35:
                    bad += 1
                    by_model[key]["pale"] += 1
                    if bad <= 40:
                        print("[MAYO-AUDIT] name=%s role=%s model=%s mesh=%s albedo=(%.2f,%.2f,%.2f) mat=%s" % [v.person_name, v.role, v.model, mi.name, c.r, c.g, c.b, "null" if m == null else m.get_class()])
    for k in by_model:
        print("[MAYO-AUDIT] summary ", k, " bodies=", by_model[k]["bodies"], " pale_surfaces=", by_model[k]["pale"])
    print("[MAYO-AUDIT] total_pale_surfaces=", bad)

## FX-18 K: self-driven run (JESTS_SELFTEST=delve + JESTS_NO_PERSIST=1 + JESTS_NO_TWITCH=1): six fake viewers
## enlist and !delve, the clock runs at 4x, and the log carries the evidence. Posts nowhere, saves nothing.
func _selftest_delve() -> void:
    Engine.time_scale = 4.0
    var V := [["1001", "JestFan", "knight"], ["1002", "MossyMage", "mage"], ["1003", "QuietArrow", "ranger"],
              ["1004", "BigAxe", "barbarian"], ["1005", "DawnCleric", "cleric"], ["1006", "Stabbity", "rogue"]]
    var t := 6.0
    for i in V.size():
        get_tree().create_timer(t, true, false, true).timeout.connect(func() -> void: chat_line(V[i][0], V[i][1], "!enlist " + V[i][2]))
        t += 1.5
    for i in V.size():
        get_tree().create_timer(t, true, false, true).timeout.connect(func() -> void: _on_delve(V[i][0]))      # FX-16: !delve now costs points; a redemption lands here
        t += 1.5
    get_tree().create_timer(5.0, true, false, true).timeout.connect(func() -> void:
        Delve.betray_chance = 1.0      # FX-16: see a betrayal in one run
        for u in ["1004", "1005"]:
            get_node("Morality").shift(u, -30, "selftest"))
    print("[SELFTEST] delve queued, 6 viewers, time_scale=4")

## FX-18 C: every 15 s, how bunched is the town? Nearest-neighbour distance over the bodies out of doors, and the
## pairs closer than 0.8 m that are NOT at an explicit gathering spot (market, tavern yard, festival square).
## FX-18 C: bodies stacked inside each other (< 0.45 m) are the "4 rings in one" Mr E saw: the soft separation
## cannot move a body whose pushes all land in a footprint (door/stall), so every 2 s a stacked body is set down on the
## nearest walkable spot >= 0.9 m from the one it overlaps. Indoors, led, carting and stay-post bodies are left alone.
var _destack_t := 2.0
var _destack_total := 0
func _destack_pass(delta: float) -> void:
    _destack_t -= delta
    if _destack_t > 0.0:
        return
    _destack_t = 2.0
    var moved := 0
    var n := people.size()
    for i in n:
        var a: Townsfolk = people[i]
        if not is_instance_valid(a) or not a.visible or a.inside or a.stay or a.leader != null or a.cart != null or a.global_position.y < -50.0:
            continue
        for j in range(i + 1, n):
            var b: Townsfolk = people[j]
            if not is_instance_valid(b) or not b.visible or b.inside or b.global_position.y < -50.0:
                continue
            if Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length() >= 0.45:
                continue
            var base := a.global_position
            var placed := false
            for k in 8:
                var ang := float(k) * TAU / 8.0 + float(a.get_instance_id() % 7)
                var cand: Vector3 = keep_walkable(base + Vector3(cos(ang), 0.0, sin(ang)) * 1.0)
                if Vector2(cand.x - b.global_position.x, cand.z - b.global_position.z).length() >= 0.8:
                    a.global_position = Vector3(cand.x, height_at(cand.x, cand.z), cand.z)
                    placed = true
                    moved += 1
                    break
            if placed:
                break
    if moved > 0:
        _destack_total += moved
        print("[DESTACK] moved=%d total=%d" % [moved, _destack_total])

var _bunch_t := 15.0
func _bunching_pass(delta: float) -> void:
    _bunch_t -= delta
    if _bunch_t > 0.0:
        return
    _bunch_t = 15.0
    var pts: Array = []
    for v in people:
        if is_instance_valid(v) and v.visible and not v.inside and v.global_position.y > -50.0:
            pts.append(v)
    var n := pts.size()
    var gather: Array = []
    for g in [_market_pos, tavern_at]:
        if g is Vector3 and g != Vector3.ZERO and g != Vector3.INF:
            gather.append(g)
    var sum_nn := 0.0
    var close := 0
    var worst := ""
    var worst_d := 99.0
    for i in n:
        var a: Townsfolk = pts[i]
        var nn := 99.0
        for j in n:
            if i == j:
                continue
            var b: Townsfolk = pts[j]
            var d := Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()
            nn = minf(nn, d)
            if j > i and d < 0.8:
                var at_g := false
                for gp in gather:
                    if Vector2(a.global_position.x - gp.x, a.global_position.z - gp.z).length() < 14.0:
                        at_g = true
                if not at_g:
                    close += 1
                    if d < worst_d:
                        worst_d = d
                        worst = "%s/%s role=%s/%s at=(%.0f,%.0f)" % [a.person_name, b.person_name, a.role, b.role, a.global_position.x, a.global_position.z]
        if nn < 99.0:
            sum_nn += nn
    print("[BUNCHING] n=%d avg_nn=%.2f pairs_lt_0.8_outside_gathering=%d %s" % [n, sum_nn / maxf(1.0, float(n)), close, ("worst=" + worst) if worst != "" else ""])

## ---- Dec 15: the bigger prop packs. assets/local_only/ holds the Tavern & Guild MegaPack and the
## Natan demo packs: their licences forbid redistribution, so that folder is git-ignored and lives on
## this PC only. Every call here quietly does nothing when a model is missing, so a fresh clone still
## runs (just barer). KayKit Weapons Bits (CC0) are committed under assets/props/kw/.
const LOCAL_TAV := "res://assets/local_only/tavern/"
const LOCAL_DEMO := "res://assets/local_only/demo/"
const KW := "res://assets/props/kw/"

func _lput(dir: String, nm: String, p: Vector3, yaw: float, sc := 1.5, solid := true) -> Node3D:
    if not (ResourceLoader.exists(dir + nm + ".glb") or ResourceLoader.exists(dir + nm + ".gltf")):
        return null
    return _spawn_raw(dir, nm, Vector3(p.x, height_at(p.x, p.z), p.z), yaw, sc, solid)

## a spot in a shop yard's own frame (x along the street, z toward it)
func _lyard(kind: String, nm: String, x: float, z: float, yaw_off := 0.0, sc := 1.5, v := "_V1", dir := LOCAL_TAV) -> Node3D:
    if not _shop_frame.has(kind):
        return null
    var fr: Array = _shop_frame[kind]
    var y: Vector3 = fr[0]
    var side: Vector3 = fr[1]
    var f: Vector3 = fr[2]
    var p := y + side * x + f * z
    return _lput(dir, nm + v, p, atan2(f.x, f.z) + yaw_off, sc)

func _dress_local() -> void:
    # the inn's yard: a keg, a hitching post, a cart, logs for the fire, a bench
    _lyard("tavern", "Giant_Ale_Keg", 3.5, -3.1, 0.3)
    _lyard("tavern", "Standing_Barrel", 3.8, -1.7)
    _lyard("tavern", "Firewood_Log_Pile", -3.5, -3.3)
    _lyard("tavern", "Wooden_Bench", 1.9, 3.0, PI)
    _lyard("tavern", "Merchant_Hand_Cart", 3.6, 3.0, 0.4)
    _lyard("tavern", "Horse_Hitching_Post", -1.2, 4.6, PI * 0.5)
    _lyard("tavern", "Table_Candelabra", -0.6, 0.0, 0.0, 1.2)
    _lyard("tavern", "Tavern_Hanging_Sign", -3.9, 3.4, 0.0)
    # smithy and armoury: a display rack and an armour stand each
    _lyard("blacksmith", "Weapon_Display_Rack", 2.6, 0.8, PI, 1.5, "_V2")
    _lyard("blacksmith", "Knight_Armor_Stand", 3.4, -1.0, PI, 1.5, "_V2")
    _lyard("blacksmith", "blacksmith_anvil_01", -3.0, 1.2, 0.5, 1.6, "", LOCAL_DEMO)
    _lyard("blacksmith", "hammer_and_tongs_01", -3.0, 2.6, 0.2, 1.6, "", LOCAL_DEMO)
    _lyard("armorer", "Knight_Armor_Stand", 2.6, 0.6, PI, 1.5, "_V2")
    _lyard("armorer", "Weapon_Display_Rack", ARMOR_RACK.x, ARMOR_RACK.y, PI, 1.5, "_V2")
    # the general store and the apothecary
    _lyard("store", "Flour_Grain_Sacks", -3.4, 1.8)
    _lyard("store", "Wine_Barrel_Rack", 3.5, -2.0)
    _lyard("store", "Merchant_Hand_Cart", 3.6, 2.4, 0.3)
    _lyard("apothecary", "Wooden_Storage_Crate", 3.2, 0.2)
    _lyard("apothecary", "candle_bottle_stall_01", -3.2, 2.4, 0.0, 1.4, "", LOCAL_DEMO)
    _dress_plaza_stage()
    _dress_guild_corner()

## a bard's stage on the square, on the side furthest from the roads, facing the market
func _dress_plaza_stage() -> void:
    if _market_pos == Vector3.ZERO:
        return
    var best := 0.0
    var best_a := -1.0
    for i in range(24):
        var ang := float(i) * TAU / 24.0
        var q := _market_pos + Vector3(cos(ang), 0, sin(ang)) * 15.0
        var rd := road_dist(q)
        if rd > best:
            best = rd
            best_a = ang
    if best_a < 0.0:
        return
    var dir := Vector3(cos(best_a), 0, sin(best_a))
    var at := _market_pos + dir * 15.0
    var yaw := atan2(-dir.x, -dir.z)                      # the stage faces the market
    var tang := Vector3(-dir.z, 0, dir.x)
    _lput(LOCAL_TAV, "Bard_Wooden_Stage_V1", at, yaw, 1.8)
    _lput(LOCAL_TAV, "Lute_On_Stand_V1", at + tang * 1.2, yaw, 1.5, false)
    _lput(LOCAL_TAV, "Tavern_War_Drum_V1", at - tang * 1.4, yaw, 1.5)
    _lput(LOCAL_TAV, "Dice_Card_Table_V1", at - dir * 6.0 + tang * 5.0, yaw, 1.5)
    _lput(LOCAL_TAV, "Quest_Notice_Board_V2", _market_pos + dir.rotated(Vector3.UP, 1.1) * 11.0, yaw + 1.1, 1.6)
    _lput(LOCAL_TAV, "Guild_Banner_Wall_V2", _market_pos + dir.rotated(Vector3.UP, -1.1) * 11.0, yaw - 1.1, 1.6)
    _lput(LOCAL_DEMO, "armored_knight_statue_01", _market_pos + dir.rotated(Vector3.UP, PI) * 12.0, yaw + PI, 1.8)
    _lput(LOCAL_DEMO, "crystal_water_fountain_01", _market_pos + dir.rotated(Vector3.UP, PI * 0.5) * 12.0, 0.0, 1.8)

## the guild's corner beside the shooting range: racks, armour, the war-map table, a chest, and
## CC0 weapons planted blade-up in the sand like a muster ground
func _dress_guild_corner() -> void:
    var ge := _gate(1.0)
    var o := ge + Vector3(14.0, 0, 24.0)
    var side := Vector3(0, 0, 1)
    var f := Vector3(1, 0, 0)
    var yaw := atan2(f.x, f.z)
    var base := o + side * 13.0 + f * 4.0
    _lput(LOCAL_TAV, "War_Map_Table_V2", base, yaw + PI * 0.5, 1.6)
    _lput(LOCAL_TAV, "Weapon_Display_Rack_V2", base + side * 4.0, yaw + PI * 0.5, 1.5)
    _lput(LOCAL_TAV, "Weapon_Display_Rack_V2", base + side * 4.0 + f * 5.0, yaw + PI * 0.5, 1.5)
    _lput(LOCAL_TAV, "Knight_Armor_Stand_V2", base - side * 3.0 + f * 1.5, yaw + PI, 1.5)
    _lput(LOCAL_TAV, "Knight_Armor_Stand_V2", base - side * 3.0 + f * 4.5, yaw + PI, 1.5)
    _lput(LOCAL_TAV, "Treasure_Chest_Gold_V2", base + side * 1.6 - f * 3.5, yaw, 1.4)
    _lput(LOCAL_TAV, "Quest_Notice_Board_V2", base - side * 6.5, yaw, 1.6)
    var planted := ["sword_A", "sword_C", "axe_A", "hammer_A", "spear_A", "halberd", "shield_B", "sword_E"]
    for i in range(planted.size()):
        var wp := base + f * (7.0 + float(i) * 1.3) + side * (-1.5 + float(i % 3) * 1.1)
        var n := _lput(KW, String(planted[i]), wp, float(i) * 0.9, 1.9, false)
        if n != null:
            n.rotation.z = (-0.12 if i % 2 == 0 else 0.1)

func _dress_shops() -> void:
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    wood.uv1_scale = Vector3(0.35, 0.35, 0.35)
    wood.albedo_color = Color(0.62, 0.48, 0.36)
    for plot in plots:
        if not plot.has("shop"):
            continue
        var kind: String = plot["shop"]
        var y: Vector3 = plot["yard"]
        var side: Vector3 = plot["side"]
        var f := _fwd(plot)
        var g := height_at(y.x, y.z)
        shops.append([kind, y, f])
        _shop_frame[kind] = [y, side, f]
        # fence along the back and the far side of the yard
        for i in range(4):
            _yard("Prop_WoodenFence_Single", y, side, f, -3.0 + float(i) * 2.0, -4.2, 0.0, MKPROPS)
        for i in range(4):
            _yard("Prop_WoodenFence_Single", y, side, f, 4.2, -3.0 + float(i) * 2.0, PI * 0.5, MKPROPS)
        match kind:
            "blacksmith":
                _tier_rack(y + side * -1.8 + f * 1.4, f, side, "axe")
                # S314: load smithy yard art mesh (replaces procedural forge)
                var sp := y + side * 1.0 + f * -1.8
                var sy := atan2(f.x, f.z)
                var spath := "res://assets/buildings/town_smithy_t1.glb"
                if ResourceLoader.exists(spath):
                    var snd: Node3D = (load(spath) as PackedScene).instantiate()
                    snd.position = Vector3(sp.x, g, sp.z)
                    snd.rotation.y = sy
                    add_child(snd)
                    _smithy_node = snd
                    _smithy_pos = Vector3(sp.x, g, sp.z)
                    _smithy_yaw = sy
                _glow(Vector3(sp.x, g + 1.8, sp.z), Color(1.0, 0.55, 0.2), 2.2, 7.0)
            "armorer":
                _tier_rack(y + side * 0.6 + f * -1.6, f, side, "blade")
                _yard("WeaponStand", y, side, f, -2.4, -3.0)
                _yard("WeaponStand", y, side, f, 0.0, -3.1)
                _yard("Dummy", y, side, f, 2.4, -0.8, PI)
                _yard("Dummy", y, side, f, 2.4, 1.6, PI)
                _yard("Chest_Wood", y, side, f, -2.8, 0.6, 0.2)
                _yard("Peg_Rack", y, side, f, 2.8, -3.2)
                var tb := _yard("Table_Large", y, side, f, -0.6, 0.8)
                _on_top("Sword_Bronze", tb, -0.4, 0.0, 1.57)
                _on_top("Shield_Wooden", tb, 0.5, 0.0, 0.0)
                _on_top("Axe_Bronze", tb, 0.0, 0.25, 1.2)
            "apothecary":
                var cau := _yard("Cauldron", y, side, f, 1.2, -1.4)
                if cau != null:
                    var brew := StandardMaterial3D.new()
                    brew.albedo_color = Color(0.1, 0.6, 0.15)
                    brew.emission_enabled = true
                    brew.emission = Color(0.3, 1.0, 0.35)
                    brew.emission_energy_multiplier = 1.6
                    var disc := MeshInstance3D.new()
                    var dm := CylinderMesh.new()
                    var top := _top(cau)
                    dm.top_radius = 0.42 * PROP_SCALE
                    dm.bottom_radius = dm.top_radius
                    dm.height = 0.02
                    disc.mesh = dm
                    disc.material_override = brew
                    var cpos := cau.global_position
                    disc.position = Vector3(cpos.x, top - 0.12, cpos.z)
                    add_child(disc)
                    _glow(Vector3(cpos.x, top + 0.8, cpos.z), Color(0.4, 1.0, 0.45), 1.4, 5.0)
                # both are WALL shelves: hung on the back fence at hand height,
                # not stood on the dirt
                var sb := _yard("Shelf_Small_Bottles", y, side, f, -2.6, -3.95)
                if sb:
                    sb.position.y += 0.95
                var ss := _yard("Shelf_Simple", y, side, f, -0.6, -3.95)
                if ss:
                    ss.position.y += 0.8
                _shop_frame["apo_shelf"] = ss
                var t2 := _yard("Table_Large", y, side, f, -1.4, 0.9)
                _on_top("Potion_1", t2, -0.6, 0.0)
                _on_top("Potion_2", t2, -0.15, 0.1)
                _on_top("Potion_4", t2, 0.3, -0.05)
                _on_top("SmallBottles_1", t2, 0.7, 0.05)
                _yard("Vase_2", y, side, f, 2.8, 1.8)
                _yard("Pot_1", y, side, f, 3.0, -2.8)
            "store":
                _stock_stall(_yard("Stall_Cart_Empty", y, side, f, 0.0, 0.6), 99)
                _yard("Barrel_Apples", y, side, f, -2.6, -2.4)
                _yard("FarmCrate_Apple", y, side, f, -1.0, -3.0)
                _yard("FarmCrate_Carrot", y, side, f, 0.6, -3.1, 0.2)
                _yard("Bag", y, side, f, 2.4, -2.6)
                _yard("Bag", y, side, f, 3.0, -1.6, 1.1)
                _yard("Crate_Wooden", y, side, f, 2.8, 1.4, 0.4)
                _yard("Barrel", y, side, f, -2.8, 1.2)
            "tavern":
                for tz in [-1.6, 1.4]:
                    if _door_near(y + side * -0.6 + f * float(tz), 2.4) != Vector3.INF:
                        continue           # 27 Dec: a table here made the tavern door tight
                    var tt := _yard("Table_Large", y, side, f, -0.6, float(tz))
                    _on_top("Mug", tt, -0.4, 0.0)
                    _on_top("Mug", tt, 0.4, 0.1, 1.0)
                    _yard("Stool", y, side, f, -2.2, float(tz))
                    _yard("Stool", y, side, f, 1.0, float(tz))
                    # D17c: a stool either side of the table, each facing it
                    _seat(y + side * -2.2 + f * float(tz), side, "tavern")
                    _seat(y + side * 1.0 + f * float(tz), -side, "tavern")
                # two chairs drawn up at the table ends (Fantasy Props MegaKit)
                _yard("Chair_1", y, side, f, -0.6, 2.9, PI)
                _yard("Chair_1", y, side, f, -0.6, -3.1)
                _seat(y + side * -0.6 + f * 2.9, -f, "tavern")
                _seat(y + side * -0.6 + f * -3.1, f, "tavern")
                tavern_at = y
                _yard("Barrel_Holder", y, side, f, 2.9, -2.6)
                _yard("Barrel", y, side, f, 3.0, 0.4)
                _yard("Barrel", y, side, f, 3.0, 1.6, 0.6)
        # the sign: a post at the street edge of the yard, board facing the road
        _signpost(y + f * 3.6 - side * 3.4, f, String(plot["sign"]), wood,
                  SHOP_TINT.get(kind, Color(1, 1, 1)))
        # a lantern on the post so the trade is lit at night
        _glow(y + f * 3.6 - side * 3.4 + Vector3(0, g + 3.0, 0), Color(1.0, 0.75, 0.45), 0.6, 6.0)

## The goods on show, tier by tier (Gear.WEAPONS): plain steel, fine steel,
## runed (smoulders), dragontooth (burns). Each on its own peg with its price,
## so a viewer can SEE what the next tier buys.
var _rack_items: Array = []
var _cloth: StandardMaterial3D

## Tiers the town cannot make yet (Roster.town_tier, old sync_unlocks) hang on
## the rack under a dark cloth, unlit, marked "not yet made in Bellmire";
## when the town grows the cloth comes off.
## D64: the rack is the smithy's counter. A locked peg now says WHY - the rarity of the piece
## and the level the smithy would need - so what is on the shelf matches what its level allows.
func show_tiers(tier: int, shop_lv := 0) -> void:
    if _cloth == null:
        _cloth = StandardMaterial3D.new()
        _cloth.albedo_color = Color(0.14, 0.12, 0.11)
        _cloth.roughness = 1.0
    for it in _rack_items:
        var locked := int(it["t"]) > tier
        var n: Node3D = it["node"]
        if not is_instance_valid(n):
            continue
        for m in n.find_children("*", "MeshInstance3D", true, false):
            (m as MeshInstance3D).material_override = _cloth if locked else null
        if it["light"] != null and is_instance_valid(it["light"]):
            (it["light"] as OmniLight3D).visible = not locked
        if it["label"] != null and is_instance_valid(it["label"]):
            var lb: Label3D = it["label"]
            var why := "not yet made in Bellmire"
            if shop_lv > 0:
                # short lines: the pegs are a metre apart and the label is big (D64 shot)
                why = "%s\nsmithy lv %d" % [Economy.rarity_of(int(it["t"])), int(it["t"])]
            lb.text = (String(it["text"]).split("\n")[0] + "\n" + why) if locked else String(it["text"])
            lb.modulate = Color(0.55, 0.52, 0.5) if locked else (it["col"] as Color)

func _tier_rack(p: Vector3, f: Vector3, side: Vector3, family: String) -> void:
    var g := height_at(p.x, p.z)
    var yaw := atan2(f.x, f.z)
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    wood.albedo_color = Color(0.48, 0.36, 0.26)
    # a low board on two posts
    for sgn in [-1.0, 1.0]:
        var pp := p + side * (1.9 * float(sgn))
        _box(Vector3(0.14, 1.9, 0.14), Vector3(pp.x, g + 0.95, pp.z), wood, yaw)
    _box(Vector3(4.0, 0.12, 0.3), Vector3(p.x, g + 1.85, p.z), wood, yaw)
    _box(Vector3(4.0, 0.10, 0.24), Vector3(p.x, g + 0.35, p.z), wood, yaw)
    for t in range(1, 5):
        var path := Gear.weapon_path(family, t)
        if path == "" or not ResourceLoader.exists(path):
            continue
        var w: Dictionary = Gear.WEAPONS[t]
        var wp := p + side * (-1.5 + float(t - 1) * 1.0) + f * 0.12
        var n: Node3D = (load(path) as PackedScene).instantiate()
        n.scale = Vector3.ONE * float(w["scale"]) * 1.15
        n.position = Vector3(wp.x, g + 0.45, wp.z)
        n.rotation.y = yaw
        add_child(n)
        var item := {"t": t, "node": n, "light": null, "label": null, "text": "", "col": Color.WHITE}
        _rack_items.append(item)
        if float(w["glow"]) > 0.0:
            Gear.ignite(n, float(w["glow"]))
            # D18c: ignite leaves per-surface overrides; show_tiers later drapes
            # material_override (_cloth) over them, and that stacking is what
            # threw the 3 headless "Parameter 'material' is null" errors (the
            # dummy renderer, once per draped rack mesh). Bake the lit material
            # into a unique mesh so rack weapons carry no surface overrides.
            for m in ([n as Node] + n.find_children("*", "MeshInstance3D", true, false)):
                if m is MeshInstance3D:
                    var mi2 := m as MeshInstance3D
                    if mi2.mesh == null:
                        continue
                    var baked: Mesh = null
                    for si in range(mi2.mesh.get_surface_count()):
                        var ov := mi2.get_surface_override_material(si)
                        if ov != null:
                            if baked == null:
                                baked = mi2.mesh.duplicate()
                            baked.surface_set_material(si, ov)
                            mi2.set_surface_override_material(si, null)
                    if baked != null:
                        mi2.mesh = baked
            var l := OmniLight3D.new()
            l.light_color = Color(1.0, 0.62, 0.22).lerp(Color(0.65, 0.85, 1.0), clampf(float(w["glow"]) - 0.5, 0.0, 1.0) * 0.7)
            l.light_energy = 0.6 * float(w["glow"])
            l.omni_range = 2.5
            l.position = Vector3(wp.x, g + 1.2, wp.z) + f * 0.4
            add_child(l)
            item["light"] = l
        var lb := Label3D.new()
        lb.text = "%s\n%dg" % [String(w["name"]), int(w["cost"])]
        lb.font_size = 34
        lb.pixel_size = 0.0045
        lb.outline_size = 10
        lb.modulate = [Color(0.9, 0.9, 0.88), Color(0.45, 0.95, 0.45), Color(0.4, 0.65, 1.0), Color(1.0, 0.66, 0.2)][t - 1]
        var lp := wp + f * 0.2
        lb.position = Vector3(lp.x, g + 2.15, lp.z)
        lb.rotation.y = yaw
        add_child(lb)
        item["label"] = lb
        item["text"] = lb.text
        item["col"] = lb.modulate
    _objs.append([p, 2.2])

func _signpost(p: Vector3, f: Vector3, text: String, wood: Material, col: Color) -> void:
    var g := height_at(p.x, p.z)
    var yaw := atan2(f.x, f.z)
    var side := Vector3(-f.z, 0.0, f.x)
    _box(Vector3(0.2, 3.4, 0.2), Vector3(p.x, g + 1.7, p.z), wood, yaw)
    var arm := p + side * 1.0
    _box(Vector3(2.2, 0.14, 0.14), Vector3(arm.x, g + 3.25, arm.z), wood, yaw)
    var bp := p + side * 1.15
    _box(Vector3(2.1, 0.8, 0.08), Vector3(bp.x, g + 2.65, bp.z), wood, yaw)
    for sgn in [1.0, -1.0]:
        var lb := Label3D.new()
        lb.text = text
        lb.font_size = 40
        lb.pixel_size = 0.0055
        lb.width = 360.0
        lb.autowrap_mode = TextServer.AUTOWRAP_WORD
        lb.modulate = col
        lb.outline_size = 10
        lb.outline_modulate = Color(0.08, 0.05, 0.02)
        lb.double_sided = false
        var lp := bp + f * (0.05 * float(sgn))
        lb.position = Vector3(lp.x, g + 2.65, lp.z)
        lb.rotation.y = yaw + (0.0 if sgn > 0.0 else PI)
        add_child(lb)

## ---------------------------------------------------------------- towers
## Watchtowers: two in the garrison, one on the near bank guarding the bridge.
## Each has a guard on top (see _spawn_people).
func _pick_towers() -> void:
    var gar: Array = []
    for plot in plots:
        if String(plot["district"]) == "garrison" and not plot.has("shop") and not plot.has("landmark"):
            gar.append(plot)
    gar.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        return (a["pos"] as Vector3).length() > (b["pos"] as Vector3).length())
    var chosen: Array = []
    for plot in gar:
        if chosen.size() >= 2:
            break
        var ok := true
        for c in chosen:
            if (c as Vector3).distance_to(plot["pos"]) < 40.0:
                ok = false
        if ok:
            chosen.append(plot["pos"])
    for c in chosen:
        var cv: Vector3 = c
        var kept := []
        for plot in plots:
            if (plot["pos"] as Vector3).distance_to(cv) > 6.5:
                kept.append(plot)
        plots = kept
        towers.append(cv)
        _objs.append([cv, 4.0])

func _build_towers() -> void:
    # the bridge tower: town side of the river, beside the road
    for bx in [10.0, -10.0, 16.0, -16.0]:
        var bt := Vector3(float(bx), 0.0, _bridge_z - (RIVER_W + RIVER_BANK + 6.0))
        if is_clear(bt, 3.2):
            towers.append(bt)
            _objs.append([bt, 4.0])
            break
    for t in towers:
        _guard_tower(t)

## Mr E 15 Dec: the tower lookouts never came down. Now, every few minutes (never during a raid), one climbs down the
## tower face, walks a beat to the square, and later walks back and climbs up to relieve the post.
var _shift_t := 120.0
var _shifts := {}           # Townsfolk -> {"ph": "down"|"off"|"up"|"climb", "t": float, "tower": Vector3}

func _lookout_shifts(delta: float) -> void:
    _shift_t -= delta
    if _shift_t <= 0.0:
        _shift_t = randf_range(150.0, 260.0)
        if not is_raid_on() and towers.size() > 0:
            var cands: Array = []
            for pv in people:
                if is_instance_valid(pv) and pv is Townsfolk and String((pv as Townsfolk).gear_role) == "lookout" and (pv as Townsfolk).stay \
                        and not _shifts.has(pv):
                    var nt := Vector3.ZERO
                    var bd := 1e9
                    for tt in towers:
                        var dd := Vector2((tt as Vector3).x - (pv as Node3D).position.x, (tt as Vector3).z - (pv as Node3D).position.z).length()
                        if dd < bd:
                            bd = dd
                            nt = tt
                    if bd < 4.0 and (pv as Node3D).position.y > height_at(nt.x, nt.z) + TOWER_H * 0.5:
                        cands.append([pv, nt])
            if not cands.is_empty():
                var pick: Array = cands[randi() % cands.size()]
                var lk: Townsfolk = pick[0]
                var tv: Vector3 = pick[1]
                var door := Vector3(tv.x, 0.0, tv.z + 3.3)
                door.y = height_at(door.x, door.z)
                var tw := create_tween()
                tw.tween_property(lk, "position", door, 3.5)
                _shifts[lk] = {"ph": "down", "t": 3.6, "tower": tv, "door": door}
                Rig.play(lk._anim, "Walking_A")
    for k in _shifts.keys():
        if not is_instance_valid(k):
            _shifts.erase(k)
            continue
        var st: Dictionary = _shifts[k]
        var lk2: Townsfolk = k
        st["t"] = float(st["t"]) - delta
        match String(st["ph"]):
            "down":
                if float(st["t"]) <= 0.0:
                    lk2.stay = false
                    var dest: Vector3 = _market_pos + Vector3(randf_range(-8.0, 8.0), 0.0, randf_range(-8.0, 8.0))
                    lk2._route = route(lk2.global_position, dest)
                    st["ph"] = "off"
                    st["t"] = randf_range(70.0, 110.0)
            "off":
                if float(st["t"]) <= 0.0 and (is_raid_on() or true):
                    var back: Vector3 = st["door"]
                    lk2.stay = false
                    lk2._route = route(lk2.global_position, back)
                    st["ph"] = "up"
                    st["t"] = 90.0
            "up":
                var near := Vector2(lk2.global_position.x - float((st["door"] as Vector3).x), lk2.global_position.z - float((st["door"] as Vector3).z)).length()
                if (near < 1.6 and lk2._route.is_empty()) or float(st["t"]) <= 0.0 or is_raid_on():
                    var tv2: Vector3 = st["tower"]
                    var top := Vector3(tv2.x, height_at(tv2.x, tv2.z) + TOWER_H + 0.7, tv2.z)
                    lk2.stay = true
                    lk2._route = []
                    var tw2 := create_tween()
                    tw2.tween_property(lk2, "position", top, 3.5)
                    st["ph"] = "climb"
                    st["t"] = 3.6
                    Rig.play(lk2._anim, "Walking_A")
            "climb":
                if float(st["t"]) <= 0.0:
                    Rig.play(lk2._anim, "Idle")
                    _shifts.erase(k)

const TOWER_H := 11.0
func _guard_tower(p: Vector3) -> void:
    var g := height_at(p.x, p.z)
    var st := _stone()
    _box(Vector3(4.6, TOWER_H + 1.0, 4.6), Vector3(p.x, g - 1.0 + (TOWER_H + 1.0) * 0.5, p.z), st)
    # corbelled top, wider than the shaft
    _box(Vector3(5.8, 0.7, 5.8), Vector3(p.x, g + TOWER_H + 0.35, p.z), st)
    for i in range(4):
        for k in range(3):
            var a := float(i) * PI * 0.5
            var dir := Vector3(cos(a), 0.0, sin(a))
            var sd := Vector3(-dir.z, 0.0, dir.x)
            var mp := p + dir * 2.6 + sd * (float(k) - 1.0) * 1.9
            _box(Vector3(0.9, 1.0, 0.9), Vector3(mp.x, g + TOWER_H + 1.2, mp.z), st)
    # door, arrow slits
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color(0.08, 0.06, 0.05)
    _box(Vector3(1.4, 2.4, 0.1), Vector3(p.x, g + 1.2, p.z + 2.32), dark)
    for hy in [4.5, 8.0]:
        for i in range(4):
            var a := float(i) * PI * 0.5
            var o := Vector3(cos(a), 0.0, sin(a)) * 2.32
            _box(Vector3(0.25 if absf(o.x) < 0.1 else 0.1, 1.1, 0.25 if absf(o.z) < 0.1 else 0.1),
                 Vector3(p.x + o.x, g + float(hy), p.z + o.z), dark)
    # pennant
    var pole := p + Vector3(1.8, 0, -1.8)
    var wood: StandardMaterial3D = (_mat.get("MI_WoodTrim") as StandardMaterial3D).duplicate()
    wood.uv1_triplanar = true
    _box(Vector3(0.14, 4.0, 0.14), Vector3(pole.x, g + TOWER_H + 2.7, pole.z), wood)
    var cloth := StandardMaterial3D.new()
    cloth.albedo_color = Color(0.55, 0.12, 0.10)
    cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
    _box(Vector3(1.4, 0.8, 0.04), Vector3(pole.x + 0.75, g + TOWER_H + 4.2, pole.z), cloth)
    _glow(Vector3(p.x, g + TOWER_H + 2.0, p.z), Color(1.0, 0.7, 0.4), 0.8, 9.0)

## ---------------------------------------------------------------- people
## The old game's roster, unchanged: role, workplace, body, tint, headcount.
## Workplaces now map to Bellmire's districts instead of old building names.
const FIRST := ["Bran", "Edda", "Rolf", "Mira", "Talen", "Osric", "Hilda", "Cort",
    "Ysolde", "Garm", "Petra", "Aldric", "Nessa", "Dunn", "Wren", "Harl",
    "Sable", "Tove", "Rask", "Ingrid", "Corvin", "Maela"]
const LAST := ["of the Ford", "Stonehand", "Ashwood", "the Younger", "Quarryman",
    "Fenwick", "Thatcher", "Bramble", "Coalfoot", "Rivers", "Hollow"]
const ROSTER := [
    ["chief", "keep", "Mage.glb", 0.86, 0.74, 1.00, 1],
    ["guard", "garrison", "Knight.glb", 0.74, 0.82, 1.00, 5],
    ["farmer", "mill", "Rogue.glb", 0.93, 0.87, 0.52, 3],
    ["farmer", "homes_s", "Rogue.glb", 0.90, 0.92, 0.58, 2],
    ["lumberjack", "homes_w", "Barbarian.glb", 0.78, 0.60, 0.40, 3],
    ["miner", "craft", "Barbarian.glb", 0.66, 0.70, 0.76, 3],
    ["smith", "craft", "Barbarian.glb", 0.96, 0.60, 0.38, 2],
    ["healer", "temple", "Mage.glb", 0.68, 0.95, 0.84, 2],
    ["merchant", "market", "Rogue_Hooded.glb", 0.96, 0.80, 0.44, 3],
    ["trader", "market", "Rogue_Hooded.glb", 0.86, 0.72, 0.95, 2],
    ["miller", "mill", "Rogue.glb", 0.85, 0.90, 0.95, 1],
    ["fletcher", "garrison", "Rogue.glb", 0.72, 0.88, 0.62, 2],
    ["innkeeper", "market", "Barbarian.glb", 0.92, 0.78, 0.58, 1],
]

func _door_in(plot: Dictionary) -> Vector3:
    return plot.get("door_in", Vector3.ZERO)

func _door(plot: Dictionary) -> Vector3:
    if plot.has("door"):
        return plot["door"]
    var yaw: float = float(plot["yaw"])
    var pp: Vector3 = plot["pos"]
    return pp + Vector3(sin(yaw), 0.0, cos(yaw)) * 5.0

## who works inside which landmark
const ROLE_LANDMARK := {"chief": "lm_hall", "healer": "lm_chapel", "fletcher": "range",
    "farmer": "farm", "miller": "lm_windmill", "lumberjack": "lm_sawmill", "miner": "mine",
    "smith": "lm_workshop"}

## a street-facing house (back-rank doors open onto the block's interior)
func _home_for(rng: RandomNumberGenerator) -> Dictionary:
    for i in range(40):
        var pl: Dictionary = plots[rng.randi() % plots.size()]
        # D3: nobody is housed on a staked lot or in a hall the town has raised
        if not pl.has("back") and not pl.has("shop") and not pl.has("landmark") and pl.has("door") \
                and not pl.get("unbuilt", false) and not pl.has("special"):
            return pl
    return plots[rng.randi() % plots.size()]

## FX-5 (Mr E): a level-1 town is ~25 souls, not 188. 10 ordinary townsfolk plus the shopkeepers,
## landmark NPCs and a few guards; the settler drip (economy._settlers) grows it +5 per town level
## up to POP_CAP. Spawning stays as-is and this trims the surplus right after, so every spawn-time
## side effect (stalls, gate posts, shop yards) is still assigned to the FIRST bodies and kept.
## Roles not listed are left alone.
## FX-56 (Mr E, Dec 14): the town's own band of adventurers is gone (viewers are the only adventurers), so the
## founding seed is raised to keep ~24 souls on Day 1: chief 1, guards 5, farmers 3, lumberjacks 2, miners 2,
## smiths 2, healers 2, merchants 3, miller 1, fletchers 2, innkeeper 1.
const L1_ROLE_MAX := {"peasant": 2, "farmer": 3, "lumberjack": 2, "miner": 2, "merchant": 3,
    "child": 1, "washer": 1, "trader": 0, "carter": 0, "crier": 0, "watch": 0, "fisher": 0,
    "innkeeper": 1, "baker": 1, "smith": 2, "fletcher": 2, "miller": 1, "healer": 2, "priest": 1,
    "chief": 1}
const L1_GATEGUARDS := 3
const L1_LOOKOUTS := 2

func _apply_l1_population() -> void:
    var seen := {}
    var gate_n := 0
    var look_n := 0
    var kept := 0
    var trimmed := 0
    for v in people.duplicate():
        if not is_instance_valid(v) or v is HeroBody:
            continue
        # Mr E: E3PO (a guard with no gate post), the crier, Tove and Dunn were trimmed away here at town level 1 -
        # named people are never part of the level-1 headcount
        if String(v.notable_title) != "":
            continue
        if v.has_meta("scar_guard") or v.has_meta("stall_keeper"):
            continue
        var role := String(v.role)
        var drop := false
        if role == "guard":
            if v.gear_role == "gateguard":
                gate_n += 1
                drop = gate_n > L1_GATEGUARDS
            elif v.gear_role == "lookout":
                look_n += 1
                drop = look_n > L1_LOOKOUTS
            else:
                drop = true
        elif L1_ROLE_MAX.has(role):
            seen[role] = int(seen.get(role, 0)) + 1
            drop = int(seen[role]) > int(L1_ROLE_MAX[role])
        if drop:
            people.erase(v)
            if v.has_meta("indoor_soul"):
                indoor_souls -= 1
            v.queue_free()
            trimmed += 1
        else:
            kept += 1
    print("[POP-L1] kept=", kept, " trimmed=", trimmed)

func _spawn_people() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 1997
    var by_district := {}
    for plot in plots:
        var d: String = plot["district"]
        if not by_district.has(d):
            by_district[d] = []
        (by_district[d] as Array).append(plot)
    var gates: Array = _wall_info.get("gates", [])
    var guard_posts: Array = []
    for g in gates:
        var gv: Vector3 = g
        var out := Vector3(gv.x, 0.0, gv.z).normalized()
        var side := Vector3(-out.z, 0.0, out.x)
        for sgn in [-1.0, 1.0]:
            guard_posts.append([gv + out * 4.0 + side * (4.2 * float(sgn)), atan2(out.x, out.z)])
    if _scar_info.has("post"):
        var sp: Vector3 = _scar_info["post"]
        var sf: Vector3 = _scar_info["fwd"]
        var ss := Vector3(-sf.z, 0, sf.x)
        for sgn in [-1.0, 1.0]:
            guard_posts.append([sp + ss * (3.6 * float(sgn)) - sf * 1.0, atan2(sf.x, sf.z)])
    var stall_i := 0
    var post_i := 0
    for row in ROSTER:
        var role: String = row[0]
        var dist: String = row[1]
        for k in range(int(row[6])):
            var v := Townsfolk.new()
            v.role = role
            v.model = Townsfolk.body_for(role, row[2], k)
            v.tint = Color(float(row[3]), float(row[4]), float(row[5]))
            v.person_name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
            v.town = self
            var pool: Array = by_district.get(dist, plots)
            if pool.is_empty():
                pool = plots
            var home_plot: Dictionary = _home_for(rng)
            var work_plot: Dictionary = pool[rng.randi() % pool.size()]
            var lmk: String = String(ROLE_LANDMARK.get(role, ""))
            for pl in plots:
                if lmk != "" and String(pl.get("landmark", "")) == lmk:
                    work_plot = pl
            for site in _sites:
                if lmk != "" and String(site["landmark"]) == lmk:
                    work_plot = site
            v.home = _door(home_plot)
            v.home_in = _door_in(home_plot)
            v.livery = LIVERY_BANNER.get(livery_of.get(String(work_plot.get("district", home_plot.get("district", ""))), "red"), Color(0.6, 0.15, 0.12))
            v.work = _door(work_plot)
            v.work_in = _door_in(work_plot)
            var start: Vector3 = v.home if rng.randf() < 0.5 else v.work
            if role == "merchant" and stall_i < _stalls.size():
                var st: Array = _stalls[stall_i]
                stall_i += 1
                var sp: Vector3 = st[0]
                var face: float = float(st[1])
                v.stay = true
                v.face_yaw = face
                start = sp - Vector3(sin(face), 0.0, cos(face)) * 1.3
            elif role == "guard" and post_i < guard_posts.size():
                var gp: Array = guard_posts[post_i]
                post_i += 1
                v.stay = true
                v.face_yaw = float(gp[1])
                v.gear_role = "gateguard"
                start = gp[0]
            elif role == "trader" or role == "innkeeper":
                # D4: on open ground - a spot inside a stall left them pressing into it
                v.work = _snap(_market_pos + Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-7.0, 7.0)))
                # D6b: an open-air spot has no door - the plot's inside point stayed
                # behind and the "door leg" ran 30-47 m through the houses to it
                v.work_in = Vector3.ZERO
            start.y = height_at(start.x, start.z)
            v.position = start
            add_child(v)
            people.append(v)
    # a lookout on every watchtower
    for t in towers:
        var tv: Vector3 = t
        var lk := Townsfolk.new()
        lk.role = "guard"
        lk.model = "Knight.glb"
        lk.tint = Color(0.74, 0.82, 1.00)
        lk.person_name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
        lk.town = self
        lk.stay = true
        lk.gear_role = "lookout"
        lk.face_yaw = atan2(tv.x, tv.z)
        lk.position = Vector3(tv.x, height_at(tv.x, tv.z) + TOWER_H + 0.7, tv.z)
        add_child(lk)
        people.append(lk)
    # a keeper in every shop yard
    var keeper := {"blacksmith": ["Barbarian.glb", Color(0.96, 0.60, 0.38)],
                   "armorer": ["Knight.glb", Color(0.80, 0.80, 0.85)],
                   "apothecary": ["Mage.glb", Color(0.68, 0.95, 0.84)],
                   "store": ["Rogue_Hooded.glb", Color(0.96, 0.80, 0.44)],
                   "tavern": ["Barbarian.glb", Color(0.92, 0.78, 0.58)]}
    for sh in shops:
        var kp: Array = keeper.get(sh[0], ["Rogue.glb", Color(1, 1, 1)])
        var v2 := Townsfolk.new()
        v2.role = String(sh[0])
        v2.model = kp[0]
        v2.tint = kp[1]
        v2.person_name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
        v2.town = self
        v2.stay = true
        var sf: Vector3 = sh[2]
        v2.face_yaw = atan2(sf.x, sf.z)
        var yp: Vector3 = sh[1]
        yp += sf * 2.2
        yp = _post_clear(yp, 0.4)       # D91c: the tavern keeper stood INSIDE the large table
        v2.position = Vector3(yp.x, height_at(yp.x, yp.z), yp.z)
        add_child(v2)
        people.append(v2)
        _keepers_posted += 1
    print("[SHOP] dressed=%d shopkeepers_posted=%d lantern=on counters=outdoor" % [shops.size(), _keepers_posted])
    # and one behind every market counter the roster's merchants did not reach (audit: 9 of 12 stood unmanned)
    for si in range(mini(stall_i, int(L1_ROLE_MAX["merchant"])), _stalls.size()):
        if si == _market_slot:
            continue                      # the market row stands on this one
        var mk := Townsfolk.new()
        mk.role = "merchant"
        mk.model = Townsfolk.body_for("merchant", "Rogue_Hooded.glb" if si % 2 == 0 else "Mage.glb", si)
        mk.tint = [Color(0.96, 0.80, 0.44), Color(0.68, 0.85, 0.95), Color(0.90, 0.62, 0.58), Color(0.72, 0.90, 0.60)][si % 4]
        mk.person_name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
        mk.town = self
        mk.stay = true
        mk.set_meta("stall_keeper", true)
        mk.face_yaw = float(_stalls[si][1])
        var mp: Vector3 = _stalls[si][0] - Vector3(sin(mk.face_yaw), 0.0, cos(mk.face_yaw)) * 1.3
        mk.position = Vector3(mp.x, height_at(mp.x, mp.z), mp.z)
        add_child(mk)
        people.append(mk)
    # a fisher at the end of every dock
    for di in range(docks.size()):
        var dk: Array = docks[di]
        var dend: Vector3 = dk[0]
        var dfw: Vector3 = dk[1]
        var fsh := Townsfolk.new()
        fsh.role = "fisher"
        fsh.model = "Rogue.glb" if di % 2 == 0 else "Rogue_Hooded.glb"
        fsh.tint = Color(0.70, 0.84, 0.92)
        fsh.person_name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
        fsh.town = self
        fsh.stay = true
        fsh.face_yaw = atan2(dfw.x, dfw.z)
        fsh.position = dend - dfw * 0.9 + Vector3(0, DOCK_Y + 0.12, 0)
        add_child(fsh)
        people.append(fsh)
        var ang := Angler.new()
        ang.who = fsh.person_name
        ang.water_y = WATER_Y
        ang.demo = di == 0
        ang.target = dend + dfw * 7.5
        ang.target.y = WATER_Y
        ang.caught.connect(_on_caught)
        fsh.add_child(ang)
        anglers.append(ang)
    _more_folk(rng)
    notables = Notables.new()
    notables.name = "Notables"
    add_child(notables)
    notables.setup(self)
    var harbinger = load("res://scripts/harbinger.gd").new()
    harbinger.name = "Harbinger"
    add_child(harbinger)
    harbinger.setup(self)
    harbinger_node = harbinger
    point_shows = PointShows.new()
    add_child(point_shows)
    point_shows.setup.call_deferred(self)
    supporters = preload("res://scripts/supporters.gd").new()
    supporters.name = "Supporters"
    add_child(supporters)
    supporters.setup.call_deferred(self)
    menagerie = preload("res://scripts/menagerie.gd").new()
    menagerie.name = "Menagerie"
    add_child(menagerie)
    menagerie.setup.call_deferred(self, supporters)
    dragon_event = load("res://scripts/dragon_event.gd").new()
    add_child(dragon_event)
    dragon_event.call_deferred("setup", self)
    var strays = load("res://scripts/strays.gd").new()
    strays.name = "Strays"
    add_child(strays)
    strays.setup(self)
    strays_node = strays
    var chatter = load("res://scripts/chatter.gd").new()
    chatter.name = "Chatter"
    add_child(chatter)
    chatter.setup(self)
    chatter_node = chatter
    var wild = load("res://scripts/wildlife.gd").new()
    wild.name = "Wildlife"
    add_child(wild)
    wild.setup(self)
    wildlife_node = wild
    # plain townsfolk: home -> market and back, so the streets are never empty
    for k in range(14):
        var v := Townsfolk.new()
        v.role = "peasant"
        v.model = "Rogue.glb" if k % 2 == 0 else "Rogue_Hooded.glb"
        v.tint = Color(rng.randf_range(0.7, 0.95), rng.randf_range(0.7, 0.92), rng.randf_range(0.6, 0.9))
        v.person_name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
        v.town = self
        v.gear_seed = k
        var hp: Dictionary = _home_for(rng)
        v.home = _door(hp)
        v.home_in = _door_in(hp)
        v.livery = LIVERY_BANNER.get(livery_of.get(String(hp.get("district", "")), "red"), Color(0.6, 0.15, 0.12))
        v.work = _market_pos + Vector3(rng.randf_range(-9.0, 9.0), 0.0, rng.randf_range(-9.0, 9.0))
        var st2: Vector3 = v.home if k % 3 else v.work
        st2.y = height_at(st2.x, st2.z)
        v.position = st2
        add_child(v)
        people.append(v)

## ---------------------------------------------------------------- more folk
## Mr. E: "add more of them". Bellmire has 120-odd houses; this brings the
## street population to ~120 with trades the town visibly needs, and gives
## everyday folk a DAY (home -> work -> market -> tavern -> home) instead of a
## two-point shuttle. Bodies stay KayKit and unchanged.
const CRIER_LINES := ["MEASURE THE GRAIN. COUNT THE FLASKS. KEEP THE DOOR.",
    "The Guild is hiring! Delvers wanted at the north gate!",
    "Fresh bread at the market - two coppers the loaf!",
    "By order of the Chief: no fishing off the bridge!",
    "Heroes - mind the scar. Magic goes wrong down there.",
    "Market day! Market day! Trout, apples and good steel!"]

func _folk(role: String, model: String, tint: Color, rng: RandomNumberGenerator) -> Townsfolk:
    var v := Townsfolk.new()
    v.role = role
    v.model = model
    v.tint = tint
    v.person_name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
    v.town = self
    v.gear_seed = rng.randi() % 5
    return v

func _put_folk(v: Townsfolk, at: Vector3) -> void:
    # D44b: a stops-walker (home/work ZERO, so the walk audit cannot shield it
    # by an endpoint) must never START life inside a carved solid: an embedded
    # spawn breaks route() (off-mesh start -> fallback path into the valley) and
    # the body then shoves itself clear over a second or two, counted the whole
    # time. Snap the spawn out of any footprint first (pre-sync: geometric).
    at = keep_walkable(at)
    at.y = height_at(at.x, at.z)
    v.position = at
    add_child(v)
    people.append(v)

func _shop_door(kind: String) -> Array:
    for pl in plots:
        if String(pl.get("shop", "")) == kind and pl.has("door"):
            return [pl["door"], pl.get("door_in", Vector3.ZERO)]
    return [_market_pos, Vector3.ZERO]

func _lm_door(key: String) -> Array:
    for pl in plots:
        if String(pl.get("landmark", "")) == key and pl.has("door"):
            return [pl["door"], pl.get("door_in", Vector3.ZERO)]
    return [_market_pos, Vector3.ZERO]

func _near_market(rng: RandomNumberGenerator, r := 9.0) -> Vector3:
    var a := rng.randf() * TAU
    var q := _market_pos + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, r + 6.0)
    # stand in the open, not inside a stall or the well
    for i in range(8):
        if is_clear(q, 0.6, true) or q.distance_to(_market_pos) < 19.0 and road_dist(q) > -50.0 and not _in_house(q, 0.6):
            break
        a = rng.randf() * TAU
        q = _market_pos + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, r + 6.0)
    return q

## S143 / System 14: the graveyard keeper tends the chapel's kept graves.
## Driven by its own script (scripts/grave_keeper.gd) - Kenney rig, own clips.
var _grave_spots: Array = []
var _grave_census := {}         # S143b: per-side tally of the garden's 18 tries, for the gate
var grave_keeper: Node3D = null
const GRAVE_KEEPER := preload("res://scripts/grave_keeper.gd")

func _spawn_grave_keeper() -> void:
    if _grave_spots.size() < 2 or grave_keeper != null:
        return
    var k := Node3D.new()
    k.set_script(GRAVE_KEEPER)
    k.set("town", self)
    k.set("spots", _grave_spots.duplicate())
    var p0: Vector3 = _grave_spots[0]
    k.position = Vector3(p0.x + 1.0, height_at(p0.x + 1.0, p0.z), p0.z)
    k.name = "GraveKeeper"
    add_child(k)
    grave_keeper = k

func _more_folk(rng: RandomNumberGenerator) -> void:
    var tavern := _shop_door("tavern")
    var store := _shop_door("store")
    var chapel := _lm_door("lm_chapel")
    # 1. everyday folk with a full day - the bulk of the crowd
    var bodies := ["Rogue.glb", "Rogue_Hooded.glb", "Barbarian.glb", "Mage.glb", "Knight.glb"]
    for k in range(46):
        var v := _folk("peasant", bodies[k % 5] if k % 5 != 4 else "Rogue.glb",
                       Color(rng.randf_range(0.65, 0.98), rng.randf_range(0.62, 0.95), rng.randf_range(0.55, 0.9)), rng)
        var hp: Dictionary = _home_for(rng)
        var wp: Dictionary = plots[rng.randi() % plots.size()]
        v.livery = LIVERY_BANNER.get(livery_of.get(String(hp.get("district", "")), "red"), Color(0.6, 0.15, 0.12))
        v.stops = [[_door(hp), _door_in(hp), rng.randf_range(15.0, 35.0)],
                   [_door(wp), _door_in(wp), rng.randf_range(20.0, 40.0)],
                   [_near_market(rng), Vector3.ZERO, rng.randf_range(6.0, 14.0)]]
        if rng.randf() < 0.5:
            v.stops.append([tavern[0], tavern[1], rng.randf_range(15.0, 30.0)])
        if rng.randf() < 0.3:
            v.stops.append([chapel[0], chapel[1], rng.randf_range(10.0, 20.0)])
        v._stop_i = rng.randi() % v.stops.size()
        _put_folk(v, (v.stops[v._stop_i] as Array)[0])
    # 2. bakers: oven (the general store's back room) -> market with bread -> home
    for k in range(3):
        var v := _folk("baker", "Barbarian.glb", Color(0.98, 0.92, 0.82), rng)
        var hp: Dictionary = _home_for(rng)
        v.stops = [[store[0], store[1], 30.0], [_near_market(rng, 7.0), Vector3.ZERO, 20.0], [_door(hp), _door_in(hp), 25.0]]
        _put_folk(v, store[0])
    # 3. washerwomen at the river bank by the docks, home between loads
    for k in range(4):
        var v := _folk("washer", "Rogue_Hooded.glb", Color(0.82, 0.86, 0.92), rng)
        var hp: Dictionary = _home_for(rng)
        var bx := -30.0 + 64.0 * float(k % 2) + rng.randf_range(-6.0, 6.0)
        var bank := Vector3(bx, 0, river_z(bx) - RIVER_W - RIVER_BANK * 0.6)
        v.stops = [[bank, Vector3.ZERO, 35.0], [_door(hp), _door_in(hp), 20.0]]
        _put_folk(v, bank)
    # 4. children: run about the square and the streets near it, never indoors long
    for k in range(10):
        var v := _folk("child", ["Rogue.glb", "Rogue_Hooded.glb", "Mage.glb"][k % 3],
                       Color(rng.randf_range(0.75, 1.0), rng.randf_range(0.7, 1.0), rng.randf_range(0.6, 1.0)), rng)
        v.size_k = 0.68
        v.speed = 6.2
        for i in range(4):
            v.stops.append([_near_market(rng, 16.0), Vector3.ZERO, rng.randf_range(1.5, 5.0)])
        var hp: Dictionary = _home_for(rng)
        v.stops.append([_door(hp), _door_in(hp), 12.0])
        _put_folk(v, (v.stops[0] as Array)[0])
    # 5. the town crier on the square, calling the news
    var crier := _folk("crier", "Knight.glb", Color(0.95, 0.85, 0.6), rng)
    crier.stay = true
    crier.shout_lines = CRIER_LINES
    crier.face_yaw = 0.0
    _put_folk(crier, _market_pos + Vector3(0, 0, 4.2))
    _crier_ref = crier   # S209: keep a handle so hour_cries can swap the lines
    # 6. a priest on the chapel steps
    var priest := _folk("priest", "Mage.glb", Color(0.95, 0.92, 0.82), rng)
    priest.stay = true
    for pl in plots:
        if String(pl.get("landmark", "")) == "lm_chapel":
            priest.face_yaw = float(pl["yaw"])
    _put_folk(priest, chapel[0])
    _spawn_grave_keeper()              # S143 / System 14
    # 7. the WATCH: pairs walking a beat round the ring road and out to the gates
    var beat: Array = []
    if _wall_info.has("gates"):
        for g in _wall_info["gates"]:
            var gv: Vector3 = g
            beat.append([gv - Vector3(gv.x, 0, gv.z).normalized() * 8.0, Vector3.ZERO, 6.0])
    beat.append([_market_pos + Vector3(10, 0, 0), Vector3.ZERO, 4.0])
    for k in range(4):
        var a := _folk("watch", "Knight.glb", Color(0.74, 0.82, 1.0), rng)
        a.gear_role = "watch"
        a.stops = beat.duplicate()
        a._stop_i = k % maxi(beat.size(), 1)
        a.livery = LIVERY_BANNER.get(livery_of.get("garrison", "blue"), Color(0.16, 0.26, 0.62))
        _put_folk(a, (beat[a._stop_i] as Array)[0])
        var b := _folk("watch", "Knight.glb", Color(0.74, 0.82, 1.0), rng)
        b.gear_role = "watch"
        b.leader = a
        b.livery = a.livery
        _put_folk(b, (beat[a._stop_i] as Array)[0] + Vector3(1.3, 0, 0))
    # 8. carters hauling a wagon between the gates, the market and the mill
    # Mr E 17 Dec: wagons do not come into the middle of the town - the carters work from the Logistics Hub outside the west gate
    var hub_at := Vector3(-208.0, 0.0, -22.5)
    hub_at.y = height_at(hub_at.x, hub_at.z)
    var haul: Array = [[hub_at, Vector3.ZERO, 14.0]]
    if landmarks.has("lm_granary"):
        haul.append([(landmarks["lm_granary"][0] as Vector3) + (landmarks["lm_granary"][1] as Vector3) * 9.0, Vector3.ZERO, 12.0])
    if _wall_info.has("gates"):
        for g in _wall_info["gates"]:
            haul.append([(g as Vector3) - Vector3((g as Vector3).x, 0, (g as Vector3).z).normalized() * 10.0, Vector3.ZERO, 8.0])
    for k in range(3):
        var v := _folk("carter", "Barbarian.glb", Color(0.85, 0.75, 0.6), rng)
        v.stops = haul.duplicate()
        v._stop_i = k % haul.size()
        v.speed = 3.4
        var at: Vector3 = (haul[v._stop_i] as Array)[0]
        _put_folk(v, at)
        # SV-211-E: carter hauls supply crates.
        var w := _spawn_raw(MKPROPS, "Prop_Wagon", Vector3(at.x, height_at(at.x, at.z), at.z - 2.6), PI * 0.5, 0.8)
        _attach_wagon_cargo(w, "supply")
        v.cart = w
    # C-logistics: porters carry crates by hand from the hub to the stalls - this is how goods come into the square
    for k in range(3):
        var pr := _folk("porter", "Barbarian.glb", Color(0.8, 0.7, 0.55), rng)
        pr.speed = 3.0
        var stops: Array = [[hub_at + Vector3(float(k) * 2.0 - 2.0, 0, 2.0), Vector3.ZERO, 5.0]]
        for si in range(_stalls.size()):
            if si % 3 == k:
                var sp: Vector3 = (_stalls[si] as Array)[0]
                var sy: float = float((_stalls[si] as Array)[1])
                stops.append([sp + Vector3(sin(sy), 0, cos(sy)) * 2.2, Vector3.ZERO, 4.0])
                if stops.size() >= 5:
                    break
        pr.stops = stops
        pr._stop_i = 0
        _put_folk(pr, (stops[0] as Array)[0])
        _porters.append(pr)

## ---------------------------------------------------------------- logistics: crates carried by hand
var _porters: Array = []
var _porter_t := 1.0
## a crate held at the chest (it hides the hands - the carry pose is the crate), or put down
func carry_crate(b: Node3D, on: bool) -> void:
    var c := b.get_node_or_null("CarriedCrate")
    if not on:
        if c != null:
            c.queue_free()
        return
    if c != null:
        return
    var m := MeshInstance3D.new()
    m.name = "CarriedCrate"
    var bm := BoxMesh.new()
    bm.size = Vector3(0.5, 0.4, 0.4)
    m.mesh = bm
    var wood := StandardMaterial3D.new()
    wood.albedo_color = Color(0.55, 0.38, 0.2)
    m.material_override = wood
    for sx in [-0.17, 0.17]:
        var band := MeshInstance3D.new()
        var bb := BoxMesh.new()
        bb.size = Vector3(0.05, 0.42, 0.42)
        band.mesh = bb
        var dark := StandardMaterial3D.new()
        dark.albedo_color = Color(0.3, 0.2, 0.1)
        band.material_override = dark
        band.position = Vector3(sx, 0, 0)
        m.add_child(band)
    m.position = Vector3(0, 1.02, 0.36)
    b.add_child(m)

func _porter_tick(delta: float) -> void:
    _porter_t -= delta
    if _porter_t > 0.0:
        return
    _porter_t = 1.0
    var hub_at := Vector3(-208.0, 0.0, -22.5)
    for pr in _porters:
        if not is_instance_valid(pr):
            continue
        var d_hub := Vector2(pr.global_position.x - hub_at.x, pr.global_position.z - hub_at.z).length()
        var near_stall := false
        for st in _stalls:
            var sp: Vector3 = (st as Array)[0]
            if Vector2(pr.global_position.x - sp.x, pr.global_position.z - sp.z).length() < 4.2:
                near_stall = true
                break
        if d_hub < 7.0:
            carry_crate(pr, true)             # loaded at the hub
        elif near_stall:
            carry_crate(pr, false)            # set down at the stall

## D6: a pedlar's cart (the carters' wagon), standing on the ground at `at`
func spawn_wagon(at: Vector3) -> Node3D:
    # SV-211-E: pedlar's cart - trade cargo (sacks + chest) by default.
    var _pw := _spawn_raw(MKPROPS, "Prop_Wagon", Vector3(at.x, height_at(at.x, at.z), at.z - 2.6), PI * 0.5, 0.8)
    _attach_wagon_cargo(_pw, "trade")
    return _pw

## ---------------------------------------------------------------- D4 the garrison
## Lore (the original town.gd _chief_spends): "standing garrison scales with how
## dangerous the valley has become" and each new man "is sworn into the watch."
## Bellmire HD grows its garrison with the town: every gate post is manned from
## the founding, each watchtower carries two crossbowmen (raids.gd: they shoot),
## more watch pairs walk more beats as the town rises, and once the Town Stables
## stand (level 4, D3) the MOUNTED WATCH rides the roads from them (Cavalry).
## Riders are town guards only - nobody else in Bellmire goes horsed.
const WATCH_BEATS_FROM := {"wall": 1, "market": 1, "bridge": 3, "wall_back": 5}
const RIDERS_FROM := [4, 4, 5, 6]
var garrison: Array = []       # [Townsfolk, level it appears at]
var cavalry: Array = []

func _guard_posts() -> Array:
    var posts: Array = []
    for g in _wall_info.get("gates", []):
        var gv: Vector3 = g
        var out := Vector3(gv.x, 0.0, gv.z).normalized()
        var side := Vector3(-out.z, 0.0, out.x)
        for sgn in [-1.0, 1.0]:
            posts.append([gv + out * 4.0 + side * (4.2 * float(sgn)), atan2(out.x, out.z)])
    if _scar_info.has("post"):
        var sp: Vector3 = _scar_info["post"]
        var sf: Vector3 = _scar_info["fwd"]
        var ss := Vector3(-sf.z, 0, sf.x)
        for sgn in [-1.0, 1.0]:
            posts.append([sp + ss * (3.6 * float(sgn)) - sf * 1.0, atan2(sf.x, sf.z)])
    return posts

## the nearest point a foot (or a hoof) may stand on
## (D6b: only once the navmesh is in the server's map - before that the town's own
## push-out of solids, never the origin)
func _snap(p: Vector3) -> Vector3:
    if nav != null and nav.synced():
        var q: Vector3 = nav.closest(Vector3(p.x, 0.0, p.z))
        return Vector3(q.x, 0.0, q.z)
    return keep_walkable(p)

func _beat(kind: String) -> Array:
    var beat: Array = []
    var ax := float(_wall_info.get("ax", 0.0))
    var az := float(_wall_info.get("az", 0.0))
    match kind:
        "wall", "wall_back":
            # inside the curtain wall, all the way round
            if ax > 30.0 and az > 30.0:
                for i in range(10):
                    var a := TAU * float(i) / 10.0
                    beat.append([_snap(Vector3(cos(a) * (ax - 15.0), 0.0, sin(a) * (az - 15.0))), Vector3.ZERO, 2.5])
            if kind == "wall_back":
                beat.reverse()
        "market":
            for i in range(6):
                var a := TAU * float(i) / 6.0 + 0.3
                beat.append([_snap(_market_pos + Vector3(cos(a), 0.0, sin(a)) * 17.0), Vector3.ZERO, 3.0])
            beat.insert(3, [_snap((_shop_door("tavern")[0] as Vector3)), Vector3.ZERO, 5.0])
        "bridge":
            beat.append([_snap(_market_pos + Vector3(0, 0, 14.0)), Vector3.ZERO, 3.0])
            beat.append([_snap(Vector3(0.0, 0.0, _bridge_z - (RIVER_W + RIVER_BANK + 5.0))), Vector3.ZERO, 6.0])
            beat.append([_snap(Vector3(0.0, 0.0, _bridge_z + RIVER_W + RIVER_BANK + 5.0)), Vector3.ZERO, 4.0])
            beat.append([_snap(Vector3(0.0, 0.0, _bridge_z - (RIVER_W + RIVER_BANK + 5.0))), Vector3.ZERO, 2.0])
    if beat.is_empty():
        beat.append([_snap(_market_pos + Vector3(10, 0, 0)), Vector3.ZERO, 4.0])
    return beat

func _spawn_garrison() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 4404
    var blue: Color = LIVERY_BANNER.get(livery_of.get("garrison", "blue"), Color(0.16, 0.26, 0.62))
    # 1. every gate post manned (the old roster's five guards fill the first five)
    var posts := _guard_posts()
    var manned := 0
    for p in people:
        if is_instance_valid(p) and String((p as Townsfolk).gear_role) == "gateguard":
            manned += 1
    for i in range(manned, posts.size()):
        var gp: Array = posts[i]
        var g := _folk("guard", "Knight.glb", Color(0.74, 0.82, 1.00), rng)
        g.stay = true
        g.face_yaw = float(gp[1])
        g.gear_role = "gateguard"
        g.livery = blue
        _put_folk(g, gp[0])
        garrison.append([g, 1])
    # 2. a second crossbowman on every watchtower, at the parapet's far corner
    for t in towers:
        var tv: Vector3 = t
        var lk := _folk("guard", "Knight.glb", Color(0.74, 0.82, 1.00), rng)
        lk.stay = true
        lk.gear_role = "lookout"
        lk.livery = blue
        var at := tv + Vector3(-1.7, 0.0, 1.7)
        lk.face_yaw = atan2(at.x, at.z)
        lk.position = Vector3(at.x, height_at(tv.x, tv.z) + TOWER_H + 0.7, at.z)
        add_child(lk)
        people.append(lk)
        garrison.append([lk, 1])
    # 3. more watch pairs, more beats, as the town rises
    for kind in WATCH_BEATS_FROM:
        var beat := _beat(kind)
        var a := _folk("watch", "Knight.glb", Color(0.74, 0.82, 1.0), rng)
        a.gear_role = "watch"
        a.stops = beat
        a._stop_i = rng.randi() % beat.size()
        a.livery = blue
        _put_folk(a, (beat[a._stop_i] as Array)[0])
        var b := _folk("watch", "Knight.glb", Color(0.74, 0.82, 1.0), rng)
        b.gear_role = "watch"
        b.leader = a
        b.livery = blue
        _put_folk(b, (beat[a._stop_i] as Array)[0] + Vector3(1.3, 0, 0))
        garrison.append([a, int(WATCH_BEATS_FROM[kind])])
        garrison.append([b, int(WATCH_BEATS_FROM[kind])])
    # 4. the mounted watch: out of the Town Stables, round every gate and back
    var stable := _lm_door("lm_barracks")[0] as Vector3
    if growth != null and growth.specials.has("stables"):
        var sp: Dictionary = growth.specials["stables"]["plot"]
        # the yard in front of the open stalls, clear of the barn's footprint
        stable = _door(sp) + _fwd(sp) * 3.0
    stable = _snap(stable)
    var gates: Array = (_wall_info.get("gates", []) as Array).duplicate()
    gates.sort_custom(func(p: Vector3, q: Vector3) -> bool: return atan2(p.z, p.x) < atan2(q.z, q.x))
    var ride: Array = [[stable, Vector3.ZERO, 8.0]]
    for g in gates:
        var gv: Vector3 = g
        var out := Vector3(gv.x, 0.0, gv.z).normalized()
        ride.append([_snap(gv - out * 10.0), Vector3.ZERO, 0.5])
        ride.append([_snap(gv + out * 18.0), Vector3.ZERO, 3.0])
        ride.append([_snap(gv - out * 10.0), Vector3.ZERO, 0.5])
    ride.append([_snap(_market_pos + Vector3(0, 0, 15.0)), Vector3.ZERO, 2.0])
    ride.append([_snap(Vector3(0.0, 0.0, _bridge_z - (RIVER_W + RIVER_BANK + 5.0))), Vector3.ZERO, 3.0])
    for k in range(RIDERS_FROM.size()):
        var c := Cavalry.new()
        c.role = "guard"
        c.model = "Knight.glb"
        c.tint = Color(0.74, 0.82, 1.00)
        c.person_name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
        c.town = self
        c.gear_role = "guard"
        c.gear_seed = rng.randi() % 5
        c.livery = blue
        c.speed = 11.6                  # D17b: x Townsfolk.pace 0.40 = the watch's old 4.65 m/s
        var loop: Array = ride.duplicate()
        if k % 2 == 1:
            loop.reverse()
        c.stops = loop
        c._stop_i = (k * 3) % loop.size()
        c.name = "Rider%d" % k
        _put_folk(c, stable + Vector3(float(k) * 1.8 - 2.7, 0.0, 0.0))
        cavalry.append(c)
        garrison.append([c, int(RIDERS_FROM[k])])
    # 4. the guild post on the road to the scar ("KEEP THE DOOR"): a guard each side of the bar
    if not _scar_info.is_empty():
        var sp2: Vector3 = _scar_info["post"]
        var sf2: Vector3 = _scar_info["fwd"]
        var sd2 := Vector3(-sf2.z, 0.0, sf2.x)
        for sgn2 in [-1.0, 1.0]:
            var sg := _folk("guard", "Knight.glb", Color(0.74, 0.82, 1.00), rng)
            sg.stay = true
            sg.gear_role = "gateguard"
            sg.livery = blue
            sg.face_yaw = atan2(sf2.x, sf2.z)
            sg.set_meta("scar_guard", true)
            _put_folk(sg, sp2 + sd2 * (3.9 * float(sgn2)) + sf2 * 0.8)
            garrison.append([sg, 1])
            _post_spots.append([sp2 + sd2 * (3.9 * float(sgn2)) + sf2 * 0.8, atan2(sf2.x, sf2.z)])
        # the third, warming at the fire until it is their turn at the bar
        var warm: Vector3 = sp2 + sd2 * 4.2 - sf2 * 1.4
        _post_spots.append([warm, atan2(sd2.x, sd2.z)])
        var sg3 := _folk("guard", "Knight.glb", Color(0.74, 0.82, 1.00), rng)
        sg3.stay = true
        sg3.gear_role = "gateguard"
        sg3.livery = blue
        sg3.face_yaw = atan2(sd2.x, sd2.z)
        sg3.set_meta("scar_guard", true)
        _put_folk(sg3, warm)
        garrison.append([sg3, 1])
        var relief := Timer.new()
        relief.wait_time = 420.0
        relief.autostart = true
        relief.timeout.connect(_post_relief)
        add_child(relief)
    _show_garrison(int(growth.level) if growth != null and int(growth.level) > 0 else 1, true)

## who of the garrison stands in Bellmire at this level; the rest wait unseen
func _show_garrison(lv: int, quiet := false) -> void:
    var sworn: Array = []
    var riders := 0
    for e in garrison:
        # D7: a guard who fell in a raid is freed - test before typing it
        if not is_instance_valid(e[0]):
            continue
        var v: Townsfolk = e[0]
        var on: bool = lv >= int(e[1])
        var was: bool = bool(v.get_meta("on_duty", true))
        v.set_meta("on_duty", on)
        if on == was and v.has_meta("placed"):
            continue
        v.set_meta("placed", true)
        v.visible = on
        v.inside = false
        v.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
        if not on:
            v._route = []
        elif not was:
            if v is Cavalry:
                riders += 1
            elif v.leader == null:
                sworn.append(v.person_name)
    if quiet:
        return
    for nm in sworn:
        feed.append("%s is sworn into the watch." % nm)
        tag_feed("watch")
    if riders == 1:
        feed.append("Another rider joins the mounted watch on Bellmire's roads.")
        tag_feed("watch")
    elif riders > 1:
        feed.append("The mounted watch rides out of the Town Stables: %d riders on Bellmire's roads." % riders)
        tag_feed("watch")

## ---------------------------------------------------------------- the guild
## Viewers' heroes. Roster + ChatCmd are the old game's, ported verbatim (pure
## rules; replies go to the on-screen feed - nothing is posted to Twitch).
## Here they get bodies: !enlist raises a hero on the square, !forge / !armoury
## walks them to the smith / armourer, !fish to a dock (Fishing rolls the
## catch), !delve up the Delvers' Road to the guild post and the scar mouth.
func _start_guild() -> void:
    roster = Roster.new()
    add_child(roster)
    # heroes persist between streams (old rule: user://roster.json, saved every
    # 30 s). Test harnesses run with --script and must never touch the real save.
    persist = not OS.get_cmdline_args().has("--script") and OS.get_environment("JESTS_NO_PERSIST") != "1" and OS.get_environment("JESTS_PLAY") == ""   # FX-18 K: self-driven runs never touch the real save
    if not persist:
        roster._save_blocked = true      # Mr E 17 Dec: !pet and the orders call save_all() themselves; a no-save run wrote test heroes over the real roster
    if persist:
        roster.backup_on_launch()
        roster.load_all()
        for uid in roster.heroes:
            if roster.is_alive(String(uid)):
                call_deferred("_raise", String(uid))
    chat = ChatCmd.new(roster)
    add_child(chat)
    chat.say.connect(func(line: String, col: Color) -> void:
        feed.append(line)
        print("FEED ", line))
    chat.wants_delve.connect(_on_delve)
    if chat.has_signal("wants_solo"):     # S166: the chat bot's !solo half emits this
        chat.connect("wants_solo", func(u: String) -> void: _on_solo(u))
    if "solo_ask" in chat:                # S168: the answering half - the town words its own refusals
        chat.solo_ask = _on_solo
    chat.wants_fish.connect(_on_fish)
    chat.wants_shop.connect(_on_shop)
    chat.exchange_fn = func(uid: String, words: String) -> String:
        return exchange.chat(uid, words) if exchange != null else ""
    chat.catches_of = func(who: String) -> Array:
        var out: Array = []
        for e in fishing_log:
            if String(e.get("who", "")) == who:
                out.append(e)
        return out

## the one entry point for chat - a fake feed in tests, Twitch IRC in play
## playable mode's own chat words (scripts/player/stream.gd), asked first; off unless switched on
var play_chat: Callable

func chat_line(user_id: String, display: String, msg: String) -> String:
    if play_chat.is_valid():
        var mine: Variant = play_chat.call(user_id, display, msg)
        if mine != null:
            return String(mine)
    # D52: raise an existing hero's body BEFORE chat.handle, not after. Signals
    # fired inside handle (wants_delve / wants_fish / wants_shop) run their
    # listeners synchronously, and every one guards on heroes.has(uid). At
    # startup every hero loaded from the on-disk roster is call_deferred(_raise),
    # so a viewer's first command of the session (very often !delve) arrived
    # with heroes.has(uid) false - _on_delve returned silently, the hero stood
    # idle at the well forever, and the chat reply still read "sets out for the
    # dungeon mouth". Raise FIRST; !enlist (which creates the hero inside
    # handle) is still covered by the post-handle raise below.
    if not heroes.has(user_id):
        var pre := roster.get_hero(user_id)
        if not pre.is_empty() and roster.is_alive(user_id):
            _raise(user_id)
    var out := chat.handle(user_id, display, msg)
    var h := roster.get_hero(user_id)
    if not h.is_empty() and roster.is_alive(user_id) and not heroes.has(user_id):
        _raise(user_id)
    _reclass_body(user_id)
    if heroes.has(user_id):
        (heroes[user_id] as HeroBody).refresh()
    return out

## Mr E (14 Dec): a hero re-classed to ranger kept the Knight model and armour. When the calling's model no
## longer matches the body standing in town, raise a fresh body of the right kit at the same spot.
func _reclass_body(uid: String) -> void:
    if not heroes.has(uid):
        return
    var b = heroes[uid]
    if not is_instance_valid(b) or (b as Node).get_parent() != self:
        return                     # on a delve or an errand held elsewhere: leave it be
    var h := roster.get_hero(uid)
    if h.is_empty() or not Roster.CLASSES.has(String(h.get("class", ""))):
        return
    var want := String((Roster.CLASSES[String(h["class"])] as Dictionary).get("model", ""))
    var mdl = (b as HeroBody)._mdl
    var same_look: bool = mdl == null or not (mdl as Node).has_meta("universal") or String((mdl as Node).get_meta("class", "")) == String(h["class"])
    if want == "" or (String((b as HeroBody).model) == want and same_look):
        return
    var at: Vector3 = (b as Node3D).global_position
    var yaw: float = (b as Node3D).rotation.y
    people.erase(b)
    heroes.erase(uid)
    (b as Node).queue_free()
    _raise(uid)
    var nb = heroes.get(uid)
    if nb != null and is_instance_valid(nb):
        (nb as Node3D).position = at
        (nb as Node3D).rotation.y = yaw

func _raise(uid: String) -> void:
    var b := HeroBody.new()
    b.setup(roster, uid)
    b.town = self
    b.stay = true
    var a := TAU * float(heroes.size()) / 6.0
    var at := _market_pos + Vector3(cos(a), 0, sin(a)) * 6.5
    b.face_yaw = atan2(-cos(a), -sin(a))
    b.position = Vector3(at.x, height_at(at.x, at.z), at.z)
    add_child(b)
    heroes[uid] = b
    people.append(b)

## H29.6: a viewer's outstanding orders for the hub - uid -> {item, shop}. An order exists
## ONLY when the counter actually sold something (checked after chat has run the purchase,
## because wants_shop is emitted before buy_*); it is closed when the hero reaches the yard.
## A refused purchase still walks the hero over, but it is not an order and is not listed.
var shop_orders := {}
var played_uid := ""      # playable mode: this hero is driven by a person, so the town's own automation leaves them be

func _on_shop(uid: String, kind: String) -> void:
    if not heroes.has(uid):
        return
    var h0 := roster.get_hero(uid)
    var before := [int(h0.get("weapon", 0)), String(h0.get("wkind", "")), int(h0.get("armour", 0))]
    for sh in shops:
        if String(sh[0]) == kind:
            var y: Vector3 = sh[1]
            var f: Vector3 = sh[2]
            var b: HeroBody = heroes[uid]
            var slot := float(heroes.keys().find(uid) % 4) - 1.5
            shop_orders.erase(uid)
            call_deferred("_note_order", uid, kind, before)
            b.go(y + f * 4.5 + Vector3(-f.z, 0, f.x) * slot * 1.4, kind, func() -> void:
                shop_orders.erase(uid)
                b.face_yaw = atan2(-f.x, -f.z)
                b.rotation.y = b.face_yaw
                b.refresh())
            return

## B-03: a hub action that needs a place walks the viewer's hero THERE first and does the work on arrival
## (or after a 75 s guard if the walk sticks). Returns false when the hero cannot walk (not in town, already
## on an errand) - the caller then acts at once. `work` returns the result line, which goes to the Chronicle.
func hub_walk_then(uid: String, place: String, work: Callable) -> bool:
    if not heroes.has(uid):
        return false
    var b: HeroBody = heroes[uid]
    if b.errand != "":
        return false
    var dest: Vector3 = director_pos(place)
    var slot := float(heroes.keys().find(uid) % 4) - 1.5
    dest += Vector3(slot * 1.6, 0.0, 3.5)
    var fired := [false]
    var run := func() -> void:
        if fired[0]:
            return
        fired[0] = true
        var line := String(work.call())
        if line.strip_edges() != "":
            feed.append(line)
            var hn := String(roster.get_hero(uid).get("name", ""))
            if hn != "":
                tag_feed("find", [hn])
    b.go(dest, "hub_" + place, func() -> void:
        run.call())
    get_tree().create_timer(75.0).timeout.connect(run)
    return true

func _note_order(uid: String, kind: String, before: Array) -> void:
    var h := roster.get_hero(uid)
    if h.is_empty() or not heroes.has(uid) or (heroes[uid] as HeroBody).errand != kind:
        return
    var item := ""
    if kind == "armorer" and int(h.get("armour", 0)) != int(before[2]):
        item = roster.armour_name(h)
    elif kind == "blacksmith" and (int(h.get("weapon", 0)) != int(before[0]) or String(h.get("wkind", "")) != String(before[1])):
        item = roster.weapon_name(h)
    if item != "":
        shop_orders[uid] = {"item": item, "shop": "Smithy"}

## uid -> true: a fishing redeem held for a hero who is below (or on the road). It runs the moment they are back up.
var fish_pending := {}

## ---- Mr E 16 Dec: THE WARNING. A raid, or creatures leaving the scar, are called at least 35 s ahead - by a scout come
## in from the wild if one is out and watching, else by the nearest tower lookout, who shouts and rings it. The feed line is
## written when the shout is, never before.
func _compass(at: Vector3) -> String:
    var d := Vector2(at.x - _market_pos.x, at.z - _market_pos.z)
    if absf(d.x) > absf(d.y) * 1.6:
        return "east" if d.x > 0.0 else "west"
    if absf(d.y) > absf(d.x) * 1.6:
        return "south" if d.y > 0.0 else "north"
    return ("south" if d.y > 0.0 else "north") + ("east" if d.x > 0.0 else "west")

func raid_warning(kind: String, at: Vector3) -> void:
    if kind == "scar":
        Soundtrack.say("scout_warning")
    var dir := _compass(at)
    var cry := ""
    var line := ""
    match kind:
        "raid":
            cry = "Raiders on the %s road! Close the gates!" % dir
            line = "raiders are massing to the %s. The watch is called to the gates." % dir
        "scar":
            cry = "Raiders at the scar mouth! To the guild road!"
            line = "raiders are climbing out of the scar. The guild road must be held."
        _:
            cry = "Something is stirring at the scar mouth!"
            line = "something is stirring at the mouth of the scar. The post is warned."
    var who := ""
    if scout != null and scout.has_method("carry_warning") and bool(scout.call("carry_warning", cry)):
        who = "A scout runs in from the wild: "
    else:
        var best: Townsfolk = null
        var bd := 1e9
        for p in people:
            if is_instance_valid(p) and p is Townsfolk and String((p as Townsfolk).gear_role) == "lookout" and (p as Townsfolk).stay:
                var dd := Vector2((p as Node3D).global_position.x - at.x, (p as Node3D).global_position.z - at.z).length()
                if dd < bd:
                    bd = dd
                    best = p
        if best == null:
            return                                  # nobody to see it coming, so nobody calls it
        best.say_once(cry)
        Rig.play(best._anim, "Cheer")
        who = "The lookout on the %s tower rings the bell: " % _compass(best.global_position)
    chronicle_line(who + line, "town")
    print("[WARNING] ", kind, " from the ", dir, " - ", who)

func _hero_on_surface(uid: String) -> bool:
    if chat != null and (chat.away as Dictionary).has(uid):
        return false                              # waiting at the mouth, on the road, or below in the scar
    if solo_delves.has(uid) or _solo_walking.has(uid):
        return false
    if not heroes.has(uid) or not is_instance_valid(heroes[uid]) or not (heroes[uid] as Node3D).is_visible_in_tree():
        return false
    return true

## a hero whose body still wears another calling (a change made while they were away, or any other path) is dressed anew:
## model, weapon, offhand, outfit and animations come together in one rebuild, never piecemeal
var _cls_t := 0.0
func _class_sync_tick() -> void:
    for uid in heroes.keys():
        var b = heroes[uid]
        if not is_instance_valid(b) or (b as Node).get_parent() != self:
            continue
        var h := roster.get_hero(String(uid))
        var mdl = (b as HeroBody)._mdl
        if h.is_empty() or mdl == null or not (mdl as Node).has_meta("universal"):
            continue
        if String((mdl as Node).get_meta("class", "")) != String(h.get("class", "")):
            print("[CLASS-SYNC] ", uid, " ", (mdl as Node).get_meta("class", ""), " -> ", h.get("class", ""))
            _reclass_body(String(uid))

func _fish_pending_tick() -> void:
    for uid in fish_pending.keys():
        if not roster.is_alive(String(uid)):
            fish_pending.erase(uid)
        elif _hero_on_surface(String(uid)):
            fish_pending.erase(uid)
            print("[FISH-HELD] ", uid, " is up - off to the docks")
            _on_fish(String(uid))

func _on_fish(uid: String) -> void:
    # Mr E 16 Dec: never fish a hero who is in the dungeon. Hold the redeem until they are on the surface, then send them.
    if roster != null and roster.is_alive(uid) and not _hero_on_surface(uid):
        fish_pending[uid] = true
        print("[FISH-HELD] ", uid, " is below - the trip waits")
        return
    if not heroes.has(uid) or docks.is_empty():
        return
    var b: HeroBody = heroes[uid]
    var d: Array = docks[heroes.keys().find(uid) % docks.size()]
    var end: Vector3 = d[0]
    var fw: Vector3 = d[1]
    var land := end - fw * 12.0
    b.go(land, "fish", func() -> void:
        # out along the dock to the end, then cast
        b.position = Vector3(end.x + 1.0, DOCK_Y + 0.12, end.z - fw.z * 1.5)
        b.face_yaw = atan2(fw.x, fw.z)
        b.rotation.y = b.face_yaw
        for old in b.get_children():
            if old is Angler:
                old.queue_free()          # one rod per hero
        var ang := Angler.new()
        ang.who = b.person_name
        ang.water_y = WATER_Y
        ang.demo = true
        # D9: the hero strikes the bite with their own DEX (+ proficiency for a
        # ranger or a druid, who know the river)
        var fh: Dictionary = roster.get_hero(uid) if roster else {}
        if not fh.is_empty():
            ang.hook_bonus = roster.mod(fh, "dex") + (roster.prof(fh) if String(fh.get("class", "")) in ["ranger", "druid"] else 0)
            ang.luck += Roster.rep_tier(fh, "fishmonger")     # S152 System 39: silent, never announced
        ang.target = end + fw * 7.0 + Vector3(1.0, 0, 0)
        ang.target.y = WATER_Y
        ang.caught.connect(func(item: Dictionary, who: String) -> void:
            _on_caught(item, who)
            if String(item.get("cat", "")) == "fish":      # S152 System 39: a fish, never a boot
                var rh: Dictionary = roster.get_hero(uid) if roster else {}
                if not rh.is_empty():
                    Roster.rep_add(rh, "fishmonger")
                    # FIX-FISH: the fish itself lands in the hero's satchel so it can be sold.
                    # Keyed by id, name + sell value held for the satchel renderer.
                    if not rh.has("fish"):
                        rh["fish"] = {}
                    var _fid := String(item.get("id", ""))
                    var _fname := String(item.get("name", _fid))
                    var _fval := int(item.get("value", 0))
                    var _frar := String(item.get("rarity", "common"))
                    var _fmap: Dictionary = rh["fish"]
                    if _fmap.has(_fid) and _fmap[_fid] is Dictionary:
                        _fmap[_fid]["n"] = int(_fmap[_fid].get("n", 0)) + 1
                    else:
                        _fmap[_fid] = {"name": _fname, "value": _fval, "rarity": _frar, "n": 1}
                    if roster:
                        roster.changed.emit(uid)
                    var _fm := Economy.fishing_drops(String(item.get("id", "")), _fish_rng)     # FX-55: bone shards, reeds
                    if not _fm.is_empty() and has_node("Crafting"):
                        get_node("Crafting").grant(uid, _fm, "fish:%s" % String(item.get("id", "")))
            if int(item.get("strike", 0)) == 20:
                feed.append("%s rolls a 20 on the strike - a perfect hook!" % who)
                tag_feed("find", [who])
            feed.append("%s lands a %s (%s)!" % [who, item.get("name"), item.get("rarity")])
            tag_feed("find", [who])
            print("FEED ", feed.back()))
        b.add_child(ang))

## Rally (bits/points reward): a strong combat buff on the hero's next delve
## (or their live delve if they are already below). Grants giant/haste/heroism/
## regenerating for RALLY_SECS via the delve's state system.
## SV-180-F-B: 10 minutes (was 90s). Always sets rally_secs immediately so the
## buff shows on the hero sheet even in town; a live delve ALSO gets
## apply_rally pushed through (not either/or).
const RALLY_SECS := 600.0

func _on_rally(uid: String) -> void:
    if roster == null:
        return
    var h: Dictionary = roster.get_hero(uid)
    if h.is_empty() or not bool(h.get("alive", true)):
        return
    var hname := String(h.get("name", "A hero"))
    h["rally_secs"] = RALLY_SECS
    if delve != null and delve.has_method("apply_rally"):
        delve.call("apply_rally", uid, RALLY_SECS)
    feed.append("%s is rallied - strength, speed, courage, a healer's touch. 10 minutes of it, starting now." % hname)
    tag_feed("rally", [hname])
    print("FEED ", feed.back())

func _on_teleport_home(uid: String) -> void:
    # SV-177 e11: anti-stuck teleport reward. Drops the hero from the delve queue and
    # from chat.away, same as delve.ended does for a returning survivor, so the chat
    # bot stops thinking they are elsewhere. A live delve body (if any) finishes on
    # its own; the viewer is "home" from the chat/snapshot POV right away.
    if roster == null:
        return
    var h: Dictionary = roster.get_hero(uid)
    if h.is_empty():
        return
    var hname := String(h.get("name", "A hero"))
    var was_away := chat.away.has(uid)
    chat.away.erase(uid)
    chat.delve_queue.erase(uid)
    _solo_walking.erase(uid)
    _solo_held.erase(uid)
    _at_mouth.erase(uid)
    if was_away:
        feed.append("A column of light sets %s down in Bellmire square - the way out of wherever." % hname)
    else:
        feed.append("%s steps into Bellmire square - didn't see them leave." % hname)
    tag_feed("teleport", [hname])
    print("FEED ", feed.back())


func _on_delve(uid: String) -> void:
    if not heroes.has(uid) or not _scar_info.has("post"):
        return
    var b: HeroBody = heroes[uid]
    # W-LIVE: a point-redeemed errand comes straight here, not through !delve - put it in
    # chat's queue at the SOURCE so !muster and the party count read one list, not a union
    # reconciled twice. The !delve path already appended before it emitted: never twice.
    if not chat.delve_queue.has(uid):
        chat.delve_queue.append(uid)
    chat.away[uid] = "on the road to the scar"
    _muster_walk(uid)

func _muster_walk(uid: String) -> void:
    var b: HeroBody = heroes[uid]
    var post: Vector3 = _scar_info["post"]
    var mouth: Vector3 = _scar_info["mouth"]
    var gate: Vector3 = _scar_info.get("gate", post)
    var fw: Vector3 = _scar_info["fwd"]
    var k := heroes.keys().find(uid)
    var side := Vector3(-fw.z, 0, fw.x) * (float(k % 4) - 1.5) * 1.6
    b.go(gate, "delve", func() -> void:
        # past the guild post, up the track to wait at the mouth
        b._route = [post - fw * 3.0 + side, mouth + fw * (6.0 + float(k / 4) * 2.0) + side]
        b.stay = false
        b.errand = "delve"          # still on an errand for the last leg: nothing else may take this hero off the road
        b._route_done = func() -> void:
            _muster_arrive(uid))

func _muster_arrive(uid: String) -> void:
    if not heroes.has(uid) or _at_mouth.has(uid) or String(chat.away.get(uid, "")) != "on the road to the scar":
        return
    var b: HeroBody = heroes[uid]
    var fw: Vector3 = _scar_info["fwd"]
    b.face_yaw = atan2(-fw.x, -fw.z)
    b.rotation.y = b.face_yaw
    feed.append("%s stands at the mouth of the scar." % b.person_name)
    tag_feed("delve", [b.person_name])
    chat.away[uid] = "waiting at the mouth of the scar"
    print("FEED ", feed.back())
    _at_mouth.append(uid)
    if _muster_t < 0.0:
        _muster_t = 0.0
    _since_last = 0.0

func _begin_delve() -> void:
    if delve != null or _at_mouth.is_empty():
        return
    # SV-203-C / SV-205-G: hold delves for the duration of a bits_summon
    # raid - heroes stay queued at the mouth and descend as soon as the raid
    # wraps. SV-205-G widened the test from _bits_summon_active alone to
    # is_bits_summon_live() so a transient flag-off between reinforce waves
    # doesn't let a delve leak through (live verify saw 6 delves start inside
    # one Jestiny raid; the gate was being checked during a brief window where
    # the flag was false but raiders were still on the field).
    if raids != null and raids.has_method("is_bits_summon_live") and bool(raids.call("is_bits_summon_live")):
        print("[DELVE-BLOCKED] party delve held - bits_summon raid live")
        _muster_t = 0.0             # try again when the raid is over: -1 here left the party at the mouth for good
        _since_last = 0.0
        return
    delve = Delve.new()
    delve.town = self
    delve.roster = roster
    add_child(delve)
    # S165 (System 42a, engine belt-and-braces): the scar takes the first PARTY_CAP by arrival;
    # the rest stay at the mouth for the next muster. Everything below reads `going`, never
    # _at_mouth, so a hero who reaches the mouth while this delve is below is left waiting -
    # not hidden, not counted, and not freed as a "non-survivor" when it ends.
    var going: Array = _at_mouth.slice(0, Roster.PARTY_CAP)
    _at_mouth = _at_mouth.slice(Roster.PARTY_CAP)
    for uid in going:
        if heroes.has(uid):
            var gb: HeroBody = heroes[uid]
            gb._release_seat()
            gb._sat = false
            _muster_act.erase(uid)
            gb.visible = false
    # old rule: the party draws half a set of gear each from the rack (+2 to
    # every blow), or goes without and the town notes the want
    if economy.take("gear", float(going.size()) * 0.5):
        delve.kit_bonus = 2.0
        _stock_piles()
    for uid in going:
        chat.away[uid] = "below, in the scar"
    delve.start(going.duplicate())
    delve.ended.connect(func(survivors: Array) -> void:
        for uid in going:
            chat.away.erase(uid)
            chat.delve_queue.erase(uid)
            if heroes.has(uid):
                var hb: HeroBody = heroes[uid]
                if survivors.has(uid):
                    # they climb out of the scar mouth and walk home to the square
                    hb.visible = true
                    var mo: Vector3 = _scar_info.get("mouth", _market_pos)
                    var fw: Vector3 = _scar_info.get("fwd", Vector3(0, 0, 1))
                    var k := survivors.find(uid)
                    var p := mo + fw * (2.5 + float(k / 2) * 1.6) + Vector3(-fw.z, 0, fw.x) * (float(k % 2) - 0.5) * 1.6
                    p.y = height_at(p.x, p.z)
                    hb.global_position = p
                    hb.rotation.y = atan2(fw.x, fw.z)
                    hb.refresh()
                    var a := randf() * TAU
                    var home := _market_pos + Vector3(cos(a), 0, sin(a)) * 6.0
                    hb.stay = false
                    hb.go(home, "home", func() -> void:
                        hb.stay = true)
                else:
                    # out of people too, or every walker of the list (economy,
                    # casters) meets a freed hero there
                    people.erase(hb)
                    hb.queue_free()
                    heroes.erase(uid)
        # D63.4: a party home from the scar is received by a festival that is on -
        # or, now and then, the town throws one for them
        var home_names: Array = []
        for su in survivors:
            if heroes.has(su):
                home_names.append(String((heroes[su] as HeroBody).person_name))
        if not home_names.is_empty():
            if festival:
                feed.append("%s come%s home from the scar to a festival, and the square cheers them in." \
                    % [", ".join(home_names), "" if home_names.size() > 1 else "s"])
                tag_feed("festival", home_names)
            elif randf() < 0.4:
                # SV-214-C: gated behind ALLOW_AUTO_FESTIVAL. Hero-return
                # festival auto-fire is suspended for launch; viewer bits
                # tier gifts remain the only path.
                if ALLOW_AUTO_FESTIVAL:
                    print("[FESTIVAL-GATE] hero-return festival firing (ALLOW_AUTO_FESTIVAL=true) survivors=", home_names)
                    start_festival("hero", home_names)
                else:
                    print("[FESTIVAL-GATE] hero-return festival SKIPPED (gated for launch) survivors=", home_names)
        delve.queue_free()
        delve = null
        # S165: whoever was left at the mouth (over the cap, or arrived while this party was
        # below) gets their own muster now, timer from zero
        _at_mouth = _at_mouth.filter(func(u): return heroes.has(u))
        if not _at_mouth.is_empty():
            _muster_t = 0.0
            _since_last = 0.0)


## S166 System 42c (DIRECTIVE sup-nov27-1844): !solo - one hero goes down ALONE and AT ONCE.
## A solo delve SKIPS THE QUEUE ENTIRELY: it never enters chat.delve_queue or _at_mouth, its
## road state is not "on the road to the scar" (the string _viewer_muster counts), and it runs
## in its OWN Delve on its own lane, so it neither waits for the open muster nor blocks it -
## town.delve (the open party) and any number of solo delves run side by side. Lanes go
## NEGATIVE (-1, -2, ...) because adventurers.gd counts the town band's lanes up from 1.
## Balance: nothing is split - every share rule in delve.gd divides by the alive party, and a
## party of one takes the whole purse and every XP itself; it is harder because there is no
## healer, no second sword and no one to pull it back up. kit draws half a set like anyone.
## Returns "" when the hero sets off, or the one-line reason it cannot - the chat bot's reply.
const SOLO_AWAY := "on the road to the scar, alone"
var solo_delves := {}          # uid -> Delve (live solo delves)
var _solo_walking := {}        # uid -> true while walking to the mouth
var _solo_lane := 0

func solo_refusal(uid: String) -> String:
    if roster == null or roster.get_hero(uid).is_empty():
        return "You have no hero yet - !enlist first."
    if not roster.is_alive(uid):
        return "Your hero is not on their feet yet."
    if rally != null and bool(rally.get("active")) and (rally.get("participants") as Dictionary).has(uid):
        return "Your hero is fighting the arena beast."
    if not _scar_info.has("post"):
        return "The scar is not open yet."
    if solo_delves.has(uid) or _solo_walking.has(uid):
        return "You are already going down alone."
    if _at_mouth.has(uid) or chat.delve_queue.has(uid) or String(chat.away.get(uid, "")).contains("scar"):
        return "You are already bound for the scar with the muster - you cannot also go alone."
    if delve != null and delve.party.any(func(m): return String(m.get("uid", "")) == uid):
        return "You are below with the party already."
    return ""

func _on_solo(uid: String) -> String:
    if not heroes.has(uid) and roster != null and roster.is_alive(uid) and not roster.get_hero(uid).is_empty():
        _raise(uid)
    var why := solo_refusal(uid)
    if why != "" or not heroes.has(uid):
        return why if why != "" else "Your hero is not in the valley."
    var b: HeroBody = heroes[uid]
    _solo_walking[uid] = true
    chat.away[uid] = SOLO_AWAY
    feed.append("%s sets out for the scar alone." % b.person_name)
    tag_feed("delve", [b.person_name])
    print("FEED ", feed.back())
    _solo_walk(uid)
    return ""

func _solo_walk(uid: String) -> void:
    var b: HeroBody = heroes[uid]
    var post: Vector3 = _scar_info["post"]
    var mouth: Vector3 = _scar_info["mouth"]
    var gate: Vector3 = _scar_info.get("gate", post)
    var fw: Vector3 = _scar_info["fwd"]
    b.go(gate, "delve", func() -> void:
        b._route = [post - fw * 3.0, mouth + fw * 3.0]
        b.stay = false
        b.errand = "delve"
        b._route_done = func() -> void:
            _solo_enter(uid))

## A walk to the scar can be lost: another call takes the body (dragon, arena, a chore), or no route is found. Every
## few seconds each hero "on the road" is checked and sent again; after three tries they are taken as arrived.
## A solo delver held back by a raid goes down as soon as it is over.
var _solo_held := {}
var _road_t := 0.0
var _road_lost := {}            # uid -> checks in a row with no walk under way
var _road_pos := {}             # uid -> where they stood at the last check
func _road_watch(delta: float) -> void:
    _road_t -= delta
    if _road_t > 0.0 or chat == null or not _scar_info.has("post"):
        return
    _road_t = 5.0
    var raid_holds: bool = raids != null and bool(raids.call("is_bits_summon_live"))
    for uid in _solo_held.keys():
        if not raid_holds:
            _solo_held.erase(uid)
            _solo_enter(uid)
    for uid in chat.away.keys():
        if uid == played_uid:
            continue                    # a person is driving: never walked or lifted for them
        var st := String(chat.away[uid])
        var solo: bool = st == SOLO_AWAY
        if st == "waiting at the mouth of the scar":
            _road_lost.erase(uid)
            if delve == null and heroes.has(uid):
                if not _at_mouth.has(uid):
                    print("[ROAD-WATCH] ", uid, " waiting at the mouth but on no muster list: listed again")
                    _at_mouth.append(uid)
                if _muster_t < 0.0:
                    _muster_t = 0.0
                    _since_last = 0.0
            continue
        if not solo and st != "on the road to the scar":
            _road_lost.erase(uid)
            continue
        if not heroes.has(uid) or not is_instance_valid(heroes[uid]):
            continue
        var b: HeroBody = heroes[uid]
        # walking means MOVING: a hero can hold a route and never step it (raid defence and other duties leave
        # "stay" set on the body), and then read as walking for hours
        var stood: Vector3 = _road_pos.get(uid, Vector3.INF)
        _road_pos[uid] = b.global_position
        if b.errand == "delve" and not b._route.is_empty() and not b.stay and b.global_position.distance_to(stood) > 1.0:
            _road_lost.erase(uid)
            continue
        if raids != null and bool(raids._live):
            continue        # fighting on the way: judged again when the raid is over
        if rally != null and bool(rally.get("active")) and (rally.get("participants") as Dictionary).has(uid):
            continue
        if stood == Vector3.INF:
            continue        # first sight of this walk: nothing to compare with yet
        _road_lost[uid] = int(_road_lost.get(uid, 0)) + 1
        var n: int = _road_lost[uid]
        print("[ROAD-WATCH] ", b.person_name, " lost the way to the scar (", n, "), errand='", b.errand, "'")
        b.visible = true
        if n <= 3:
            if solo:
                _solo_walk(uid)
            else:
                _muster_walk(uid)
            continue
        _road_lost.erase(uid)
        var mouth: Vector3 = _scar_info["mouth"]
        var at: Vector3 = mouth + (_scar_info["fwd"] as Vector3) * 5.0
        b._route = []
        b._route_done = Callable()
        b.errand = ""
        b.stay = true
        b.global_position = Vector3(at.x, height_at(at.x, at.z), at.z)
        if solo:
            _solo_enter(uid)
        else:
            _muster_arrive(uid)

## the solo hero reaches the mouth and goes straight in - no muster, no wait
func _solo_enter(uid: String) -> void:
    if not _solo_walking.has(uid):
        return                      # recalled on the way: the walk's end means nothing now
    _solo_walking.erase(uid)
    if solo_delves.has(uid) or not heroes.has(uid) or not roster.is_alive(uid):
        chat.away.erase(uid)
        return
    # SV-203-C / SV-205-G: solo delver uses the same widened gate as the
    # party delve - is_bits_summon_live() covers active + raiders-on-field
    # tail state so no delve leaks through a transient flag-off window.
    if raids != null and raids.has_method("is_bits_summon_live") and bool(raids.call("is_bits_summon_live")):
        chat.away[uid] = "waiting at the scar - the town is under raid"
        print("[DELVE-BLOCKED] solo delve for ", uid, " held - bits_summon raid live")
        _solo_walking[uid] = true
        _solo_held[uid] = true
        return
    var d := Delve.new()
    d.town = self
    d.roster = roster
    _solo_lane -= 1
    d.lane = _solo_lane
    d.solo = true                  # S167 System 43: its floors feed the hero's solo_deepest
    add_child(d)
    solo_delves[uid] = d
    (heroes[uid] as Node3D).visible = false
    if economy.take("gear", 0.5):
        d.kit_bonus = 2.0
        _stock_piles()
    chat.away[uid] = "below, in the scar, alone"
    feed.append("%s goes down into the scar alone." % (heroes[uid] as HeroBody).person_name)
    tag_feed("delve", [(heroes[uid] as HeroBody).person_name])
    print("FEED ", feed.back())
    d.start([uid])
    d.ended.connect(func(survivors: Array) -> void:
        solo_delves.erase(uid)
        chat.away.erase(uid)
        if heroes.has(uid):
            var hb: HeroBody = heroes[uid]
            if survivors.has(uid):
                hb.visible = true
                var mo: Vector3 = _scar_info.get("mouth", _market_pos)
                var fw: Vector3 = _scar_info.get("fwd", Vector3(0, 0, 1))
                var p := mo + fw * 2.5
                p.y = height_at(p.x, p.z)
                hb.global_position = p
                hb.rotation.y = atan2(fw.x, fw.z)
                hb.refresh()
                var a := randf() * TAU
                hb.stay = false
                hb.go(_market_pos + Vector3(cos(a), 0, sin(a)) * 6.0, "home", func() -> void:
                    hb.stay = true)
            else:
                people.erase(hb)
                hb.queue_free()
                heroes.erase(uid)
        d.queue_free())


func _nearest_road(p: Vector3) -> Vector2i:
    var best := Vector2i(-1, -1)
    var bd := 1e18
    for cell in road_cells:
        var c: Vector3 = Hex.pos(cell.x, cell.y)
        var d: float = (c.x - p.x) * (c.x - p.x) + (c.z - p.z) * (c.z - p.z)
        if d < bd:
            bd = d
            best = cell
    return best

## Street route between two points: to the nearest road, along the road graph
## (breadth-first over road hexes), off the road to the destination. Walkers
## keep to the right of the centreline so two-way traffic does not collide.
func route(from: Vector3, to: Vector3) -> Array:
    if nav and nav.ready_ok:
        var pp := nav.path(from, to)
        if pp.size() > 0:
            if _roads == null:
                _roads = preload("res://scripts/road_routes.gd").new()
                _roads.setup(self)
            pp = _roads.better(from, to, pp)
            var out: Array = []
            for i in range(1, pp.size()):
                out.append(pp[i])
            # only finish on the exact spot if it is walkable ground - or a
            # step or two beyond it with nothing solid between (a door spot
            # sits closer to its house than the navmesh's half-metre margin)
            var last: Vector3 = pp[pp.size() - 1]
            var gap := Vector2(to.x - last.x, to.z - last.z).length()
            if gap < 0.6 or (gap < 2.6 and _clear_line(last, to)):
                out.append(to)
            return out
    var a := _nearest_road(from)
    var b := _nearest_road(to)
    if a.x < 0 or b.x < 0:
        return [to]
    var prev := {a: a}
    var q: Array[Vector2i] = [a]
    while not q.is_empty():
        var c: Vector2i = q.pop_front()
        if c == b:
            break
        for n in Hex.neighbours(c):
            if road_cells.has(n) and not prev.has(n):
                prev[n] = c
                q.append(n)
    if not prev.has(b):
        return [to]
    var cells: Array[Vector2i] = []
    var cur := b
    while cur != a:
        cells.push_front(cur)
        cur = prev[cur]
    cells.push_front(a)
    var pts: Array = []
    for i in range(cells.size()):
        var p: Vector3 = Hex.pos(cells[i].x, cells[i].y)
        var nx: Vector3 = Hex.pos(cells[mini(i + 1, cells.size() - 1)].x, cells[mini(i + 1, cells.size() - 1)].y)
        var t := nx - p
        t.y = 0.0
        if t.length() > 0.1:
            t = t.normalized()
            p += Vector3(-t.z, 0.0, t.x) * 1.8
        pts.append(p)
    if _wall_info.has("ax"):
        var ax: float = float(_wall_info["ax"])
        var az: float = float(_wall_info["az"])
        if sqrt(pow(to.x / ax, 2.0) + pow(to.z / az, 2.0)) > 1.0:
            var gbest := Vector3.ZERO
            var gd := 1e9
            for g in _wall_info.get("gates", []):
                var gv: Vector3 = g
                if gv.distance_to(to) < gd:
                    gd = gv.distance_to(to)
                    gbest = gv
            if gd < 1e8:
                var out := Vector3(gbest.x, 0.0, gbest.z).normalized()
                pts.append(gbest - out * 6.0)
                pts.append(gbest + out * 10.0)
    pts.append(to)
    return pts

## ---- D1: people give each other room. A coarse 2 m grid of everyone out on
## the streets (and D16a: the town's animals), rebuilt once a physics frame;
## crowd_push(v) is the shove away from whoever stands closer than CROWD_R
## (posted folk count as obstacles).
## D16a LOCAL AVOIDANCE: the shove is a velocity (m/s). Soft out to CROWD_R,
## hard inside two bodies' width (faster than anyone walks, so nobody is ever
## walked through). Given the walker's heading, it also YIELDS: someone in the
## way within CROWD_LOOK m ahead is passed on the side away from them (dead
## ahead: the walker's right) - the one coming the other way does the same, so
## two folk meeting in a gate step aside and pass instead of walking into each
## other. Someone ahead going the same way more slowly is followed, not shoved.
## D91: the avoidance itself now lives in crowd.gd (class Crowd), shared with
## the dungeon - ONE copy. The numbers are Crowd's; these names stay for the
## wagon push below and anyone reading town.CROWD_*.
const CROWD_R := Crowd.CROWD_R
const CROWD_LOOK := Crowd.CROWD_LOOK
const CROWD_SOFT := Crowd.CROWD_SOFT
const CROWD_HARD := Crowd.CROWD_HARD
const CROWD_YIELD := Crowd.CROWD_YIELD
var crowd := Crowd.new()

## how wide someone is (centre to shoulder): folk, children, riders, animals
static func body_r(o: Node3D) -> float:
    return Crowd.body_r(o)

func crowd_push(v: Node3D, dir := Vector3.ZERO) -> Vector3:
    if not crowd.fresh():
        for o in people:
            if not is_instance_valid(o) or not (o as Node3D).visible or bool(o.get("inside")):
                continue
            crowd.add(o)
        for a in animals:
            if is_instance_valid(a) and (a as Node3D).visible and float(a.get("float_y")) == INF:
                crowd.add(a)
    var push := crowd.push(v, dir)
    if dyn_obstacles:
        push += _wagon_push(v, v.global_position, body_r(v), dir)      # D16c
    return push

## ---- D91c THE TOWN'S LATE SETTLE (the dungeon has had one since D91b). crowd_push only shoves
## a body that is WALKING - two beasts grazing side by side, a pair stood chatting, a horse
## turned out on top of another never moved, so they stood inside each other for good (two
## horses in one paddock were 17k of the 54k overlapping pair-samples in two minutes). After
## every walker's physics step this parts any pair closer than the sum of their body_r with
## the SAME Crowd.settle the dungeon runs (one copy), never into a solid footprint, never off a
## beast's own ground, never up or down a bank. Somebody sat on a seat is pinned: the other one
## steps out of him.
## settle_on = false only for a before figure.
var settle_on := true
var settle_worst := 0.0
var _settler: Node = null

class _TownSettler extends Node:
    var t: Node
    func _physics_process(_dt: float) -> void:
        if t.settle_on:
            t._town_settle()
        t._fx_diag()
    # and once more at the END of the drawn frame: a raid moves its defenders and the folk it
    # sends running in _process, after the physics settle (a chief and a fleeing priest 3 cm
    # into each other, 17 frames of a 20-minute soak)
    func _process(_dt: float) -> void:
        if t.settle_on:
            t._town_settle()

## FX-3 diagnostics, real-time (Engine.time_scale does not stretch them): [AUTONOMY] every
## 10 s says whether routines are firing (n_idle > 50 sustained = they are not; < 10 = they are,
## so 'nobody moves' would be a camera/render matter), [COLLISION-SUMMARY] every 15 s.
var _fx_auto_ms := 0
var _fx_coll_ms := 0

func _fx_diag() -> void:
    var now := Time.get_ticks_msec()
    if _fx_auto_ms == 0:
        _fx_auto_ms = now
        _fx_coll_ms = now
        return
    if now - _fx_auto_ms >= 10000:
        _fx_auto_ms = now
        var n_routing := 0
        var n_staying := 0
        var n_idle := 0
        var n_total := 0
        for o in people:
            if not is_instance_valid(o):
                continue
            n_total += 1
            if o.stay:
                n_staying += 1
            elif not o._route.is_empty():
                n_routing += 1
            elif o.visible and not o.inside:
                n_idle += 1
        print("[AUTONOMY] n_routing=", n_routing, " n_staying=", n_staying, " n_idle=", n_idle, " n_total=", n_total)
    if now - _fx_coll_ms >= 15000:
        _fx_coll_ms = now
        Townsfolk.print_collision_summary()

func _settle_bodies(pinned: Dictionary) -> Array:
    var out: Array = []
    for o in people:
        if not is_instance_valid(o) or not (o as Node3D).visible or bool(o.get("inside")):
            continue
        if o.get("_sat") == true:
            pinned[o.get_instance_id()] = true
        out.append(o)
    for a in animals:
        if is_instance_valid(a) and (a as Node3D).visible and float(a.get("float_y")) == INF:
            out.append(a)
    return out

## where the settle may set a body down: centre outside every solid footprint, on the same
## ground (not down a bank or off a bridge), and a beast inside its own pen or field
func _settle_ok(p: Vector3, _r: float, b: Node3D = null) -> bool:
    if b == null:
        return solid_at(p, 0.0).is_empty()
    # (one already inside a footprint on purpose - the step through a door, onto a seat - may
    # be moved inside it; anyone else is never set down in one)
    if not solid_at(p, 0.0).is_empty() and solid_at(b.global_position, 0.0).is_empty():
        return false
    # the GROUND under the new spot against the ground under the old one, not the body's own
    # height - a guard on the keep's steps stands above the terrain and must still be settled
    var bp := b.global_position
    if absf(height_at(p.x, p.z) - height_at(bp.x, bp.z)) > 0.6:
        return false
    if b.has_method("on_ground_ok") and not bool(b.call("on_ground_ok", p)):
        return false
    return true

var settle_us := 0               # D91c: what the settle costs (tools/_d91_town.gd prints it)
var settle_n := 0
var settle_prep_us := 0
func _town_settle() -> void:
    var t0 := Time.get_ticks_usec()
    var pinned := {}
    var bodies := _settle_bodies(pinned)
    _settle_out(bodies, pinned)
    var t1 := Time.get_ticks_usec()
    settle_prep_us += t1 - t0
    settle_worst = Crowd.settle(bodies, _settle_ok, pinned)
    settle_us += Time.get_ticks_usec() - t0
    settle_n += 1

## D91c: the HARD RING for footprints. A walker's every step goes through keep_walkable, but a
## body STANDING STILL never steps - set down at its spawn, a door or a stall inside a house's,
## a crate's or a bush's footprint, it stood there until its next walk (four folk in the north
## houses for 25 s, a corgi in a crate). Anyone not on a door or seat leg and not sat whose
## centre is inside a solid footprint is set back out of it here, every physics frame.
var settled_out := 0
func _settle_out(bodies: Array, pinned: Dictionary) -> void:
    for b in bodies:
        if pinned.has(b.get_instance_id()):
            continue
        var leg = b.get("_dbg_leg")
        if leg == 1 or leg == 2:
            continue
        var p: Vector3 = (b as Node3D).global_position
        if solid_at(p, 0.0).is_empty():
            continue
        var q := keep_walkable(p)
        if not solid_at(q, 0.0).is_empty():
            q = _post_clear(p, 0.05)        # a chain of footprints keep_walkable cannot clear
            q.y = height_at(q.x, q.z)
            if not solid_at(q, 0.0).is_empty():
                continue
        if b.has_method("on_ground_ok") and not bool(b.call("on_ground_ok", q)):
            continue
        (b as Node3D).global_position = q
        settled_out += 1

## ---- D16c DYNAMIC OBSTACLES. Everything that stands still is carved out of
## the navmesh and held off by solid_at (_solid_of, valley._solid); what MOVES
## is not: the carters' and travellers' wagons, the caravan, the pedlar's cart.
## Rebuilt once a physics frame from whoever has a .cart, each wagon is an
## oriented footprint; crowd_push steers round it (a hard push out of it, and a
## sidestep when it lies ahead) and off_wagons() puts a foot back out of it - a
## wagon rolling into someone stood still shoves them aside. A carter is never
## pushed off his own wagon. dyn_obstacles = false only for the before figure.
var dyn_obstacles := true
const WAGON_LOOK := 2.4
var _wag_f := -1
var _wag: Array = []               # [wagon, owner, centre (x,z), ax, az, half extents, y]
var _wag_box: Dictionary = {}      # wagon id -> [local centre (x,z) at scale, half extents]

func _wagon_box(w: Node3D) -> Array:
    var id := w.get_instance_id()
    if _wag_box.has(id):
        return _wag_box[id]
    var box := AABB()
    var first := true
    var inv := w.global_transform.affine_inverse()
    var st: Array = [w]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is MeshInstance3D:
            var ab: AABB = (inv * (c as MeshInstance3D).global_transform) * (c as MeshInstance3D).get_aabb()
            box = ab if first else box.merge(ab)
            first = false
        for g in c.get_children():
            st.append(g)
    var sc := w.scale.x
    var out: Array = [Vector2(box.get_center().x, box.get_center().z) * sc, Vector2(box.size.x, box.size.z) * 0.5 * sc] if not first else []
    _wag_box[id] = out
    return out

func _wagons() -> Array:
    var f := Engine.get_physics_frames()
    if f == _wag_f:
        return _wag
    _wag_f = f
    _wag.clear()
    if not dyn_obstacles:
        return _wag
    for o in people:
        if not is_instance_valid(o):
            continue
        var w = o.get("cart")
        if w == null or not is_instance_valid(w) or not (w as Node3D).is_visible_in_tree():
            continue
        var wb := _wagon_box(w)
        if wb.is_empty():
            continue
        var yaw: float = (w as Node3D).rotation.y
        var ax := Vector2(cos(yaw), -sin(yaw))
        var az := Vector2(sin(yaw), cos(yaw))
        var wp: Vector3 = (w as Node3D).global_position
        var lc: Vector2 = wb[0]
        _wag.append([w, o, Vector2(wp.x, wp.z) + ax * lc.x + az * lc.y, ax, az, wb[1], wp.y])
    return _wag

## the wagons' share of crowd_push: out of any wagon (hard), and round one that
## lies ahead (a sidestep, like the yield to a body coming the other way)
func _wagon_push(v: Node3D, p: Vector3, rv: float, dir: Vector3) -> Vector3:
    var push := Vector3.ZERO
    var own = v.get("cart")
    var p2 := Vector2(p.x, p.z)
    var d2 := Vector2(dir.x, dir.z)
    var side2 := Vector2(-dir.z, dir.x)
    for e in _wagons():
        if e[0] == own or e[1] == v or absf(float(e[6]) - p.y) > 3.0:
            continue
        var c: Vector2 = e[2]
        var he: Vector2 = (e[5] as Vector2) + Vector2(rv + 0.1, rv + 0.1)
        if p2.distance_to(c) > he.length() + WAGON_LOOK:
            continue
        var d := p2 - c
        var lx := d.dot(e[3])
        var lz := d.dot(e[4])
        var gx := he.x - absf(lx)
        var gz := he.y - absf(lz)
        if gx > 0.0 and gz > 0.0:
            var n: Vector2 = (e[3] as Vector2) * signf(lx if lx != 0.0 else 1.0) if gx < gz else (e[4] as Vector2) * signf(lz if lz != 0.0 else 1.0)
            push += Vector3(n.x, 0.0, n.y) * CROWD_HARD
            continue
        if dir == Vector3.ZERO:
            continue
        for k in [0.6, 1.2, 1.8, 2.4]:
            var q: Vector2 = p2 + d2 * float(k) - c
            if absf(q.dot(e[3])) < he.x and absf(q.dot(e[4])) < he.y:
                # pass on the side away from the wagon's middle
                var s := -side2 if (c - p2).dot(side2) > 0.0 else side2
                push += Vector3(s.x, 0.0, s.y) * CROWD_YIELD * (1.0 - float(k) / WAGON_LOOK * 0.7)
                break
    return push

## p put back out of any wagon but `who`'s own (feet, with a body's margin,
## plus `extra` - a spot to walk to is put clear of crowd_push's hard ring)
func off_wagons(p: Vector3, who: Node3D = null, extra := 0.0) -> Vector3:
    var own = who.get("cart") if who != null else null
    var r := (body_r(who) if who != null else FOOT_R) + 0.05 + extra
    for e in _wagons():
        if e[0] == own or e[1] == who or absf(float(e[6]) - p.y) > 3.0:
            continue
        var c: Vector2 = e[2]
        var he: Vector2 = (e[5] as Vector2) + Vector2(r, r)
        var d := Vector2(p.x, p.z) - c
        var lx := d.dot(e[3])
        var lz := d.dot(e[4])
        var gx := he.x - absf(lx)
        var gz := he.y - absf(lz)
        if gx <= 0.0 or gz <= 0.0:
            continue
        var mv: Vector2 = (e[3] as Vector2) * signf(lx if lx != 0.0 else 1.0) * (gx + 0.02) if gx < gz else (e[4] as Vector2) * signf(lz if lz != 0.0 else 1.0) * (gz + 0.02)
        p.x += mv.x
        p.z += mv.y
    return p

## Where `who` (stood still: a stop, a camp) draws their wagon up: on open
## ground beside them with a clear metre all round, so a parked wagon never
## plugs the lane between two stalls (the navmesh routes through that lane).
## [centre, wagon yaw] - straight behind if that is clear, else the nearest
## clear bearing round them; [] = nowhere better, leave it behind them.
const PARK_CLEAR := 0.9
func wagon_park(who: Node3D, max_k := 6, dist := 2.6) -> Array:
    var w = who.get("cart")
    if w == null or not is_instance_valid(w):
        return []
    var wb := _wagon_box(w)
    if wb.is_empty():
        return []
    var he: Vector2 = (wb[1] as Vector2) + Vector2(PARK_CLEAR, PARK_CLEAR)
    var lc: Vector2 = wb[0]
    var o := who.global_position
    var face: float = who.rotation.y
    for k in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6]:
        if absi(k) > max_k:
            continue        # D90: a towed cart parks within max_k*30 deg of straight behind - never swung through its hauler
        var a := face + float(k) * PI / 6.0          # owner faces a; wagon behind
        var back := Vector3(-sin(a), 0.0, -cos(a))
        # D90: Prop_Wagon's shafts run along its own +z, so a cart drawn up
        # behind its owner, shafts toward them, has yaw a (it was a + PI/2 -
        # side-on to them, the bug Mr. E reported three times)
        var yaw := a
        var ax := Vector2(cos(yaw), -sin(yaw))
        var az := Vector2(sin(yaw), cos(yaw))
        var wp := o + back * dist
        var c := Vector2(wp.x, wp.z) + ax * lc.x + az * lc.y
        var ok := true
        # not over a stallholder or a guard at their post
        for pp in people:
            if is_instance_valid(pp) and pp != who and bool(pp.get("stay")) and not bool(pp.get("inside")):
                var dq := Vector2(pp.global_position.x, pp.global_position.z) - c
                if absf(dq.dot(ax)) < he.x + 0.3 and absf(dq.dot(az)) < he.y + 0.3:
                    ok = false
                    break
        for ix in (range(-3, 4) if ok else []):
            for iz in range(-4, 5):
                var q: Vector2 = c + ax * he.x * float(ix) / 3.0 + az * he.y * float(iz) / 4.0
                var q3 := Vector3(q.x, 0.0, q.y)
                if not solid_at(q3, 0.0).is_empty():
                    ok = false
                    break
                if nav != null and nav.synced():
                    var nc: Vector3 = nav.closest(q3)
                    if Vector2(nc.x - q.x, nc.z - q.y).length() > 0.4:
                        ok = false
                        break
            if not ok:
                break
        if ok:
            return [Vector3(wp.x, height_at(wp.x, wp.z), wp.z), yaw]
    return []

## A walker's next leg p -> nx against the wagons (not who's own):
## [] the way is clear; ["under", q] nx itself is under a wagon - q is the
## nearest spot beside it; ["round", q] the leg crosses one - q is the corner to
## go round by (the cheaper of the four, on open ground)
func wagon_way(p: Vector3, nx: Vector3, who: Node3D = null) -> Array:
    var own = who.get("cart") if who != null else null
    var r := (body_r(who) if who != null else FOOT_R) + 0.15
    var a := Vector2(p.x, p.z)
    var b := Vector2(nx.x, nx.z)
    var n := maxi(int(a.distance_to(b) / 0.3), 1)
    for e in _wagons():
        if e[0] == own or e[1] == who or absf(float(e[6]) - p.y) > 3.0:
            continue
        var c: Vector2 = e[2]
        var he: Vector2 = (e[5] as Vector2) + Vector2(r, r)
        var bd := b - c
        if absf(bd.dot(e[3])) < he.x and absf(bd.dot(e[4])) < he.y:
            var q := off_wagons(nx, who, 0.4)
            return ["under", keep_walkable(q)]
        var hit := false
        for i in range(n + 1):
            var d := a.lerp(b, float(i) / float(n)) - c
            if absf(d.dot(e[3])) < he.x and absf(d.dot(e[4])) < he.y:
                hit = true
                break
        if not hit:
            continue
        var best := Vector3.INF
        var best_l := INF
        var ho := he + Vector2(0.35, 0.35)
        for sx in [-1.0, 1.0]:
            for sz in [-1.0, 1.0]:
                var k: Vector2 = c + (e[3] as Vector2) * ho.x * float(sx) + (e[4] as Vector2) * ho.y * float(sz)
                var kp := Vector3(k.x, p.y, k.y)
                if not solid_at(kp, FOOT_R).is_empty() or not _clear_line(p, kp):
                    continue
                # not the far corner: the way to it must not cross the wagon
                var crosses := false
                var m := maxi(int(a.distance_to(k) / 0.25), 1)
                for j in range(2, m):
                    var dj := a.lerp(k, float(j) / float(m)) - c
                    if absf(dj.dot(e[3])) < he.x and absf(dj.dot(e[4])) < he.y:
                        crosses = true
                        break
                if crosses:
                    continue
                # a corner the next leg can also be walked from is preferred
                var l := a.distance_to(k) + k.distance_to(b) + (0.0 if _clear_line(kp, nx) else 6.0)
                if l < best_l:
                    best_l = l
                    best = kp
        if best != Vector3.INF:
            best.y = height_at(best.x, best.z)
            return ["round", best]
    return []

## nothing solid on the straight line a -> b (feet only, no margin)
func _clear_line(a: Vector3, b: Vector3) -> bool:
    var n := maxi(int(Vector2(b.x - a.x, b.z - a.z).length() / 0.25), 1)
    for i in range(n + 1):
        if not solid_at(a.lerp(b, float(i) / float(n)), 0.05).is_empty():
            return false
    return true

## where a walker may put its foot: pushed back out of any house, stall,
## table or wall section it stepped into (height from the ground). A 4 m grid
## of the solid footprints - nav.closest() is a scan of every polygon (0.3 ms)
## and far too dear for every walker every frame.
const SOLID_CELL := 4.0
const FOOT_R := 0.15
var _sgrid: Dictionary = {}
var _sgrid_key := ""
var _sgrid_f := -100000

func _solid_footprints() -> Array:
    var rects: Array = _solid_rects.duplicate()
    for plot in plots:
        var sh: String = String(plot.get("shape", "a"))
        if not _house_box.has(sh):
            continue
        var he: Vector2 = (_house_box[sh][0] as Vector2) * 1.04 + Vector2(0.15, 0.15)
        var off: Vector2 = _house_box[sh][1]
        var yaw: float = float(plot["yaw"])
        var ax := Vector2(cos(yaw), -sin(yaw))
        var az := Vector2(sin(yaw), cos(yaw))
        var pp: Vector3 = plot["pos"]
        rects.append([Vector2(pp.x, pp.z) + ax * off.x + az * off.y, ax, az, he])
    for w in _wall_solid:
        var wp: Vector3 = w[0]
        var tg: Vector3 = w[1]
        rects.append([Vector2(wp.x, wp.z), Vector2(tg.x, tg.z), Vector2(-tg.z, tg.x), Vector2(1.9, 1.1)])
    return rects

func _solid_grid() -> Dictionary:
    var f := Engine.get_physics_frames()
    if f - _sgrid_f < 600:
        return _sgrid
    _sgrid_f = f
    var key := "%d/%d/%d" % [_solid_rects.size(), plots.size(), _wall_solid.size()]
    if key == _sgrid_key:
        return _sgrid
    _sgrid_key = key
    _sgrid = {}
    for r in _solid_footprints():
        var c: Vector2 = r[0]
        var he: Vector2 = r[3]
        var ext: float = (r[1] as Vector2).abs().x * he.x + (r[2] as Vector2).abs().x * he.y
        var ezt: float = (r[1] as Vector2).abs().y * he.x + (r[2] as Vector2).abs().y * he.y
        for gx in range(floori((c.x - ext - FOOT_R) / SOLID_CELL), floori((c.x + ext + FOOT_R) / SOLID_CELL) + 1):
            for gz in range(floori((c.y - ezt - FOOT_R) / SOLID_CELL), floori((c.y + ezt + FOOT_R) / SOLID_CELL) + 1):
                var k := Vector2i(gx, gz)
                if not _sgrid.has(k):
                    _sgrid[k] = []
                (_sgrid[k] as Array).append(r)
    return _sgrid

## the solid footprint p stands in (with margin m), or [] if none
func solid_at(p: Vector3, m := 0.0) -> Array:
    var cell = _solid_grid().get(Vector2i(floori(p.x / SOLID_CELL), floori(p.z / SOLID_CELL)))
    if cell == null:
        return []
    for r in cell:
        var d := Vector2(p.x, p.z) - (r[0] as Vector2)
        var he: Vector2 = r[3]
        if absf(d.dot(r[1])) < he.x + m and absf(d.dot(r[2])) < he.y + m:
            return r
    return []

## D91c: the nearest point to p whose centre is m clear of every solid footprint (a posted
## keeper is never pushed by anyone, so he must be SET DOWN clear - rings of 0.3 m out to 3 m)
func _post_clear(p: Vector3, m: float) -> Vector3:
    if solid_at(p, m).is_empty():
        return p
    for ring in range(1, 11):
        var rr := 0.3 * float(ring)
        for k in range(16):
            var a := TAU * float(k) / 16.0
            var q := p + Vector3(cos(a) * rr, 0.0, sin(a) * rr)
            if solid_at(q, m).is_empty():
                return q
    return p

## D91d: WHERE A BODY STEPS OUT OF A DOOR. Every exit used to set the body down on the door spot
## itself, so when the festival or dusk emptied a row of houses at once (the north houses at
## (33,-71), whose footprints overlap and leave a pocket one body wide) everyone landed on ONE
## point, exactly on top of each other, and the settle had no direction to part them in and only
## a wall to slide into - the last 2 overlap frames of D91c's 82k-frame town soak. Fix the source:
## pick the first spot on rings round the door that is clear of every footprint, on the door's own
## ground, and not already taken by somebody standing there. The door spot itself when it is free.
func door_emerge(door: Vector3, who: Node3D = null) -> Vector3:
    var wr := body_r(who) if who != null else Crowd.BODY_R
    var g0 := height_at(door.x, door.z)
    var best := door
    for ring in range(0, 5):
        var rr := 0.55 * float(ring)
        var n := 1 if ring == 0 else 8
        var a0 := randf() * TAU
        for k in range(n):
            var a := a0 + TAU * float(k) / float(n)
            var q := door + Vector3(cos(a) * rr, 0.0, sin(a) * rr)
            if ring > 0:
                if not solid_at(q, FOOT_R).is_empty():
                    continue
                if absf(height_at(q.x, q.z) - g0) > 0.6:
                    continue
            var taken := false
            for o in people:
                if o == who or not is_instance_valid(o) or not (o as Node3D).visible or bool(o.get("inside")):
                    continue
                var op: Vector3 = (o as Node3D).global_position
                if Vector2(op.x - q.x, op.z - q.z).length() < wr + body_r(o) + 0.05:
                    taken = true
                    break
            if not taken:
                q.y = height_at(q.x, q.z)
                return q
    best.y = g0
    return best

## SV-210-G: is a world-space point inside any building footprint?
## Thin wrapper around solid_at() with a 0.0 margin (just the rect itself),
## used by hero_body.gd muster to reject destinations that would land a
## hero inside a wall or under a roof. keep_walkable() already nudges
## out, but the raider-centroid muster call didn't go through it.
func is_inside_building(p: Vector3) -> bool:
    return not solid_at(p, 0.0).is_empty()

func keep_walkable(p: Vector3) -> Vector3:
    # D44b: a dense footprint cluster (the 15 south-market houses) overlaps, so
    # pushing out of one rect can shove the foot into its neighbour; three
    # passes left a walker ~1.5 m inside. More passes walk clear of a short
    # chain of overlapping rects.
    for i in range(6):
        var r := solid_at(p, FOOT_R)
        if r.is_empty():
            break
        var ax: Vector2 = r[1]
        var az: Vector2 = r[2]
        var he: Vector2 = r[3]
        var d := Vector2(p.x, p.z) - (r[0] as Vector2)
        var lx := d.dot(ax)
        var lz := d.dot(az)
        var gx := he.x + FOOT_R + 0.02 - absf(lx)
        var gz := he.y + FOOT_R + 0.02 - absf(lz)
        var mv := ax * signf(lx if lx != 0.0 else 1.0) * gx if gx < gz else az * signf(lz if lz != 0.0 else 1.0) * gz
        p.x += mv.x
        p.z += mv.y
    # D44b: two overlapping rects can trap the push in an oscillation the loop
    # above cannot resolve. The navmesh is the authority on walkable ground, so
    # snap to its nearest point - but only when the point is STILL solid, so the
    # common clear case pays no nav query. Pre-sync closest() returns p itself,
    # which would still be solid; the second solid_at guard keeps p in that case
    # rather than committing a point that has not actually left the footprint.
    if nav != null and nav.ready_ok and not solid_at(p, FOOT_R).is_empty():
        var q: Vector3 = nav.closest(p)
        if solid_at(q, FOOT_R).is_empty():
            p.x = q.x
            p.z = q.z
    # Mr E 16 Dec: a crowd shove or a side-step never leaves anyone standing in the water
    if nav != null and nav.ready_ok and in_river(p):
        var bank: Vector3 = nav.closest(p)
        if not in_river(bank):
            p.x = bank.x
            p.z = bank.z
    p.y = height_at(p.x, p.z)
    return p

func _count_inside() -> int:
    var n := 0
    for v in people:
        if v.inside:
            n += 1
    return n

func stats() -> Dictionary:
    var counts := {}
    for plot in plots:
        var id: String = plot["district"]
        counts[id] = int(counts.get(id, 0)) + 1
    var shapes := {}
    for plot in plots:
        var k: String = String(plot.get("shape", "?"))
        shapes[k] = int(shapes.get(k, 0)) + 1
    return {"bridge_z": snappedf(_bridge_z, 0.1), "wall": _wall_info, "landmarks": landmarks, "scar": _scar_info, "fields": _fields.map(func(f): return f[0]), "farms": farms, "animals": animals.size(), "pens": _pens, "furniture": _furniture, "docks": docks, "catches": fishing_log.size(), "inside": _count_inside(), "market": _market_pos, "people": people.size(), "shops": shops, "towers": towers, "rejected": _rejected, "overlap_dropped": _overlap_dropped, "house_box": _house_box, "shapes": shapes, "square": square.size(),
            "props": _props_made, "nature": _nature_made,
            "hexes": district_of.size(), "roads": road_cells.size(),
            "plots": plots.size(), "plots_per_district": counts,
            "livery": livery_of}

func _notification(what: int) -> void:
    if (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE) and persist and roster:
        roster.save_all()
        _save_rep_sinks()

## ================================ caravans =================================
## Ported from the old town._caravan: a caravan master comes in on the west
## road with a wagon, stands at the market, and after a while settles the trade
## against the town's prices - selling goods the town is short of (price above
## 1.12x base, treasury over 80), buying up anything over 90 in store - then
## heads back out. One every 70-120 s.
var _caravan_t := randf_range(70.0, 120.0)
var _caravans: Array = []       # {v, start, phase, t}

func _caravan() -> void:
    var gw := _gate(-1.0)
    var outw := Vector3(gw.x, 0, gw.z).normalized()
    var start := gw + outw * 45.0
    start.y = height_at(start.x, start.z)
    var v := Townsfolk.new()
    v.role = "caravan"
    v.model = "Rogue_Hooded.glb"
    v.tint = Color(0.62, 0.86, 0.66)
    v.person_name = "Caravan master"
    v.speed = 3.2
    v.town = self
    v.position = start
    add_child(v)
    # SV-211-E: caravan carries trade goods arriving at town.
    var w := _spawn_raw(MKPROPS, "Prop_Wagon", Vector3(start.x, start.y, start.z) - outw * -2.6, PI * 0.5, 0.8)
    _attach_wagon_cargo(w, "trade")
    v.cart = w
    # SV-206-Q: load the arriving wagon with visible cargo. 2-3 crates / barrels
    # on the bed. Despawned when the caravan starts its "out" phase so the
    # return journey looks empty - traded goods stay in Bellmire.
    _load_wagon_cargo(w, "supply")
    var stand := _market_pos + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
    if hub_stand != Vector3.ZERO:                # the Logistics Hub outside the west gate takes caravans now
        stand = hub_stand + Vector3(randf_range(-6, 6), 0, randf_range(-1.5, 1.5))
    v._route = route(start, stand)
    v._linger = 99999.0
    # H29.6: which of the content writer's caravans this is (items.json caravan_manifests,
    # first_tier <= the town's growth tier). A crossing has none listed: "" = no manifest.
    var man := ""
    var cms: Variant = (Economy.items_data().get("caravan_manifests", {}) as Dictionary).get("caravans", [])
    if cms is Array and economy:
        var ok: Array = []
        for m in (cms as Array):
            if m is Dictionary and int((m as Dictionary).get("first_tier", 99)) <= int(economy.town_level):
                ok.append(String((m as Dictionary).get("id", "")))
        if not ok.is_empty():
            man = String(ok[randi() % ok.size()])
    _caravans.append({"v": v, "start": start, "phase": "in", "t": 0.0, "wagon": w, "manifest": man})
    feed.append("A trade caravan is sighted on the west road.")
    tag_feed("caravan")
    # D37: E3PO greets an arriving caravan (notables is town-held, call it directly)
    if notables and notables.has_method("_e3po_say"):
        notables._e3po_say("trader_arrives")

func _caravan_pass(delta: float) -> void:
    _caravan_t -= delta
    if _caravan_t <= 0.0:
        _caravan_t = randf_range(70.0, 120.0)
        _caravan()
    for c in _caravans.duplicate():
        var v: Townsfolk = c["v"]
        if not is_instance_valid(v):
            _caravans.erase(c)
            continue
        match String(c["phase"]):
            "in":
                if v._route.is_empty():
                    c["phase"] = "trade"
                    c["t"] = 16.0
            "trade":
                c["t"] = float(c["t"]) - delta
                if float(c["t"]) <= 0.0:
                    _settle_trade()
                    # SV-206-Q: trade settled; the wagon is empty on the way out.
                    if is_instance_valid(c["wagon"]):
                        _unload_wagon_cargo(c["wagon"])
                    v._route = route(v.global_position, c["start"])
                    c["phase"] = "out"
            "out":
                if v._route.is_empty():
                    if is_instance_valid(c["wagon"]):
                        (c["wagon"] as Node).queue_free()
                    v.queue_free()
                    _caravans.erase(c)

## SV-206-Q: load visible cargo onto a wagon's bed. kind selects the look:
##   supply   -> 2 wooden crates + 1 barrel (grocery run / weekly supply)
##   trade    -> 2 chests + 1 crate   (exchange goods, trade caravan)
##   festival -> banner cloth + barrel (gift caravan under cheer tier 3/4)
## Reuses the existing /assets/props/ prop GLBs via _spawn_raw. The cargo is
## kept in a group "wagon_cargo" on the wagon so _unload_wagon_cargo can find
## and free it when the wagon heads out. Prop paths that fail to load leave
## the bed empty with no crash.
func _load_wagon_cargo(wagon: Node3D, kind: String) -> void:
    if wagon == null or not is_instance_valid(wagon):
        return
    var picks: Array = []
    match kind:
        "supply":    picks = [["Crate_Wooden", Vector3(0.0, 0.42, 0.0), 0.7], \
                              ["Crate_Wooden", Vector3(0.0, 0.42, 0.7), 0.7], \
                              ["Barrel", Vector3(0.0, 0.42, -0.7), 0.7]]
        "trade":     picks = [["Chest_Wood", Vector3(0.0, 0.42, 0.0), 0.65], \
                              ["Chest_Wood", Vector3(0.0, 0.42, 0.7), 0.65], \
                              ["Crate_Wooden", Vector3(0.0, 0.42, -0.7), 0.7]]
        "festival":  picks = [["Barrel", Vector3(0.0, 0.42, 0.0), 0.75], \
                              ["Banner_1", Vector3(0.0, 0.5, 0.6), 0.8]]
        _:           picks = [["Crate_Wooden", Vector3(0.0, 0.42, 0.0), 0.7]]
    var cargo_root := Node3D.new()
    cargo_root.name = "wagon_cargo"
    wagon.add_child(cargo_root)
    for p in picks:
        var nm: String = String(p[0])
        var at: Vector3 = p[1]
        var sc: float = float(p[2])
        var path := MKPROPS + nm + ".gltf"
        if not ResourceLoader.exists(path):
            path = MKPROPS + nm + ".glb"
        if not ResourceLoader.exists(path):
            continue
        var n: Node3D = (load(path) as PackedScene).instantiate()
        n.position = at
        n.scale = Vector3.ONE * sc
        cargo_root.add_child(n)

## SV-206-Q: strip the cargo pile off a wagon that is about to head out of town.
func _unload_wagon_cargo(wagon: Node3D) -> void:
    if wagon == null or not is_instance_valid(wagon):
        return
    var cr := wagon.get_node_or_null("wagon_cargo")
    if cr != null and is_instance_valid(cr):
        cr.queue_free()

func _settle_trade() -> void:
    var spent := 0
    var sold := []
    var bought := []
    for g in Economy.GOODS:
        var pr: float = economy.price(g)
        var base_p: float = Economy.BASE_PRICE[g]
        var have: float = economy.stock.get(g, 0.0)
        if pr > base_p * 1.12 and economy.treasury > 80:
            var qty := 8.0
            economy.add(g, qty)
            var cost := int(qty * pr * 0.85)
            economy.treasury = max(0, economy.treasury - cost)
            spent += cost
            sold.append(g)
        elif have > 90.0:
            var qty2: float = min(30.0, have * 0.3)
            economy.take(g, qty2)
            economy.treasury += int(qty2 * maxf(pr, base_p * 0.5) * 0.9)
            bought.append(g)
    if not sold.is_empty():
        feed.append("Caravan sells the town %s for %d gold." % [", ".join(sold), spent])
        tag_feed("caravan")
    if not bought.is_empty():
        feed.append("Caravan buys up surplus %s." % ", ".join(bought))
        tag_feed("caravan")
    if sold.is_empty() and bought.is_empty():
        feed.append("The caravan finds nothing worth trading and moves on.")
        tag_feed("caravan")
    _stock_piles()

## ================================ settlers =================================
## old town._arrive: a newcomer walks in at the west gate and goes to work.
## Here they get a home and a workplace exactly as the founding ROSTER did.
func home_count() -> int:
    var n := 0
    for pl in plots:
        if not pl.has("back") and not pl.has("shop") and not pl.has("landmark") and pl.has("door"):
            n += 1
    return n

func arrive(role: String, blurb: String) -> Townsfolk:
    var row: Array = []
    for r in ROSTER:
        if String(r[0]) == role:
            row = r
            break
    if row.is_empty():
        return null
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    var v := Townsfolk.new()
    v.role = role
    v.model = Townsfolk.body_for(role, row[2], rng.randi())
    v.tint = Color(float(row[3]), float(row[4]), float(row[5]))
    v.person_name = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
    v.town = self
    var pool: Array = []
    for pl in plots:
        if String(pl.get("district", "")) == String(row[1]):
            pool.append(pl)
    if pool.is_empty():
        pool = plots
    var home_plot: Dictionary = _home_for(rng)
    var work_plot: Dictionary = pool[rng.randi() % pool.size()]
    var lmk: String = String(ROLE_LANDMARK.get(role, ""))
    for pl in plots:
        if lmk != "" and String(pl.get("landmark", "")) == lmk:
            work_plot = pl
    for site in _sites:
        if lmk != "" and String(site["landmark"]) == lmk:
            work_plot = site
    v.home = _door(home_plot)
    v.home_in = _door_in(home_plot)
    v.work = _door(work_plot)
    v.work_in = _door_in(work_plot)
    if role == "trader":
        v.work = _market_pos + Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-7.0, 7.0))
    v.set_meta("hp", {"guard": 64.0, "chief": 40.0}.get(role, 28.0))
    var gw := _gate(-1.0)
    var start := gw + Vector3(gw.x, 0, gw.z).normalized() * 30.0
    start.y = height_at(start.x, start.z)
    v.position = start
    add_child(v)
    people.append(v)
    v._route = route(start, v.work)
    var line := blurb % v.person_name
    if _on_streets() > STREET_CAP and role != "guard":
        _keep_indoors(v)
    feed.append(line)
    tag_feed("arrival")
    print("FEED ", line)
    return v

## ---- D7: a population cap on the STREETS, not on the town. Past STREET_CAP
## walkers a newcomer still settles - a soul of Bellmire, counted for the town's
## level, fed and taxed - but keeps to the house (no body walking, no physics).
## When someone in the streets is buried, one of them steps out to take the place.
const STREET_CAP := 200
var indoor_souls := 0

func _on_streets() -> int:
    var n := 0
    for p in people:
        if is_instance_valid(p) and not p.has_meta("indoor_soul"):
            n += 1
    return n

func _keep_indoors(v: Townsfolk) -> void:
    v.set_meta("indoor_soul", true)
    v._route = []
    v.inside = true
    v.visible = false
    v.global_position = Vector3(v.home.x, height_at(v.home.x, v.home.z), v.home.z)
    v.process_mode = Node.PROCESS_MODE_DISABLED
    indoor_souls += 1

func _step_out() -> void:
    for p in people:
        if is_instance_valid(p) and p.has_meta("indoor_soul"):
            var v: Townsfolk = p
            v.remove_meta("indoor_soul")
            v.process_mode = Node.PROCESS_MODE_INHERIT
            v.inside = true          # comes out of the front door on its next trip
            v._wait = randf_range(1.0, 6.0)
            indoor_souls -= 1
            return

## a townsfolk dies: the line, the fall, and the body cleared after a while
func bury(v: Townsfolk, line: String) -> void:
    if not is_instance_valid(v):
        return
    if Townsfolk.is_immortal(v):      # FX-5: shopkeepers / landmark NPCs / notables are never buried
        return
    people.erase(v)
    if v.has_meta("indoor_soul"):
        indoor_souls -= 1
    elif _on_streets() < STREET_CAP:
        _step_out()
    v.stay = true
    v._route = []
    Rig.play(v._anim, "Death_A")
    if economy:
        economy.dead += 1
    feed.append(line)
    tag_feed("death")
    print("FEED ", line)
    var vid := v.get_instance_id()           # D8: never capture a node that may be freed first
    get_tree().create_timer(25.0).timeout.connect(func() -> void:
        var o := instance_from_id(vid)
        if o != null and is_instance_valid(o):
            (o as Node).queue_free())

func npc_name() -> String:
    return "%s %s" % [FIRST[randi() % FIRST.size()], LAST[randi() % LAST.size()]]

## ---- HD: trodden ground only where feet go. The whole town used to be one
## dark dirt disc, so every block read as a void with houses dropped on it.
## This mask (red = trodden) is painted from the streets and the house plots:
## the street verges and each house's own footprint and doorstep are dirt,
## the middle of every block is grass - kitchen gardens and greens.
## Mr E 16 Dec: the mask covered only the middle 400 m and was drawn BEFORE the valley was built, so the valley roads,
## steadings, mill, camps and the shadow quarter - everything past 200 m - stood in unmasked grass. It now spans 720 m,
## paints the valley's sites, and is drawn again once the valley stands (_refresh_grass_mask).
const MASK_HALF := 360.0
const MASK_N := 720
const SITE_BARE := {"steading": 14.0, "camp": 12.0, "bandit": 13.0, "mill": 9.0, "guild": 22.0, "ruin": 13.0, "ore": 11.0, "ford": 8.0}
var _ground_mat: ShaderMaterial = null

func _refresh_grass_mask() -> void:
    var tex := _town_mask()
    if _ground_mat != null:
        _ground_mat.set_shader_parameter("town_mask", tex)
    var tg := get_node_or_null("ToonGrass")
    if tg != null and tg.get("material") != null:
        (tg.get("material") as ShaderMaterial).set_shader_parameter("town_mask", tex)
func _town_mask() -> ImageTexture:
    var img := Image.create(MASK_N, MASK_N, false, Image.FORMAT_L8)
    img.fill(Color(0, 0, 0))
    var px := float(MASK_N) / (MASK_HALF * 2.0)
    var paint := func(cx: float, cz: float, rad: float, d: Callable) -> void:
        var i0 := clampi(int((cx - rad + MASK_HALF) * px), 0, MASK_N - 1)
        var i1 := clampi(int((cx + rad + MASK_HALF) * px), 0, MASK_N - 1)
        var j0 := clampi(int((cz - rad + MASK_HALF) * px), 0, MASK_N - 1)
        var j1 := clampi(int((cz + rad + MASK_HALF) * px), 0, MASK_N - 1)
        for j in range(j0, j1 + 1):
            for i in range(i0, i1 + 1):
                var w := Vector3((float(i) + 0.5) / px - MASK_HALF, 0, (float(j) + 0.5) / px - MASK_HALF)
                var v: float = d.call(w)
                if v > img.get_pixel(i, j).r:
                    img.set_pixel(i, j, Color(v, v, v))
    for sg in _road_segs:
        var a: Vector3 = sg[0]
        var b2: Vector3 = sg[1]
        var hw: float = float(sg[2])
        var fall := 4.5
        paint.call((a.x + b2.x) * 0.5, (a.z + b2.z) * 0.5, a.distance_to(b2) * 0.5 + hw + fall,
            func(w: Vector3) -> float:
                return 1.0 - clampf((_seg_dist(w, a, b2) - hw) / fall, 0.0, 1.0))
    for plot in plots:
        var r: Array = _rect(plot)
        var c: Vector2 = r[0]
        var ax: Vector2 = r[1]
        var az: Vector2 = r[2]
        var he: Vector2 = r[3]
        paint.call(c.x, c.y, he.length() + 3.0,
            func(w: Vector3) -> float:
                var d := Vector2(w.x, w.z) - c
                var ox := maxf(absf(d.dot(ax)) - he.x, 0.0)
                var oz := maxf(absf(d.dot(az)) - he.y, 0.0)
                return 1.0 - clampf(Vector2(ox, oz).length() / 2.5, 0.0, 1.0))
    # the big cobbled square: its stones were far wider than the old market circle and grass grew through them
    if _square_rect.size.x > 0.0:
        var sq := _square_rect
        var mid := sq.get_center()
        paint.call(mid.x, mid.y, sq.size.length() * 0.5 + 3.0,
            func(w: Vector3) -> float:
                var ox := maxf(maxf(sq.position.x - w.x, w.x - sq.end.x), 0.0)
                var oz := maxf(maxf(sq.position.y - w.z, w.z - sq.end.y), 0.0)
                return 1.0 - clampf((Vector2(ox, oz).length() - 0.5) / 2.0, 0.0, 1.0))
    for kind in _shop_frame:
        if not (_shop_frame[kind] is Array) or not ((_shop_frame[kind] as Array)[0] is Vector3):
            continue
        var yard: Vector3 = (_shop_frame[kind] as Array)[0]
        paint.call(yard.x, yard.z, 8.0,
            func(w: Vector3) -> float:
                return 1.0 - clampf((Vector2(w.x - yard.x, w.z - yard.z).length() - 5.5) / 2.0, 0.0, 1.0))
    if _market_pos != Vector3.ZERO:
        paint.call(_market_pos.x, _market_pos.z, 26.0,
            func(w: Vector3) -> float:
                return 1.0 - clampf((Vector2(w.x - _market_pos.x, w.z - _market_pos.z).length() - 20.0) / 5.0, 0.0, 1.0))
    # the valley's built places stand on trodden ground, not in the meadow
    if valley != null:
        for nm in (valley.sites as Dictionary):
            var sd: Dictionary = (valley.sites as Dictionary)[nm]
            var br: float = float(SITE_BARE.get(String(sd.get("kind", "")), 0.0))
            if br <= 0.0:
                continue
            var sp: Vector3 = sd["pos"]
            paint.call(sp.x, sp.z, br + 5.0,
                func(w: Vector3) -> float:
                    return 1.0 - clampf((Vector2(w.x - sp.x, w.z - sp.z).length() - br) / 4.0, 0.0, 1.0))
    return ImageTexture.create_from_image(img)

## ---- HD: lived-in doorways (Fantasy Props MegaKit). A lantern on the wall
## beside every street door, and most houses keep something by the step - a
## barrel, a bucket, a crate of apples, a bench to sit on of an evening. All
## of it is solid: the navmesh walks people round it.
const DOOR_BITS := ["Barrel", "Bucket_Wooden_1", "FarmCrate_Apple", "FarmCrate_Carrot",
    "Crate_Wooden", "Bench", "Pot_1", "Barrel_Apples", "Bucket_Metal", "FarmCrate_Empty"]
var _doors_dressed := 0
func _dress_doors() -> void:
    for plot in plots:
        if plot.has("landmark") or plot.has("shop") or not plot.has("door"):
            continue
        var d: Vector3 = plot["door"]
        var f := _fwd(plot)
        var side := Vector3(f.z, 0.0, -f.x)
        var rng := RandomNumberGenerator.new()
        rng.seed = hash("door:%d:%d" % [int(d.x * 10.0), int(d.z * 10.0)])
        var hand := 1.0 if rng.randf() < 0.5 else -1.0
        var dress: Array = []
        # Mr E 14 Dec: lanterns floated ~1 m off the wall, faced INTO the house (the model's arm runs +z,
        # the old yaw added PI) and stayed on lots whose house is still unbuilt. Back plate 0.1 m off the
        # door wall, arm pointing out, and the plot remembers its dressing so growth can hide it with the house.
        var lan := _yard("Lantern_Wall", d, side, f, 1.15 * hand, -1.3, 0.0)
        if lan:
            lan.position.y += 0.85
            dress.append(lan)
            # the lamp itself: only this glows (lit at night by _town_lantern_state). The cage hangs at the end of the arm.
            var _fm := MeshInstance3D.new()
            var _fs := SphereMesh.new()
            _fs.radius = 0.1
            _fs.height = 0.2
            _fm.mesh = _fs
            var _fmat := StandardMaterial3D.new()
            _fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            _fmat.albedo_color = Color(1.0, 0.82, 0.45)
            _fmat.emission_enabled = true
            _fmat.emission = Color(1.0, 0.72, 0.3)
            _fmat.emission_energy_multiplier = 3.0
            _fm.material_override = _fmat
            _fm.name = "LampFlame"
            _fm.position = Vector3(0.0, 0.38, 1.1)
            _fm.visible = _lantern_state
            _fm.add_to_group("lamp_flame")
            lan.add_child(_fm)
        if rng.randf() < 0.75:
            var nm: String = DOOR_BITS[rng.randi() % DOOR_BITS.size()]
            var yo := 0.0 if nm == "Bench" else rng.randf_range(-0.6, 0.6)
            var bit := _yard(nm, d, side, f, -1.9 * hand, 0.15, yo + (PI * 0.5 if nm == "Bench" else 0.0))
            if bit:
                dress.append(bit)
        plot["dress"] = dress
        _doors_dressed += 1

## ---------------------------------------------------------------- SV-211-F: cheer visuals
## Mr E backlog-dec12-CHEER-VISUAL-FEEDBACK-ALL-TIERS.md: "People want to
## see what they're spending money on." Three progressive visual effects
## wired to the twitch_eventsub.gd tier handlers. All share the cheer
## banner slot so a bigger cheer landing over a smaller one extends/
## replaces rather than doubling.

## SV-211-F / shared cheer banner. Separate from the raid _summon_banner_layer
## so a raid-pending cheer doesn't collide with an active raid banner. Lazily
## created and reused; fade handled by an internal Tween.
var _cheer_banner_layer: CanvasLayer = null
var _cheer_banner_label: Label = null
var _cheer_banner_tween: Tween = null

func _cheer_banner(text: String, hold_s: float, fade_s: float) -> void:
    if _cheer_banner_layer == null:
        _cheer_banner_layer = CanvasLayer.new()
        _cheer_banner_layer.layer = 17
        add_child(_cheer_banner_layer)
    if _cheer_banner_label == null:
        _cheer_banner_label = Label.new()
        _cheer_banner_label.anchor_left = 0.5
        _cheer_banner_label.anchor_right = 0.5
        _cheer_banner_label.anchor_top = 0.0
        _cheer_banner_label.anchor_bottom = 0.0
        _cheer_banner_label.offset_top = 70
        _cheer_banner_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
        _cheer_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _cheer_banner_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
        _cheer_banner_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
        _cheer_banner_label.add_theme_constant_override("outline_size", 6)
        _cheer_banner_label.add_theme_font_size_override("font_size", 32)
        _cheer_banner_layer.add_child(_cheer_banner_label)
    _cheer_banner_label.text = text
    _cheer_banner_label.modulate.a = 1.0
    _cheer_banner_label.visible = true
    if _cheer_banner_tween != null and _cheer_banner_tween.is_valid():
        _cheer_banner_tween.kill()
    _cheer_banner_tween = create_tween()
    _cheer_banner_tween.tween_interval(hold_s)
    _cheer_banner_tween.tween_property(_cheer_banner_label, "modulate:a", 0.0, fade_s)
    _cheer_banner_tween.tween_callback(func() -> void:
        if is_instance_valid(_cheer_banner_label):
            _cheer_banner_label.visible = false)

## SV-211-F tier 1 (< 500 bits): well glow + sparkle particles + coin ding.
## kind: "well" | "shop" | ""  (shop variant parents the sparkle to the smith
## plot instead of the well, since "Blessed Supplies" is the shop tier).
func _cheer_sparkle_t1(buyer: String, kind: String = "well") -> void:
    var at: Vector3 = _well_at if (_well_at != Vector3.ZERO and kind != "shop") else _market_pos
    if kind == "shop" and _smithy_pos != Vector3.ZERO:
        at = _smithy_pos
    var p := CPUParticles3D.new()
    p.mesh = _spark_mesh()
    p.emitting = true
    p.one_shot = true
    p.lifetime = 1.4
    p.amount = 24
    p.explosiveness = 0.4
    p.direction = Vector3.UP
    p.initial_velocity_min = 2.2
    p.initial_velocity_max = 4.2
    p.gravity = Vector3(0.0, -1.5, 0.0)
    p.color = Color(1.0, 0.85, 0.30)
    p.scale_amount_min = 0.14
    p.scale_amount_max = 0.24
    p.position = at + Vector3(0.0, 1.2, 0.0)
    add_child(p)
    var pid := p.get_instance_id()
    get_tree().create_timer(3.0).timeout.connect(func() -> void:
        var o := instance_from_id(pid)
        if o != null and is_instance_valid(o):
            (o as Node).queue_free())
    # coin ding SFX if AudioBank is available
    if _has_audio_bank():
        var _coin := "res://assets/audio/sfx/events/coin_ding_1.wav"
        if ResourceLoader.exists(_coin):
            var a := AudioStreamPlayer3D.new()
            a.stream = load(_coin)
            a.position = at + Vector3(0.0, 1.5, 0.0)
            a.volume_db = -4.0
            add_child(a)
            a.play()
            var aid := a.get_instance_id()
            get_tree().create_timer(3.0).timeout.connect(func() -> void:
                var oa := instance_from_id(aid)
                if oa != null and is_instance_valid(oa):
                    (oa as Node).queue_free())
    print("[CHEER-T1] sparkle buyer=", buyer, " kind=", kind, " at=", at)

## SV-211-F tier 2 (500-4999 bits): gold coin shower + smith emission boost
## + banner. Shower = denser CPUParticles3D over the market square 3 s,
## smith boost = 1.5x emission on the smithy mesh for 10 s, banner extends
## the shared cheer slot.
func _cheer_shower_t2(buyer: String) -> void:
    var at: Vector3 = _market_pos if _market_pos != Vector3.ZERO else Vector3.ZERO
    var p := CPUParticles3D.new()
    p.mesh = _spark_mesh()
    p.emitting = true
    p.one_shot = true
    p.lifetime = 2.5
    p.amount = 80
    p.explosiveness = 0.2
    p.direction = Vector3(0.0, 1.0, 0.0)
    p.initial_velocity_min = 1.5
    p.initial_velocity_max = 3.5
    p.gravity = Vector3(0.0, -4.0, 0.0)
    p.spread = 25.0
    p.color = Color(1.0, 0.82, 0.25)
    p.scale_amount_min = 0.15
    p.scale_amount_max = 0.28
    p.position = at + Vector3(0.0, 10.0, 0.0)   # rain from above the square
    add_child(p)
    var pid := p.get_instance_id()
    get_tree().create_timer(5.0).timeout.connect(func() -> void:
        var o := instance_from_id(pid)
        if o != null and is_instance_valid(o):
            (o as Node).queue_free())
    _cheer_smith_boost(10.0)
    _cheer_banner("@%s   FORTUNE SMILES ON BELLMIRE" % (buyer if buyer != "" else "someone"), 2.5, 1.5)
    # arcade fanfare on start
    if _has_audio_bank():
        var _fnf := "res://assets/audio/sfx/events/arcade_fanfare_1.wav"
        if ResourceLoader.exists(_fnf):
            var a := AudioStreamPlayer.new()
            a.stream = load(_fnf)
            a.volume_db = -5.0
            add_child(a)
            a.play()
            var aid := a.get_instance_id()
            get_tree().create_timer(5.0).timeout.connect(func() -> void:
                var oa := instance_from_id(aid)
                if oa != null and is_instance_valid(oa):
                    (oa as Node).queue_free())
    print("[CHEER-T2] shower buyer=", buyer, " at=", at)

## SV-211-F tier 3 (500-999 bits = Festival of Plenty + caravan): larger
## shower 5 s + smith boost 20 s + banner 5 s hold / 10 s total + caravan
## cargo (the wagon cargo attach is handled by §E's _spawn_raw patch).
func _cheer_fortune_t3(buyer: String) -> void:
    var at: Vector3 = _market_pos if _market_pos != Vector3.ZERO else Vector3.ZERO
    var p := CPUParticles3D.new()
    p.mesh = _spark_mesh()
    p.emitting = true
    p.one_shot = true
    p.lifetime = 3.0
    p.amount = 160
    p.explosiveness = 0.2
    p.direction = Vector3(0.0, 1.0, 0.0)
    p.initial_velocity_min = 1.5
    p.initial_velocity_max = 4.0
    p.gravity = Vector3(0.0, -4.0, 0.0)
    p.spread = 32.0
    p.color = Color(1.0, 0.86, 0.30)
    p.scale_amount_min = 0.18
    p.scale_amount_max = 0.34
    p.position = at + Vector3(0.0, 12.0, 0.0)
    add_child(p)
    var pid := p.get_instance_id()
    get_tree().create_timer(7.0).timeout.connect(func() -> void:
        var o := instance_from_id(pid)
        if o != null and is_instance_valid(o):
            (o as Node).queue_free())
    _cheer_smith_boost(20.0)
    _screen_shockwave()
    _cheer_banner("@%s   A FESTIVAL OF PLENTY" % (buyer if buyer != "" else "someone"), 5.0, 2.0)
    if _has_audio_bank():
        var _fnf := "res://assets/audio/sfx/events/arcade_fanfare_2.wav"
        if ResourceLoader.exists(_fnf):
            var a := AudioStreamPlayer.new()
            a.stream = load(_fnf)
            a.volume_db = -4.0
            add_child(a)
            a.play()
            var aid := a.get_instance_id()
            get_tree().create_timer(7.0).timeout.connect(func() -> void:
                var oa := instance_from_id(aid)
                if oa != null and is_instance_valid(oa):
                    (oa as Node).queue_free())
    # SV-211-F hands the cargo-attach to §E's _spawn_wagon_with_cargo, which
    # also runs on every ordinary trade / supply wagon. The t3 helper just
    # kicks a festival caravan if the economy helper exists. Non-fatal.
    print("[CHEER-T3] fortune buyer=", buyer, " at=", at, " (festival caravan + cargo on next wagon)")

## SV-211-F support: boost every smithy mesh's emission for seconds s. If
## the smithy node isn't present yet (town still loading), no-op.
func _cheer_smith_boost(s: float) -> void:
    # SV-214-A: HARD CRASH FIX. Previous SV-212-F code used .modulate on
    # MeshInstance3D which is a CanvasItem (2D) property and throws at
    # runtime ("Invalid access to property or key 'modulate' on a base
    # object of type 'MeshInstance3D'"). Entire boot died inside
    # _festival_pass -> start_festival -> _festival_dress_upgrade here.
    # Replace with material_override duplication + emission boost; cache
    # the ORIGINAL material_override per instance id so reset restores.
    if _smithy_pos == Vector3.ZERO:
        return
    var hits: Array = []
    for child in get_children():
        if child is MeshInstance3D and (child as Node3D).global_position.distance_to(_smithy_pos) < 12.0:
            hits.append(child)
    for mi in hits:
        var m3: MeshInstance3D = mi as MeshInstance3D
        if m3 == null:
            continue
        # Cache the original material_override (or null, as null) so reset
        # restores exactly what was there.
        if not m3.has_meta("cheer_orig_mat_sv"):
            m3.set_meta("cheer_orig_mat_sv", m3.material_override)
        # Build a hot-forge material: orange emission + brighter albedo.
        var hot := StandardMaterial3D.new()
        hot.albedo_color = Color(1.0, 0.82, 0.55)
        hot.emission_enabled = true
        hot.emission = Color(1.0, 0.55, 0.20)
        hot.emission_energy_multiplier = 2.2
        hot.roughness = 0.4
        m3.material_override = hot
    get_tree().create_timer(s).timeout.connect(func() -> void:
        for mi2 in hits:
            if is_instance_valid(mi2) and mi2.has_meta("cheer_orig_mat_sv"):
                (mi2 as MeshInstance3D).material_override = mi2.get_meta("cheer_orig_mat_sv")
                mi2.remove_meta("cheer_orig_mat_sv"))

## SV-211-F: AudioBank autoload availability check. Headless/test boots
## may not have the singleton; a plain ResourceLoader.exists guard inside
## each helper handles missing wav files.
func _has_audio_bank() -> bool:
    return Engine.has_singleton("AudioBank") or ClassDB.class_exists("AudioBank")

## ---------------------------------------------------------------- SV-211-E: wagon cargo
## backlog-dec12-WAGONS-CARAVANS-EMPTY-NO-GOODS.md: wagons spawn with empty
## bed. Trade settles mechanically but nothing is in the wagon on screen.
## _attach_wagon_cargo(wagon, "supply" | "trade" | "festival" | "gold" |
## "empty") adds child MeshInstance3Ds matching the purpose.

const WAGON_CARGO_PROPS := {
    "supply":   ["Crate_Wooden", "Crate_Wooden", "Barrel"],
    "trade":    ["Chest_Wood", "Crate_Wooden", "Barrel_Apples"],
    "festival": ["FarmCrate_Apple", "FarmCrate_Carrot", "Barrel"],
    "gold":     ["Chest_Wood"],
    "empty":    [],
}

func _attach_wagon_cargo(w: Node3D, purpose: String = "supply") -> void:
    if w == null or not is_instance_valid(w):
        return
    if purpose == "empty":
        return
    var items: Array = WAGON_CARGO_PROPS.get(purpose, WAGON_CARGO_PROPS["supply"])
    if items.is_empty():
        return
    # Local offsets inside the wagon bed. Prop_Wagon faces +Z; cargo sits
    # slightly above the bed floor (y ~ 0.45) and spreads along the bed.
    # FX-13/FX-10 A: Prop_Wagon mesh spans z -3.15..+0.87 (shafts at +z, in the hauler's hands);
    # the bed's middle is z ~ -1.6, floor y ~ 0.7 (Townsfolk.CART_BODY). The old slots (z +0.2..+0.5)
    # sat AT THE SHAFTS beside the hauler, so cargo looked strapped to the Caravan Master's back.
    var slots := [
        Vector3(-0.4, 0.75, -1.2),
        Vector3(0.4, 0.75, -1.9),
        Vector3(0.0, 0.75, -2.5),
        Vector3(-0.2, 1.1, -1.6),
    ]
    var attached := 0
    for i in range(items.size()):
        var nm: String = String(items[i])
        var path := "res://assets/props/" + nm + ".gltf"
        if not ResourceLoader.exists(path):
            # Fallback: a colored cube so the wagon is NEVER visually empty
            # even if the referenced prop is missing.
            var cube := MeshInstance3D.new()
            var bm := BoxMesh.new()
            bm.size = Vector3(0.45, 0.45, 0.45)
            cube.mesh = bm
            var mat := StandardMaterial3D.new()
            if purpose == "gold":
                mat.albedo_color = Color(0.95, 0.78, 0.25)
                mat.emission_enabled = true
                mat.emission = Color(1.0, 0.72, 0.18)
                mat.emission_energy_multiplier = 0.4
            elif purpose == "festival":
                mat.albedo_color = Color(0.88, 0.32, 0.22)
            else:
                mat.albedo_color = Color(0.56, 0.38, 0.18)   # brown crate
            cube.material_override = mat
            cube.position = slots[i % slots.size()]
            w.add_child(cube)
            attached += 1
            continue
        if not _scene.has(path):
            _scene[path] = load(path)
        var n: Node3D = _scene[path].instantiate()
        n.position = slots[i % slots.size()]
        n.scale = Vector3.ONE * 0.55
        n.rotation.y = randf() * TAU
        w.add_child(n)
        attached += 1
    # Gold-purpose chests get an emissive glow via a small point light.
    if purpose == "gold" and attached > 0:
        var gl := OmniLight3D.new()
        gl.light_color = Color(1.0, 0.85, 0.30)
        gl.light_energy = 1.2
        gl.omni_range = 2.5
        gl.position = Vector3(0.0, 0.8, 0.0)
        w.add_child(gl)
    print("[WAGON-CARGO] attached ", attached, " items (", purpose, ") to wagon@", w.global_position.snapped(Vector3(0.1, 0.1, 0.1)), " ", w.get_class())

## SV-211-E wrapper: spawn a wagon AND attach cargo in one call. Preserves
## the _spawn_raw return value so existing callsites can be swapped by
## wrapping the arg list.
func _spawn_wagon_cargo(pos: Vector3, yaw: float, sc: float, purpose: String = "supply", solid := true) -> Node3D:
    var w := _spawn_raw(MKPROPS, "Prop_Wagon", pos, yaw, sc, solid)
    if w == null:
        return null
    _attach_wagon_cargo(w, purpose)
    return w

## ---------------------------------------------------------------- SV-212-C: Twitch banners
## Mr E backlog: follow / sub / gift / incoming raid events fired but the
## only feedback was chat text. Shared banner slot (separate from the raid
## summon banner and the cheer banner) so these three can run in parallel.
var _twitch_banner_layer: CanvasLayer = null
var _twitch_banner_label: Label = null
var _twitch_banner_tween: Tween = null

func _set_twitch_banner(text: String, kind: String = "follow", duration: float = 3.0) -> void:
    if _twitch_banner_layer == null:
        _twitch_banner_layer = CanvasLayer.new()
        _twitch_banner_layer.layer = 16
        add_child(_twitch_banner_layer)
    if _twitch_banner_label == null:
        _twitch_banner_label = Label.new()
        _twitch_banner_label.anchor_left = 0.5
        _twitch_banner_label.anchor_right = 0.5
        _twitch_banner_label.anchor_top = 0.0
        _twitch_banner_label.anchor_bottom = 0.0
        _twitch_banner_label.offset_top = 120
        _twitch_banner_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
        _twitch_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _twitch_banner_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
        _twitch_banner_label.add_theme_constant_override("outline_size", 6)
        _twitch_banner_label.add_theme_font_size_override("font_size", 28)
        _twitch_banner_layer.add_child(_twitch_banner_label)
    # Colour per kind for a quick visual tell.
    var col := Color(0.70, 0.90, 1.0)
    match kind:
        "follow":           col = Color(0.78, 0.92, 1.0)      # pale blue
        "subscribe":        col = Color(0.95, 0.85, 0.35)     # Twitch purple→gold
        "gift_sub":         col = Color(1.0, 0.72, 0.85)      # pink
        "incoming_raid":    col = Color(1.0, 0.58, 0.32)      # orange
    _twitch_banner_label.add_theme_color_override("font_color", col)
    _twitch_banner_label.text = text
    _twitch_banner_label.modulate.a = 1.0
    _twitch_banner_label.visible = true
    if _twitch_banner_tween != null and _twitch_banner_tween.is_valid():
        _twitch_banner_tween.kill()
    _twitch_banner_tween = create_tween()
    _twitch_banner_tween.tween_interval(duration)
    _twitch_banner_tween.tween_property(_twitch_banner_label, "modulate:a", 0.0, 1.2)
    _twitch_banner_tween.tween_callback(func() -> void:
        if is_instance_valid(_twitch_banner_label):
            _twitch_banner_label.visible = false)
    print("[TWITCH-BANNER] kind=", kind, " dur=", duration, " text=\"", text, "\"")

## ---------------------------------------------------------------- SV-212-B: non-Jestiny raid dressing
## Normal bandit raids fired with chat text only - viewers couldn't see "a
## raid is happening". This is a LIGHTER version of the raid ambience +
## banner that Jestiny uses (no fog, sky tint only). Called from
## raids.gd.raid() when source != "bits_summon".
func _nonjestiny_raid_start(source: String) -> void:
    # Reuse the sky-tint side of _set_raid_ambience if present. We don't
    # want the full Jestiny fog shift here, so call it but then back off
    # the fog param by overriding env.fog_density below.
    if has_method("_set_raid_ambience"):
        call("_set_raid_ambience", true)
    var where := "west road" if source != "scar" else "scar mouth"
    _set_twitch_banner("RAIDERS ON THE %s" % where.to_upper(), "incoming_raid", 6.0)
    print("[RAID-AMBIENCE] non-jestiny raid start source=", source)

func _nonjestiny_raid_end(victory: bool) -> void:
    if has_method("_set_raid_ambience"):
        call("_set_raid_ambience", false)
    # SV-213-B / SV-213-C: branch on victory / defeat. SV-212 just set the
    # twitch banner; now we add fireworks + fanfare on victory, smoke +
    # panic + red banner on defeat.
    if victory:
        _raid_victory_dress()
    else:
        _raid_defeat_dress()
    print("[RAID-AMBIENCE] non-jestiny raid end victory=", victory)

## SV-213-B: non-Jestiny raid victory. "BELLMIRE STANDS" banner 6 s hold +
## 2 s fade, three firework CPUParticles bursts spaced 3 s, arcade fanfare.
func _raid_victory_dress() -> void:
    _cheer_banner("BELLMIRE STANDS", 6.0, 2.0)
    _festival_fireworks(3)
    if _has_audio_bank():
        var _fnf := "res://assets/audio/sfx/events/arcade_fanfare_1.wav"
        if ResourceLoader.exists(_fnf):
            var a := AudioStreamPlayer.new()
            a.stream = load(_fnf)
            a.volume_db = -4.0
            add_child(a)
            a.play()
            var aid := a.get_instance_id()
            get_tree().create_timer(6.0).timeout.connect(func() -> void:
                var oa := instance_from_id(aid)
                if oa != null and is_instance_valid(oa):
                    (oa as Node).queue_free())
    print("[RAID-VICTORY] banner + fireworks + fanfare")

## SV-213-C: non-Jestiny raid defeat / wipe. "BELLMIRE FALLS" red banner
## 8 s hold, panic state for townsfolk, smoke CPUParticles3D at 3-5 plot
## centres, low rumble sfx reused from SV-199 weather audio. Economy
## damage is unchanged - only the visual layer is new.
func _raid_defeat_dress() -> void:
    _set_twitch_banner("BELLMIRE FALLS", "incoming_raid", 8.0)
    if has_method("_raid_panic"):
        call("_raid_panic", true)
    _raid_defeat_smoke(4)
    if _has_audio_bank():
        var _rum := "res://assets/audio/ambient/weather_thunder_crack.wav"
        if ResourceLoader.exists(_rum):
            var a := AudioStreamPlayer.new()
            a.stream = load(_rum)
            a.volume_db = -2.0
            add_child(a)
            a.play()
            var aid := a.get_instance_id()
            get_tree().create_timer(5.0).timeout.connect(func() -> void:
                var oa := instance_from_id(aid)
                if oa != null and is_instance_valid(oa):
                    (oa as Node).queue_free())
    print("[RAID-DEFEAT] banner + panic + smoke + rumble")

func _raid_defeat_smoke(count: int) -> void:
    if _market_pos == Vector3.ZERO:
        return
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    var fired := 0
    for i in range(count):
        var offx := rng.randf_range(-24.0, 24.0)
        var offz := rng.randf_range(-24.0, 24.0)
        var at := _market_pos + Vector3(offx, 0.0, offz)
        at.y = float(height_at(at.x, at.z))
        var p := CPUParticles3D.new()
        p.mesh = _spark_mesh()
        p.emitting = true
        p.one_shot = false
        p.lifetime = 3.0
        p.amount = 32
        p.direction = Vector3.UP
        p.initial_velocity_min = 1.0
        p.initial_velocity_max = 2.6
        p.gravity = Vector3(0.0, 0.4, 0.0)
        p.spread = 25.0
        p.color = Color(0.22, 0.18, 0.15, 0.78)
        p.scale_amount_min = 0.9
        p.scale_amount_max = 1.6
        p.position = at + Vector3(0.0, 1.0, 0.0)
        add_child(p)
        fired += 1
        var pid := p.get_instance_id()
        get_tree().create_timer(32.0).timeout.connect(func() -> void:
            var o := instance_from_id(pid)
            if o != null and is_instance_valid(o):
                (o as Node).queue_free())
    print("[RAID-DEFEAT] smoke bursts fired=", fired)

## ---------------------------------------------------------------- SV-212-D: night street lanterns
## Chronicle lines claim "Dusk. The lanterns are being lit." but building
## lanterns had no night-emission toggle. This walks every MeshInstance3D
## whose name contains "Lantern" or "lantern" and pulses its emission on
## at dusk, off at dawn. Called by daylight.gd when nightness crosses 0.5.
var _lantern_state := false
var _lantern_hits: Array = []

func _collect_lanterns() -> void:
    _lantern_hits.clear()
    var st: Array = [self]
    while not st.is_empty():
        var n: Node = st.pop_back()
        if n is MeshInstance3D:
            var nm := String(n.name)
            # Mr E: the wall lantern is ONE metal mesh (bracket, chain and cage) - lighting its material lit all of it;
            # it gets a small flame inside the cage instead (_dress_doors)
            if (nm.contains("Lantern") or nm.contains("lantern")) and not nm.begins_with("Lantern_Wall"):
                _lantern_hits.append(n)
        for c in n.get_children():
            st.append(c)

func _town_lantern_state(is_night: bool) -> void:
    if is_night == _lantern_state:
        return
    _lantern_state = is_night
    if _lantern_hits.is_empty():
        _collect_lanterns()
    var _applied := 0
    for mi in _lantern_hits:
        if not is_instance_valid(mi):
            continue
        var m: Material = (mi as MeshInstance3D).material_override
        if m == null:
            if (mi as MeshInstance3D).mesh and (mi as MeshInstance3D).mesh.get_surface_count() > 0:
                m = (mi as MeshInstance3D).get_active_material(0)
        if m is StandardMaterial3D:
            var sm := m as StandardMaterial3D
            if is_night:
                sm.emission_enabled = true
                sm.emission = Color(1.0, 0.82, 0.45)
                sm.emission_energy_multiplier = 2.0
            else:
                sm.emission_energy_multiplier = 0.0
            _applied += 1
    for _fl in get_tree().get_nodes_in_group("lamp_flame"):
        (_fl as Node3D).visible = is_night
    print("[LANTERN-NIGHT] night=", is_night, " lanterns=", _lantern_hits.size(), " applied=", _applied)

## ---------------------------------------------------------------- SV-212-E: promotion burst
## Hero rank-up had no visual - only level_up sfx. Add gold burst + scale
## pulse + floating "RANK UP" text. Called from roster.gd when rank_now
## differs from rank_was.
func _promotion_burst(hero: Node3D, text: String = "RANK UP") -> void:
    if hero == null or not is_instance_valid(hero):
        return
    var at: Vector3 = hero.global_position + Vector3(0, 1.8, 0)
    # Gold burst
    var p := CPUParticles3D.new()
    p.mesh = _spark_mesh()
    p.emitting = true
    p.one_shot = true
    p.lifetime = 1.0
    p.explosiveness = 0.7
    p.amount = 50
    p.direction = Vector3.UP
    p.spread = 35.0
    p.initial_velocity_min = 2.2
    p.initial_velocity_max = 4.5
    p.gravity = Vector3(0.0, -4.0, 0.0)
    p.color = Color(1.0, 0.86, 0.32)
    p.scale_amount_min = 0.14
    p.scale_amount_max = 0.26
    p.position = at
    add_child(p)
    var pid := p.get_instance_id()
    get_tree().create_timer(2.5).timeout.connect(func() -> void:
        var o := instance_from_id(pid)
        if o != null and is_instance_valid(o):
            (o as Node).queue_free())
    # Scale pulse on the hero body
    var orig_scale: Vector3 = hero.scale
    var tw := hero.create_tween()
    tw.tween_property(hero, "scale", orig_scale * 1.2, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_property(hero, "scale", orig_scale, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
    # Floating label
    var lb := Label3D.new()
    lb.text = text
    lb.font_size = 96
    lb.pixel_size = 0.01
    lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    lb.no_depth_test = true
    lb.outline_size = 24
    lb.outline_modulate = Color(0.0, 0.0, 0.0, 0.95)
    lb.modulate = Color(1.0, 0.86, 0.35)
    lb.top_level = true
    add_child(lb)
    lb.global_position = at + Vector3(0, 0.6, 0)
    var tw2 := lb.create_tween()
    tw2.set_parallel(true)
    tw2.tween_property(lb, "global_position", lb.global_position + Vector3(0, 1.8, 0), 2.0).set_ease(Tween.EASE_OUT)
    tw2.tween_property(lb, "modulate:a", 0.0, 2.0).set_delay(0.6)
    tw2.chain().tween_callback(lb.queue_free)
    print("[PROMOTION-BURST] text=\"", text, "\" at=", at)

## ---------------------------------------------------------------- SV-212-A: festival upgrade
## Mr E on SV-200 live: "The festival doesn't really seem like a festival. At all."
## Adds the visible side of a festival on top of _dress_festival's pennons:
##   * fireworks CPUParticles3D bursts above town
##   * confetti CPUParticles3D across town centre
##   * banner "FESTIVAL IN BELLMIRE - @<buyer>" (when paid)
##   * forge white-hot emission boost (reuses _cheer_smith_boost helper)
##   * music swap via Music autoload if present
##   * arcade fanfare on start
## Called from start_festival when festival turns on.

## 18 Dec: CPUParticles3D draws nothing without a mesh - every firework, coin shower and sparkle had been invisible
var _spark: SphereMesh = null
func _spark_mesh() -> SphereMesh:
    if _spark == null:
        _spark = SphereMesh.new()
        _spark.radius = 0.5
        _spark.height = 1.0
        _spark.radial_segments = 6
        _spark.rings = 3
        var m := StandardMaterial3D.new()
        m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        m.vertex_color_use_as_albedo = true
        _spark.material = m
    return _spark

func _festival_fireworks(cycles: int = 4) -> void:
    if _market_pos == Vector3.ZERO:
        return
    var base := _market_pos
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    var _fw_cols: Array[Color] = [
        Color(1.0, 0.82, 0.25),
        Color(1.0, 0.45, 0.25),
        Color(0.95, 0.30, 0.85),
        Color(0.35, 0.82, 1.0),
        Color(0.55, 1.0, 0.45),
    ]
    for i in range(cycles):
        # Stagger each burst by i * 3s via a timer
        var delay := float(i) * 3.0
        var offx := rng.randf_range(-10.0, 10.0)
        var offz := rng.randf_range(-10.0, 10.0)
        var col: Color = _fw_cols[i % _fw_cols.size()]
        get_tree().create_timer(delay).timeout.connect(func() -> void:
            var fw := CPUParticles3D.new()
            fw.mesh = _spark_mesh()
            fw.emitting = true
            fw.one_shot = true
            fw.lifetime = 1.2
            fw.explosiveness = 0.95
            fw.amount = 80
            fw.direction = Vector3.ZERO
            fw.spread = 180.0
            fw.initial_velocity_min = 4.0
            fw.initial_velocity_max = 8.0
            fw.gravity = Vector3(0.0, -6.0, 0.0)
            fw.color = col
            fw.scale_amount_min = 0.35        # read from the far panes
            fw.scale_amount_max = 0.70
            fw.lifetime = 1.8
            fw.position = base + Vector3(offx, 14.0, offz)
            add_child(fw)
            var fid := fw.get_instance_id()
            get_tree().create_timer(2.8).timeout.connect(func() -> void:
                var o := instance_from_id(fid)
                if o != null and is_instance_valid(o):
                    (o as Node).queue_free())
            print("[FESTIVAL-UPGRADE] firework i=", i, " col=", col, " at=", base + Vector3(offx, 14.0, offz)))

func _festival_confetti(duration: float = 30.0) -> void:
    if _market_pos == Vector3.ZERO:
        return
    var p := CPUParticles3D.new()
    p.mesh = _spark_mesh()
    p.emitting = true
    p.one_shot = false
    p.lifetime = 3.0
    p.amount = 120
    p.direction = Vector3(0.0, -1.0, 0.0)
    p.initial_velocity_min = 0.8
    p.initial_velocity_max = 2.0
    p.gravity = Vector3(0.0, -1.2, 0.0)
    p.spread = 25.0
    p.color = Color(1.0, 0.72, 0.85)      # pink confetti; per-particle color varies via randomness
    p.scale_amount_min = 0.08
    p.scale_amount_max = 0.18
    p.position = _market_pos + Vector3(0.0, 14.0, 0.0)
    add_child(p)
    var pid := p.get_instance_id()
    get_tree().create_timer(duration + 2.0).timeout.connect(func() -> void:
        var o := instance_from_id(pid)
        if o != null and is_instance_valid(o):
            (o as Node).queue_free())
    print("[FESTIVAL-UPGRADE] confetti dur=", duration)

## SV-212-A festival upgrade entry point. Call once at festival start.
func _festival_dress_upgrade(big: bool, buyer: String) -> void:
    print("[FESTIVAL-UPGRADE] start big=", big, " buyer=", buyer)
    _festival_fireworks(5 if big else 3)
    _festival_confetti(30.0 if big else 18.0)
    if big and buyer != "":
        _cheer_banner("FESTIVAL IN BELLMIRE - @%s" % buyer, 20.0, 2.0)
    elif big:
        _cheer_banner("FESTIVAL IN BELLMIRE", 18.0, 2.0)
    _cheer_smith_boost(60.0 if big else 30.0)
    # Fanfare SFX
    if _has_audio_bank():
        var _fnf := "res://assets/audio/sfx/events/arcade_fanfare_1.wav"
        if ResourceLoader.exists(_fnf):
            var a := AudioStreamPlayer.new()
            a.stream = load(_fnf)
            a.volume_db = -3.0
            add_child(a)
            a.play()
            var aid := a.get_instance_id()
            get_tree().create_timer(6.0).timeout.connect(func() -> void:
                var oa := instance_from_id(aid)
                if oa != null and is_instance_valid(oa):
                    (oa as Node).queue_free())
    # SV-213-E: swap the ambient music bed to the festival track for
    # festival duration (SV-212 §A carryover).
    _music_bed("res://assets/audio/music/music_victory.wav", 1.5)

## ---------------------------------------------------------------- SV-213-E: music bed
## SV-212 §A deferred this as "Music.bed autoload doesn't exist." Minimal
## crossfading music bed on a dedicated AudioStreamPlayer so festival /
## raid / town-day can swap tracks without clicking.

var _music_bed_player: AudioStreamPlayer = null
var _music_bed_prev: AudioStreamPlayer = null
var _music_bed_current_path := ""
var _music_bed_tween: Tween = null

func _music_bed(path: String, fade: float = 2.0) -> void:
    if soundtrack != null:
        return                  # the one music slot is soundtrack.gd's
    if path == _music_bed_current_path:
        return
    if not ResourceLoader.exists(path):
        print("[MUSIC-BED] missing file: ", path)
        return
    # Ensure the main player exists.
    if _music_bed_player == null:
        _music_bed_player = AudioStreamPlayer.new()
        _music_bed_player.name = "SV213_MusicBed"
        _music_bed_player.bus = "Master"
        _music_bed_player.volume_db = -8.0
        add_child(_music_bed_player)
    # Move current to _prev for the cross-fade.
    if _music_bed_current_path != "" and _music_bed_player.playing:
        if _music_bed_prev != null and is_instance_valid(_music_bed_prev):
            _music_bed_prev.queue_free()
        _music_bed_prev = _music_bed_player
        _music_bed_player = AudioStreamPlayer.new()
        _music_bed_player.name = "SV213_MusicBed"
        _music_bed_player.bus = "Master"
        _music_bed_player.volume_db = -36.0
        add_child(_music_bed_player)
    _music_bed_player.stream = load(path)
    _music_bed_player.play()
    _music_bed_current_path = path
    if _music_bed_tween != null and _music_bed_tween.is_valid():
        _music_bed_tween.kill()
    _music_bed_tween = create_tween()
    _music_bed_tween.set_parallel(true)
    _music_bed_tween.tween_property(_music_bed_player, "volume_db", -8.0, fade)
    if _music_bed_prev != null and is_instance_valid(_music_bed_prev):
        _music_bed_tween.tween_property(_music_bed_prev, "volume_db", -40.0, fade)
        var _pp := _music_bed_prev
        get_tree().create_timer(fade + 0.3).timeout.connect(func() -> void:
            if is_instance_valid(_pp):
                _pp.queue_free())
    print("[MUSIC-BED] swap to ", path, " fade=", fade)

func _music_bed_stop(fade: float = 2.0) -> void:
    if _music_bed_player == null or not _music_bed_player.playing:
        return
    _music_bed_current_path = ""
    if _music_bed_tween != null and _music_bed_tween.is_valid():
        _music_bed_tween.kill()
    _music_bed_tween = create_tween()
    _music_bed_tween.tween_property(_music_bed_player, "volume_db", -40.0, fade)
    var _pp := _music_bed_player
    get_tree().create_timer(fade + 0.3).timeout.connect(func() -> void:
        if is_instance_valid(_pp):
            _pp.stop())
    print("[MUSIC-BED] stop fade=", fade)

## ---------------------------------------------------------------- SV-213-A: weather visuals
## SV-199 shipped weather AUDIO but no visuals - rain audio plays without
## visible precipitation. _weather_state(kind, intensity) attaches / hides
## a rain or snow CPUParticles3D over the playable area, plus a thunder
## flash on "thunder" kind.

var _weather_particles: CPUParticles3D = null
var _weather_flash_light: OmniLight3D = null
var _weather_last_kind := "clear"

func _weather_state(kind: String, intensity: float = 0.6) -> void:
    if kind == _weather_last_kind:
        return
    _weather_last_kind = kind
    _settle(1.0 if kind == "snow" else 0.0, 1.0 if kind in ["rain", "thunder"] else 0.0)
    # Clear prior particles if any.
    if _weather_particles != null and is_instance_valid(_weather_particles):
        _weather_particles.queue_free()
        _weather_particles = null
    for _sc in get_children():
        if _sc is Spotlight:
            (_sc as Spotlight).set_pane_weather(kind, intensity)     # FX-18 H: rain in every pane
    if kind == "clear":
        print("[WEATHER] state=clear (cleared)")
        return
    var p := CPUParticles3D.new()
    p.mesh = _spark_mesh()
    p.emitting = true
    p.one_shot = false
    # Large box above the playable area; emit from a flat plane-ish box.
    var em_box := BoxMesh.new()
    em_box.size = Vector3(220.0, 0.5, 220.0)
    p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    p.emission_box_extents = Vector3(110.0, 0.25, 110.0)
    p.direction = Vector3(0.0, -1.0, 0.0)
    p.spread = 4.0
    p.amount = int(clamp(300.0 * intensity, 100.0, 600.0))
    p.lifetime = 2.6
    match kind:
        "rain":
            p.initial_velocity_min = 12.0
            p.initial_velocity_max = 16.0
            p.gravity = Vector3(0.0, -12.0, 0.0)
            p.scale_amount_min = 0.03
            p.scale_amount_max = 0.07
            p.color = Color(0.55, 0.70, 0.95, 0.72)
        "snow":
            p.initial_velocity_min = 1.2
            p.initial_velocity_max = 2.5
            p.gravity = Vector3(0.0, -0.9, 0.0)
            p.scale_amount_min = 0.14
            p.scale_amount_max = 0.24
            p.color = Color(0.98, 0.98, 1.0, 0.92)
            p.spread = 25.0
        "thunder":
            p.initial_velocity_min = 14.0
            p.initial_velocity_max = 18.0
            p.gravity = Vector3(0.0, -14.0, 0.0)
            p.scale_amount_min = 0.04
            p.scale_amount_max = 0.09
            p.color = Color(0.48, 0.60, 0.88, 0.80)
        _:
            p.initial_velocity_min = 4.0
            p.initial_velocity_max = 8.0
            p.gravity = Vector3(0.0, -8.0, 0.0)
            p.color = Color(0.70, 0.74, 0.82, 0.70)
    # Position over the market square + 40 m up.
    var anchor := _market_pos if _market_pos != Vector3.ZERO else Vector3.ZERO
    p.position = anchor + Vector3(0.0, 40.0, 0.0)
    # Mr E 16 Dec: no mesh, so nothing was ever drawn - snow and storm were invisible. ("rain" is left
    # as it is: daylight.gd already draws it.) Snow also died 30 m up; it now starts lower and lasts.
    if kind == "snow" or kind == "thunder":
        var mat := StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
        mat.billboard_keep_scale = true
        mat.vertex_color_use_as_albedo = true
        if kind == "snow":      # round soft flakes, not little squares
            var dot := GradientTexture2D.new()
            dot.fill = GradientTexture2D.FILL_RADIAL
            dot.fill_from = Vector2(0.5, 0.5)
            dot.fill_to = Vector2(0.5, 0.0)
            var g := Gradient.new()
            g.set_color(0, Color(1, 1, 1, 1))
            g.set_color(1, Color(1, 1, 1, 0))
            dot.gradient = g
            mat.albedo_texture = dot
        var q := QuadMesh.new()
        q.size = Vector2(1.0, 1.0) if kind == "snow" else Vector2(0.35, 9.0)
        q.material = mat
        p.mesh = q
        p.emission_box_extents = Vector3(60.0, 4.0, 60.0)
        p.position = anchor + Vector3(0.0, 14.0 if kind == "snow" else 24.0, 0.0)
        p.amount = 1600 if kind == "snow" else 900
        p.lifetime = 7.0 if kind == "snow" else 1.6
        p.preprocess = p.lifetime
    add_child(p)
    _weather_particles = p
    print("[WEATHER] state=", kind, " intensity=", intensity, " amount=", p.amount, " at=", anchor + Vector3(0, 40, 0))
    # Thunder flash: periodic light pulses while kind == "thunder".
    if kind == "thunder":
        _weather_schedule_flash()

## what the weather leaves behind: snow lies on ground and roofs, rain darkens and shines the cobbles
var _square_mat: StandardMaterial3D
var _square_was: Array = []
var _snow_now := 0.0
var _wet_now := 0.0
var _cobble_was: Array = []
var _settle_tw: Tween
func _settle(snow: float, wet: float) -> void:
    if _settle_tw != null and _settle_tw.is_valid():
        _settle_tw.kill()
    var from_s := _snow_now
    var from_w := _wet_now
    _settle_tw = create_tween()
    _settle_tw.tween_method(func(k: float) -> void:
        _lay(lerpf(from_s, snow, k), lerpf(from_w, wet, k)), 0.0, 1.0, 6.0)

func _lay(snow: float, wet: float) -> void:
    _snow_now = snow
    _wet_now = wet
    if _ground_mat != null:
        _ground_mat.set_shader_parameter("snow_cover", snow)
        _ground_mat.set_shader_parameter("rain_wet", wet)
    var cob = _mat.get("MI_Cobble")
    if cob is StandardMaterial3D:
        if _cobble_was.is_empty():
            _cobble_was = [(cob as StandardMaterial3D).albedo_color, (cob as StandardMaterial3D).roughness]
        var base: Color = _cobble_was[0]
        (cob as StandardMaterial3D).albedo_color = base.darkened(0.38 * wet).lerp(Color(1.55, 1.58, 1.66), snow * 0.8)
        (cob as StandardMaterial3D).roughness = lerpf(float(_cobble_was[1]), 0.18, wet)
    if _square_mat != null:       # the paved square has its own copy of the cobble
        if _square_was.is_empty():
            _square_was = [_square_mat.albedo_color, _square_mat.roughness]
        _square_mat.albedo_color = (_square_was[0] as Color).darkened(0.38 * wet).lerp(Color(1.55, 1.58, 1.66), snow * 0.8)
        _square_mat.roughness = lerpf(float(_square_was[1]), 0.18, wet)
    # the roofs: from their own tier colour toward white
    _roof_tier_applied = -1
    _apply_roof_tier()
    for r in _roof.values():
        var m := r as StandardMaterial3D
        if m != null:
            m.albedo_color = m.albedo_color.lerp(Color(1.35, 1.38, 1.45), snow * 0.85)
    if _thatch_mat != null:
        _thatch_mat.albedo_color = _thatch_mat.albedo_color.lerp(Color(1.35, 1.38, 1.45), snow * 0.85)

func _weather_schedule_flash() -> void:
    if _weather_last_kind != "thunder":
        return
    var delay := randf_range(6.0, 14.0)
    get_tree().create_timer(delay).timeout.connect(func() -> void:
        if _weather_last_kind != "thunder":
            return
        _weather_flash_now()
        _weather_schedule_flash())

func _weather_flash_now() -> void:
    if _weather_flash_light == null or not is_instance_valid(_weather_flash_light):
        _weather_flash_light = OmniLight3D.new()
        _weather_flash_light.name = "SV213_LightningFlash"
        _weather_flash_light.light_color = Color(0.95, 0.96, 1.0)
        _weather_flash_light.light_energy = 0.0
        _weather_flash_light.omni_range = 220.0
        _weather_flash_light.position = _market_pos + Vector3(0.0, 80.0, 0.0)
        add_child(_weather_flash_light)
    var fl := _weather_flash_light
    var tw := create_tween()
    tw.tween_property(fl, "light_energy", 5.0, 0.08)
    tw.tween_property(fl, "light_energy", 0.0, 0.22)
    # Thunder sfx
    if _has_audio_bank():
        var _th := "res://assets/audio/ambient/weather_thunder_crack.wav"
        if ResourceLoader.exists(_th):
            var a := AudioStreamPlayer.new()
            a.stream = load(_th)
            a.volume_db = -2.0
            add_child(a)
            a.play()
            var aid := a.get_instance_id()
            get_tree().create_timer(5.0).timeout.connect(func() -> void:
                var oa := instance_from_id(aid)
                if oa != null and is_instance_valid(oa):
                    (oa as Node).queue_free())
    print("[WEATHER] thunder flash")


func _errand_rival_poll(tries: int) -> void:
    # wait until an NPC holds a job, then have a real viewer accept that same job
    var held: Array = errand._npc.keys()
    if held.is_empty():
        if tries > 60:
            print("[SELFTEST] errand rival: no NPC job to take")
            return
        get_tree().create_timer(3.0, true, false, true).timeout.connect(func() -> void: _errand_rival_poll(tries + 1))
        return
    print("[SELFTEST] errand rival accept -> ", errand.accept("2002", String(held[0])))


## FX-22 verification: a real viewer hero joins the Dark Guild, takes a contract and claims it
func _selftest_shadow() -> void:
    get_tree().create_timer(6.0, true, false, true).timeout.connect(func() -> void:
        chat_line("3001", "ShadowTester", "!enlist rogue"))
    get_tree().create_timer(14.0, true, false, true).timeout.connect(func() -> void:
        morality.shift("3001", -30, "selftest")
        print("[SELFTEST] shadow join -> ", morality.shadow_join("3001"))
        var b: Array = shadow_board.board()
        print("[SELFTEST] shadow accept -> ", shadow_board.accept("3001", String((b[0] as Dictionary)["id"])))
        var h: Dictionary = roster.get_hero("3001")
        h["contract_at"] = float(h.get("contract_at", 0.0)) - shadow_board.DURATION)
    get_tree().create_timer(18.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] shadow claim -> ", shadow_board.claim("3001")))


## FX-23 verification: a real viewer bets on a round; the first round is settled, the second left to time out
func _selftest_bets() -> void:
    get_tree().create_timer(6.0, true, false, true).timeout.connect(func() -> void:
        chat_line("4001", "BetTester", "!enlist knight")
        (roster.get_hero("4001") as Dictionary)["gold"] = 300)
    get_tree().create_timer(10.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] bets open -> ", bets.open_round("Selftest: will the tester win?", ["yes", "no"])))
    get_tree().create_timer(20.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] bets place -> ", bets.place_bet("4001", "yes", 50)))
    get_tree().create_timer(110.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] bets resolve -> ", bets.resolve("yes").get("winner", "none"))
        print("[SELFTEST] tester gold ", (roster.get_hero("4001") as Dictionary).get("gold", -1)))
    get_tree().create_timer(160.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] bets open2 -> ", bets.open_round("Selftest: a round left to expire", ["yes", "no"])))
    get_tree().create_timer(175.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] bets place2 -> ", bets.place_bet("4001", "no", 40)))


## FX-24 verification: a real viewer opens a stall and stocks it, then buys from the first stall in the street
func _selftest_shop() -> void:
    get_tree().create_timer(6.0, true, false, true).timeout.connect(func() -> void:
        chat_line("5001", "StallTester", "!enlist knight")
        var h: Dictionary = roster.get_hero("5001")
        h["potions"] = 4
        h["gold"] = 300)
    get_tree().create_timer(10.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] shop open -> ", viewer_shop_node().open_shop("5001")))
    get_tree().create_timer(14.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] shop stock -> ", viewer_shop_node().stock_item("5001", "potions", 3, 25)))
    get_tree().create_timer(200.0, true, false, true).timeout.connect(func() -> void:
        var b: Dictionary = viewer_shop_node().browse("5001")
        for sh in b["shops"]:
            if String(sh["seller_id"]) != "5001":
                var it: Dictionary = (sh["items"] as Array)[0]
                print("[SELFTEST] shop buy -> ", viewer_shop_node().buy_item("5001", String(sh["seller_id"]), int(it["slot"]), 1))
                break)

## FX-37/38: hand the roster the sink tracker, and (when this run persists) load the saved standings and spend totals once.
var guilds: Node

func _link_rep_sinks() -> void:
    if _rs_linked or roster == null or gold_sinks == null or reputation == null:
        return
    _rs_linked = true
    roster.gold_sinks = gold_sinks
    if persist:
        reputation.load_all()
        if guilds != null:
            guilds.load_all()
        gold_sinks.load_all()
        if dice_table != null:
            dice_table.load_all()       # FX-39: the last throws survive a restart

func _save_rep_sinks() -> void:
    if reputation and reputation.has_method("save_all"):
        reputation.save_all()
    if guilds and guilds.has_method("save_all"):
        guilds.save_all()
    if gold_sinks and gold_sinks.has_method("save_all"):
        gold_sinks.save_all()
    if dice_table and dice_table.has_method("save_all"):
        dice_table.save_all()       # FX-39

## FX-37/38 verification (JESTS_SELFTEST=repsink + JESTS_NO_PERSIST=1 + JESTS_NO_TWITCH=1): two real viewers drive the real
## code paths (smithy, chandler, reroll, a stall sale, an errand, a bounty, a Dark Guild contract) and the totals are printed.
func _selftest_repsink() -> void:
    get_tree().create_timer(6.0, true, false, true).timeout.connect(func() -> void:
        chat_line("5201", "RepTester", "!enlist knight")
        chat_line("5202", "StallMate", "!enlist knight")
        var a: Dictionary = roster.get_hero("5201")
        a["gold"] = 3000
        a["potions"] = 0
        var b: Dictionary = roster.get_hero("5202")
        b["potions"] = 6
        b["gold"] = 100)
    get_tree().create_timer(10.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] potion -> ", roster.buy_potion("5201", 2))
        print("[SELFTEST] oil -> ", roster.buy_oil("5201", 2))
        print("[SELFTEST] weapon -> ", roster.buy_weapon("5201"))
        print("[SELFTEST] reroll -> ", roster.reroll("5201"))
        print("[SELFTEST] room -> ", inn.rent("5201", "bunk"))
        var ha: Dictionary = roster.get_hero("5201")
        ha["dur_weapon"] = 40
        print("[SELFTEST] repair -> ", Economy.repair(roster, "5201").get("line", ""))
        print("[SELFTEST] stall open -> ", viewer_shop_node().open_shop("5202"))
        print("[SELFTEST] stall stock -> ", viewer_shop_node().stock_item("5202", "potions", 3, 20)))
    get_tree().create_timer(14.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] stall buy -> ", viewer_shop_node().buy_item("5201", "5202", 0, 2))
        var ha: Dictionary = roster.get_hero("5201")
        ha["errand"] = "Test delivery"
        ha["errand_at"] = Time.get_unix_time_from_system() - 1000.0
        ha["errand_pay"] = 5
        errand.tick_for_snapshot(ha, "5201")
        ha["bounty_active"] = "slay_ten"
        ha["bounty_base"] = 0
        ha["kills"] = 20
        print("[SELFTEST] bounty -> ", bounty.claim("5201"))
        for _i in 3:      # standing 3 -> 12 crosses the "known" line (10)
            ha["bounty_active"] = "slay_ten"
            ha["bounty_base"] = 0
            bounty.claim("5201")
        ha["shadow_hall"] = true
        var cid := String((shadow_board.board() as Array)[0]["id"])
        print("[SELFTEST] contract take -> ", shadow_board.accept("5201", cid))
        ha["contract_at"] = Time.get_unix_time_from_system() - 1000.0
        print("[SELFTEST] contract claim -> ", shadow_board.claim("5201")))
    get_tree().create_timer(20.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] REP 5201 -> ", JSON.stringify(reputation.hero_snapshot("5201")))
        print("[SELFTEST] SINKS 5201 -> ", JSON.stringify(gold_sinks.hero_snapshot("5201"))))

## FX-26 verification (JESTS_SELFTEST=events + JESTS_NO_PERSIST=1 + JESTS_NO_TWITCH=1): a festival, a rally and a raid
## are started in turn and the aggregator's list is printed at each stage.
## FX-39 verification (JESTS_SELFTEST=dice + JESTS_NO_PERSIST=1 + JESTS_NO_TWITCH=1): ten NPC heroes throw at the table,
## then one viewer throws through the real hub_actions path (dice_throw), plus the refusals.
func _selftest_dice() -> void:
    get_tree().create_timer(6.0, true, false, true).timeout.connect(func() -> void:
        var wins := 0
        for a in range(1, 7):
            for b in range(1, 7):
                if a + b >= dice_table.WIN_AT:
                    wins += 1
        print("[SELFTEST] DICE odds: %d of 36 combinations win at %d+ (%.1f%%); a win returns x%d, so the player's expected return is %.3f per gold staked" % [wins, dice_table.WIN_AT, wins * 100.0 / 36.0, dice_table.PAYOUT_MULT, wins * dice_table.PAYOUT_MULT / 36.0])
        for i in range(1, 11):
            var uid := str(5300 + i)
            chat_line(uid, "Patron%d" % i, "!enlist knight")
            var h: Dictionary = roster.get_hero(uid)
            h["gold"] = 500
            var res: Dictionary = dice_table.throw_dice(uid, 10 + i * 5)
            print("[SELFTEST] DICE npc %s -> %s" % [uid, JSON.stringify(res)])
        chat_line("5311", "DiceViewer", "!enlist knight")
        roster.get_hero("5311")["gold"] = 300
        var desk = load("res://scripts/hub_actions.gd").new()
        desk.town = self
        print("[SELFTEST] DICE viewer -> ", JSON.stringify(desk.decide({"id": 1, "twitch_id": "5311", "viewer_login": "DiceViewer", "kind": "dice_throw", "args": {"stake": 20}})))
        print("[SELFTEST] DICE viewer again at once -> ", JSON.stringify(desk.decide({"id": 2, "twitch_id": "5311", "viewer_login": "DiceViewer", "kind": "dice_throw", "args": {"stake": 20}})))
        print("[SELFTEST] DICE low stake -> ", JSON.stringify(desk.decide({"id": 3, "twitch_id": "5311", "viewer_login": "DiceViewer", "kind": "dice_throw", "args": {"stake": 2}})))
        roster.get_hero("5312")
        chat_line("5312", "Broke", "!enlist knight")
        roster.get_hero("5312")["gold"] = 6
        print("[SELFTEST] DICE broke viewer -> ", JSON.stringify(desk.decide({"id": 4, "twitch_id": "5312", "viewer_login": "Broke", "kind": "dice_throw", "args": {"stake": 50}})))
        print("[SELFTEST] DICE no hero -> ", JSON.stringify(desk.decide({"id": 5, "twitch_id": "9999", "viewer_login": "Nobody", "kind": "dice_throw", "args": {"stake": 20}})))
        desk.free()
        var snap: Dictionary = dice_table.snapshot_data()
        print("[SELFTEST] DICE snapshot -> ", JSON.stringify(snap))
        print("[SELFTEST] DICE viewer record -> ", JSON.stringify(dice_table.hero_snapshot("5311")))
        print("[SELFTEST] DICE sinks for the viewer -> ", JSON.stringify(gold_sinks.hero_snapshot("5311"))))

## FX-53 verification (JESTS_SELFTEST=bounty): claim, abandon, a lapsed id, then 15 claims to prove the cap.
func _selftest_bounty() -> void:
    get_tree().create_timer(6.0, true, false, true).timeout.connect(func() -> void:
        chat_line("5401", "BountyTester", "!enlist knight")
        var h: Dictionary = roster.get_hero("5401")
        print("[SELFTEST] BOUNTY empty -> ", JSON.stringify(bounty.history_snapshot("5401")))
        h["bounty_active"] = "slay_ten"; h["bounty_base"] = 0; h["kills"] = 20
        print("[SELFTEST] BOUNTY claim -> ", bounty.claim("5401"))
        h["bounty_active"] = "clear_three"; h["bounty_base"] = 0
        print("[SELFTEST] BOUNTY abandon -> ", bounty.abandon("5401"))
        h["bounty_active"] = "no_such_bounty"
        print("[SELFTEST] BOUNTY lapse -> ", bounty.claim("5401"))
        print("[SELFTEST] BOUNTY history x3 -> ", JSON.stringify(bounty.history_snapshot("5401")))
        for _i in 15:
            h["bounty_active"] = "slay_ten"; h["bounty_base"] = 0; h["kills"] = 20
            bounty.claim("5401")
        var hs: Array = bounty.history_snapshot("5401")
        print("[SELFTEST] BOUNTY after 15 more: size=%d newest=%s oldest=%s" % [hs.size(), JSON.stringify(hs[0]), JSON.stringify(hs[hs.size() - 1])]))

## FX-54 verification (JESTS_SELFTEST=ency): silhouettes, then 1 and 5 encounters of a drop, a material and a recipe.
func _selftest_ency() -> void:
    get_tree().create_timer(6.0, true, false, true).timeout.connect(func() -> void:
        chat_line("5501", "LedgerTester", "!enlist knight")
        var s0: Dictionary = encyclopedia.hero_snapshot("5501")
        print("[SELFTEST] ENCY sizes: drops=%d materials=%d recipes=%d, known now: %d/%d/%d" % [s0["encyclopedia_drops"].size(), s0["encyclopedia_materials"].size(), s0["encyclopedia_recipes"].size(), (s0["encyclopedia_drops"] as Array).filter(func(x): return x["known"]).size(), (s0["encyclopedia_materials"] as Array).filter(func(x): return x["known"]).size(), (s0["encyclopedia_recipes"] as Array).filter(func(x): return x["known"]).size()])
        encyclopedia.note("5501", "materials", "iron_ore")
        encyclopedia.note("5501", "drops", "mb:tanner:tanned_hide")
        encyclopedia.note("5501", "recipes", "w_blade_ironmonger")
        var s1: Dictionary = encyclopedia.hero_snapshot("5501")
        print("[SELFTEST] ENCY after 1 each: ", JSON.stringify((s1["encyclopedia_materials"] as Array).filter(func(x): return x["known"])), JSON.stringify((s1["encyclopedia_drops"] as Array).filter(func(x): return x["known"])), JSON.stringify((s1["encyclopedia_recipes"] as Array).filter(func(x): return x["known"])))
        for _i in 4:
            encyclopedia.note("5501", "materials", "iron_ore")
            encyclopedia.note("5501", "drops", "mb:tanner:tanned_hide")
            encyclopedia.note("5501", "recipes", "w_blade_ironmonger")
        var s5: Dictionary = encyclopedia.hero_snapshot("5501")
        print("[SELFTEST] ENCY after 5 each: ", JSON.stringify((s5["encyclopedia_materials"] as Array).filter(func(x): return x["known"])), JSON.stringify((s5["encyclopedia_drops"] as Array).filter(func(x): return x["known"])), JSON.stringify((s5["encyclopedia_recipes"] as Array).filter(func(x): return x["known"])))
        print("[SELFTEST] ENCY snapshot bytes per hero: ", JSON.stringify(s0).length()))

## FX-48 verification (JESTS_SELFTEST=bail): jail at two severities, bail refused when short, paid, rep penalty, hub path.
func _selftest_bail() -> void:
    get_tree().create_timer(6.0, true, false, true).timeout.connect(func() -> void:
        chat_line("5701", "Cellmate", "!enlist knight")
        var h: Dictionary = roster.get_hero("5701")
        var mor: Node = get_node("Morality")
        var desk = load("res://scripts/hub_actions.gd").new()
        desk.town = self
        reputation.shift("5701", "bellmire", 20)
        mor.jail("5701", 1.0)
        var c1: int = mor.bail_cost("5701")
        mor.jail("5701", 3.0)
        var c3: int = mor.bail_cost("5701")
        print("[SELFTEST] BAIL cost severity 1.0 = %d, severity 3.0 = %d (rep penalty %d)" % [c1, c3, mor.bail_rep_penalty("5701")])
        h["gold"] = 5
        print("[SELFTEST] BAIL short purse -> ", JSON.stringify(desk.decide({"id": 1, "twitch_id": "5701", "viewer_login": "Cellmate", "kind": "bail", "args": {}})), " still jailed=", mor.is_jailed("5701"))
        h["gold"] = 500
        var rep0: int = reputation.standing("5701", "bellmire")
        print("[SELFTEST] BAIL paid -> ", JSON.stringify(desk.decide({"id": 2, "twitch_id": "5701", "viewer_login": "Cellmate", "kind": "bail", "args": {}})))
        print("[SELFTEST] BAIL after: jailed=%s gold=%d rep %d -> %d fines_sink=%s" % [str(mor.is_jailed("5701")), int(h["gold"]), rep0, reputation.standing("5701", "bellmire"), JSON.stringify(gold_sinks.hero_snapshot("5701")) if gold_sinks != null and gold_sinks.has_method("hero_snapshot") else "-"])
        print("[SELFTEST] BAIL not jailed -> ", JSON.stringify(desk.decide({"id": 3, "twitch_id": "5701", "viewer_login": "Cellmate", "kind": "bail", "args": {}})))
        desk.free())

## B-01 verification (JESTS_SELFTEST=goods): hub `buy` with no counter routes by the item's own name.
func _selftest_goods() -> void:
    get_tree().create_timer(6.0, true, false, true).timeout.connect(func() -> void:
        chat_line("5801", "Shopper", "!enlist knight")
        var h: Dictionary = roster.get_hero("5801")
        h["gold"] = 2000
        var desk = load("res://scripts/hub_actions.gd").new()
        desk.town = self
        var n := 0
        for item in ["Bundle of Kindling", "Rush Light", "Oat Cake", "Willow Bark Tea", "Flask of Oil", "Tallow Dip", "Iron steel", "Leather armour", "Mending", "Lamp-Etched Dagger", "Moon Cheese"]:
            n += 1
            print("[SELFTEST] GOODS ", item, " -> ", JSON.stringify(desk.decide({"id": n, "twitch_id": "5801", "viewer_login": "Shopper", "kind": "buy", "args": {"counter": "auto", "item": item}})))
        for item2 in ["Willow Bark Tea", "Flask of Oil", "Tallow Dip", "Iron steel", "Leather armour", "Mending", "Moon Cheese"]:
            print("[SELFTEST] GOODS route ", item2, " -> ", JSON.stringify(load("res://scripts/hub_actions.gd").translate("buy", {"counter": "auto", "item": item2})))
        roster.add_brew(h, "mending", 1)
        h["oil"] = 1
        var g0: int = int(h["gold"])
        for sw in ["Oat Cake", "Mending", "Flask of Oil", "Oat Cake", "Moon Cheese", ""]:
            n += 1
            print("[SELFTEST] SELL ", sw, " -> ", JSON.stringify(desk.decide({"id": n, "twitch_id": "5801", "viewer_login": "Shopper", "kind": "sell", "args": {"item": sw}})), " gold ", int(h["gold"]))
        var accs: Dictionary = Roster.items().get("accessories", {})
        var ak: String = String(accs.keys()[0])
        h["owned"] = [ak]
        h["acc"] = {"amulet": ak}
        print("[SELFTEST] SELL worn -> ", roster.sell("5801", String(accs[ak]["name"])))
        h["acc"] = {}
        print("[SELFTEST] SELL spare -> ", roster.sell("5801", String(accs[ak]["name"])), " owned=", h["owned"])
        var dly: Node = get_node("Daily")
        var drng := RandomNumberGenerator.new()
        drng.seed = 11
        for st in [1, 5, 12]:
            for fr in [10, 50, 80, 98]:
                print("[SELFTEST] DAILY streak ", st, " d100=", fr, " -> ", JSON.stringify(dly.roll_reward(roster, h, st, drng, fr)))
        h.erase("daily_last")
        print("[SELFTEST] DAILY checkin -> ", dly.checkin("5801"), " | again -> ", dly.checkin("5801"))
        chat_line("5802", "Joiner", "!enlist knight")
        roster.get_hero("5802")["gold"] = 300
        h["gold"] = 2000
        var gk := 100
        for step in [["5801", "guild_found", {"name": "Lamp Keepers"}], ["5801", "guild_found", {"name": "Other Guild"}], ["5802", "guild_found", {"name": "lamp keepers"}], ["5802", "guild_join", {"name": "Lamp Keepers"}], ["5802", "guild_deposit", {"amount": 120}], ["5801", "guild_withdraw", {"amount": 500}], ["5801", "guild_withdraw", {"amount": 50}], ["5802", "guild_leave", {}]]:
            gk += 1
            print("[SELFTEST] GUILD ", step[1], JSON.stringify(step[2]), " -> ", JSON.stringify(desk.decide({"id": gk, "twitch_id": step[0], "viewer_login": "x", "kind": step[1], "args": step[2]})))
        print("[SELFTEST] GUILD list_rows=", JSON.stringify(guilds.list_rows()), " hero_row=", JSON.stringify(guilds.hero_row("5801")), " gold=", int(h["gold"]))
        print("[SELFTEST] GUILD chat -> ", chat_line("5803", "Chatter", "!enlist knight"), chat_line("5801", "JestsFounder", "!guild vault"))
        Engine.time_scale = 4.0
        var bg0: int = int(h["gold"])
        print("[SELFTEST] WALK bank deposit -> ", JSON.stringify(desk.decide({"id": 90, "twitch_id": "5801", "viewer_login": "Shopper", "kind": "bank_deposit", "args": {"amount": 100}})), " gold now ", int(h["gold"]), " (was ", bg0, ")")
        get_tree().create_timer(30.0, true, false, true).timeout.connect(func() -> void:
            print("[SELFTEST] WALK after: gold ", int(h["gold"]), " feed tail: ", feed.back() if not feed.is_empty() else "-"))
        print("[SELFTEST] GOODS carried=", JSON.stringify(h.get("goods", {})), " gold=", int(h["gold"]))
        desk.free())

## FX-55 verification (JESTS_SELFTEST=recipe): drops into the stash, a refused craft, a made piece through the hub path.
func _selftest_recipe() -> void:
    get_tree().create_timer(6.0, true, false, true).timeout.connect(func() -> void:
        chat_line("5601", "Smithy", "!enlist knight")
        var h: Dictionary = roster.get_hero("5601")
        h["gold"] = 200
        var cr: Node = get_node("Crafting")
        var rng := RandomNumberGenerator.new()
        rng.seed = 7
        var ore := 0
        var wood := 0
        for _i in 20:
            var g := Economy.haul_drops({"ore": 1.0, "wood": 1.0}, rng)
            ore += int(g.get("iron_ore", 0))
            wood += int(g.get("timber", 0))
        print("[SELFTEST] RECIPE 20 floors of haul rolls: iron_ore=%d timber=%d" % [ore, wood])
        var desk = load("res://scripts/hub_actions.gd").new()
        desk.town = self
        var rows: Array = cr.recipes_for("5601")
        print("[SELFTEST] RECIPE smithy level %d lists %d recipes; first=%s" % [cr.smithy_level(), rows.size(), JSON.stringify(rows[0]) if rows.size() > 0 else "-"])
        print("[SELFTEST] RECIPE no materials -> ", JSON.stringify(desk.decide({"id": 1, "twitch_id": "5601", "viewer_login": "Smithy", "kind": "craft", "args": {"recipe": "w_blade_ironmonger"}})))
        print("[SELFTEST] RECIPE grant -> ", cr.grant("5601", {"iron_ore": 3, "timber": 1}, "haul"))
        h["weapon"] = 0
        h["armour"] = 0
        print("[SELFTEST] RECIPE before craft: weapon tier=%d atk=%s" % [int(h["weapon"]), str(roster.attack_bonus(h)) if roster.has_method("attack_bonus") else "-"])
        print("[SELFTEST] RECIPE craft -> ", JSON.stringify(desk.decide({"id": 2, "twitch_id": "5601", "viewer_login": "Smithy", "kind": "craft", "args": {"recipe": "w_blade_ironmonger"}})))
        print("[SELFTEST] RECIPE equipped: weapon tier=%d name=%s" % [int(h["weapon"]), roster.weapon_name(h)])
        h["materials"] = (Economy.recipes()["a_reed_robe"]["materials"] as Dictionary).duplicate()
        h["gold"] = 100
        var a0 := int(h["armour"])
        var dr = desk.decide({"id": 9, "twitch_id": "5601", "viewer_login": "Smithy", "kind": "craft", "args": {"recipe": "a_reed_robe"}})
        print("[SELFTEST] RECIPE armour craft -> ", JSON.stringify(dr), " armour tier %d -> %d" % [a0, int(h["armour"])])
        print("[SELFTEST] RECIPE chat !craft -> ", chat_line("5602", "Smithy2", "!craft"))
        print("[SELFTEST] RECIPE chat !recipes -> ", chat_line("5603", "Smithy3", "!recipes"))
        print("[SELFTEST] RECIPE after: gold=%d stash=%s forged=%s craft_made=%d" % [int(h["gold"]), JSON.stringify(h.get("materials", {})), JSON.stringify(h.get("forged", [])), int(cr.hero_snapshot("5601")["craft_made"])])
        print("[SELFTEST] RECIPE unknown id -> ", JSON.stringify(desk.decide({"id": 3, "twitch_id": "5601", "viewer_login": "Smithy", "kind": "craft", "args": {"recipe": "nope"}})))
        print("[SELFTEST] RECIPE old counter route still -> ", JSON.stringify(desk.decide({"id": 4, "twitch_id": "5601", "viewer_login": "Smithy", "kind": "craft", "args": {"counter": "brew"}})))
        var ency: Dictionary = encyclopedia.hero_snapshot("5601")
        print("[SELFTEST] RECIPE ledger: ", JSON.stringify((ency["encyclopedia_materials"] as Array).filter(func(x): return x["known"])), JSON.stringify((ency["encyclopedia_recipes"] as Array).filter(func(x): return x["known"]).size()), " recipes named")
        desk.free())

## FX-56 verification (JESTS_SELFTEST=ghost, no viewers): who lives in the town at 20 s, 150 s, 300 s, 450 s?
func _selftest_ghost() -> void:
    for t in [20.0, 150.0, 300.0, 450.0]:
        get_tree().create_timer(t, true, false, true).timeout.connect(func() -> void:
            var roles := {}
            var npc_heroes := 0
            var hero_bodies := 0
            for p in people:
                if not is_instance_valid(p):
                    continue
                if p is HeroBody:
                    hero_bodies += 1
                    if (p as HeroBody).npc:
                        npc_heroes += 1
                    continue
                var r := String((p as Townsfolk).role)
                roles[r] = int(roles.get(r, 0)) + 1
            print("[SELFTEST] GHOST t=%ds population=%d target=%d lvl=%d herobodies=%d npc_heroes=%d npcs_roster=%d adv_count=%d roles=%s" % [int(t), economy.population(), economy._pop_target(), economy.town_level, hero_bodies, npc_heroes, adventurers.npcs.heroes.size(), adventurers.count(), JSON.stringify(roles)]))

func _selftest_events() -> void:
    get_tree().create_timer(10.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] festival start -> ", start_festival("market"))
        print("[SELFTEST] EVENTS festival -> ", JSON.stringify(events_pub.collect())))
    get_tree().create_timer(14.0, true, false, true).timeout.connect(func() -> void:
        rally._begin_rally()
        print("[SELFTEST] EVENTS +rally -> ", JSON.stringify(events_pub.collect())))
    get_tree().create_timer(18.0, true, false, true).timeout.connect(func() -> void:
        economy.town_level = 3      # the raid gate is level 3; a real raid, not a faked one
        raids.raid())
    get_tree().create_timer(24.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] EVENTS +raid -> ", JSON.stringify(events_pub.collect())))
    get_tree().create_timer(95.0, true, false, true).timeout.connect(func() -> void:
        print("[SELFTEST] EVENTS later -> ", JSON.stringify(events_pub.collect())))

func viewer_shop_node() -> Node:
    return get_node("ViewerShop")
