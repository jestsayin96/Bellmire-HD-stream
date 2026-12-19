extends Node3D
## D3: Bellmire grows with its town level (economy.TOWN_LEVELS, the old sim.gd
## ladder: a hamlet, a village, a market town, a walled town, a free city, the
## seat of the valley). Everything is built once at the founding and only shown
## or hidden here, so a level change costs nothing and the navmesh never moves
## (every new building stands inside a house plot's own footprint).
##
## - plots fill in: house plots nearest the market stand first; the rest are
##   staked lots (pegs, line, a timber stack) until the town earns them.
## - houses upgrade: gardens at the door (village), shop signs and door lamps
##   (market town), a stone plinth and a chimney (walled town), a storey more
##   (free city), a livery pennant on the ridge (seat of the valley).
## - the wall: a timber palisade until Bellmire is "a walled town", then stone.
## - new buildings take a house plot each: the Market Hall (3), the Town
##   Stables (4), the Delvers' Guild and the Bathhouse (5), the Mage Tower (6).

const PROPS := "res://assets/props/"
const MKPROPS := "res://assets/mkprops/"
const NATURE := "res://assets/nature/"
const HORSE := "res://assets/animals/"
const HORSE_SCALE := 0.27         # town.gd ANIMALS["Horse"]
const LIVERY_BANNER := {"blue": Color(0.16, 0.26, 0.62), "green": Color(0.18, 0.45, 0.20),
    "red": Color(0.62, 0.14, 0.12), "yellow": Color(0.85, 0.66, 0.16)}
const TOP_LEVEL := 6
## share of the house plots standing at levels 1..6
const FILL := [0.40, 0.55, 0.68, 0.80, 0.91, 1.0]
const UNLOCK := {"market_hall": 3, "stables": 4, "guild": 5, "bathhouse": 5, "mage_tower": 6}
const NAMES := {"market_hall": "THE MARKET HALL", "stables": "THE TOWN STABLES",
    "guild": "THE DELVERS' GUILD", "bathhouse": "THE BATHHOUSE", "mage_tower": "THE MAGE TOWER"}
const NEWS := {
    2: ["Gardens are dug by Bellmire's doors."],
    3: ["The Market Hall is raised beside the square.", "Shop signs swing over the doors of Bellmire."],
    4: ["Stone takes the palisade's place: Bellmire is walled.", "The Town Stables open by the garrison."],
    5: ["The Delvers' Guild takes a hall of its own.", "The Bathhouse opens; steam rises over the roofs.",
        "Bellmire's houses rise a storey."],
    6: ["The Mage Tower is raised. Its windows burn all night.", "Pennants fly from every ridge."],
}

var town                        # town.gd (untyped: its fields are read by name)
var level := 0
var houses: Array = []          # plots that grow, in building order
var specials := {}              # key -> {"plot": Dictionary, "node": Node3D}
var _layers := {}               # level -> Array[Node3D], shown from that level on
var _lots: Array = []           # [plot, Node3D]
var _wood: StandardMaterial3D
var _palisade: StandardMaterial3D
var _soil: StandardMaterial3D
var _glowmat: StandardMaterial3D
var _arcane: StandardMaterial3D
var _copper: StandardMaterial3D
var _dark: StandardMaterial3D
var _paper: StandardMaterial3D
var _scenes := {}
# D31a: visible scaffolding that goes up around newly-built plots/specials
# when the town levels. Lives in real seconds then auto-removes. Nothing
# the navmesh or collision cares about - purely visual.
const SCAFFOLD_LIFE := 90.0
var _scaffolds: Array = []  # [{"node": Node3D, "until": float, "kind": String}]
var _scaffold_parent: Node3D
var _scaffold_text: Dictionary = {}  # S289: town_scaffolds from lore_lines.json (C-363)
var _scaffold_text_tried := false
# S290/S291: town visual feature text from lore_lines.json (9 features: 8 decorative + bank building).
# Lazy-loaded once, then _feature_tier tracks each feature's current tier (1-3)
# so show_level() can emit crier lines on tier transitions.
const _FEATURE_KEYS := ["town_bank", "town_chimney_smoke", "town_door_awnings",
    "town_front_benches", "town_house_trim", "town_market_carts", "town_produce_displays",
    "town_street_banners", "town_street_lanterns", "town_street_life",
    "town_window_flower_boxes"]
# Economy-level thresholds for tiers 1/2/3 (from town_buildings.tier_levels)
const _TIER_AT := [1, 5, 9]
var _feature_text: Dictionary = {}   # key -> {tiers: [{name,crier,plaque},...], ...}
var _feature_text_tried := false
var _feature_tier: Dictionary = {}   # key -> int (0 = not yet shown, 1-3 = current tier)
var _econ_level := 0                 # raw economy level before visual clamping
# S299: tiered street lantern meshes (art: street_lantern_t1/t2/t3.glb)
var _lantern_nodes: Array = []   # [{nd: Node3D, mesh: Node3D}]
var _lantern_tier := 0
var _building_tier := 0               # S312: decorative tier of special buildings
const _LANTERN_GLB := "res://assets/props/street/street_lantern_t%d.glb"

func setup(t) -> void:
    town = t
    name = "Growth"
    _mats()
    var front: Array = []
    var back: Array = []
    for plot in town.plots:
        if plot.has("landmark") or plot.has("shop") or not plot.has("node"):
            continue
        if plot.has("back"):
            back.append(plot)
        else:
            front.append(plot)
    var by_market := func(a: Dictionary, b: Dictionary) -> bool:
        return town._dist_to_market(a["pos"]) < town._dist_to_market(b["pos"])
    front.sort_custom(by_market)
    back.sort_custom(by_market)
    houses = front + back
    var n := houses.size()
    for i in range(n):
        var plot: Dictionary = houses[i]
        var lv := 1
        while lv < TOP_LEVEL and float(i) >= float(FILL[lv - 1]) * float(n):
            lv += 1
        plot["grow"] = lv
        plot["base_sy"] = (plot["node"] as Node3D).scale.y
        _upgrade(plot)
        _lot(plot)
    _pick_specials()
    _building_tier = 1   # S312: specials load t1 at setup
    _street_lanterns()
    _street_banners()
    _market_carts()

## ---------------------------------------------------------------- levels
func show_level(lv: int, quiet := false) -> void:
    # D32: economy now has 12 tiers but the visual build has 6 stages. Map two
    # tiers per stage so construction spreads across the longer climb, and keep
    # `level` in 1..6 - the contract town.gd's garrison sizing reads.
    var old_econ := _econ_level       # S290: raw economy level for tier crier text
    _econ_level = lv                  # S290: store before clamping
    # S299: swap lantern art meshes if the decorative tier changed
    var _new_lt := _econ_to_tier(_econ_level)
    if _new_lt != _lantern_tier:
        _update_lantern_tier(_new_lt)
    # S312: swap special building art meshes if the decorative tier changed
    var _new_bt := _econ_to_tier(_econ_level)
    if _new_bt != _building_tier:
        _update_building_tiers(_new_bt)
    # S313: swap gate tower/span art meshes if the decorative tier changed
    if town.has_method("swap_gate_tier"):
        town.swap_gate_tier(_new_bt)
    # S314: swap smithy yard art mesh if the decorative tier changed
    if town.has_method("swap_smithy_tier"):
        town.swap_smithy_tier(_new_bt)
    lv = clampi((lv + 1) / 2, 1, TOP_LEVEL)
    var was := level
    level = lv
    for k in _layers:
        for nd in _layers[k]:
            if is_instance_valid(nd):
                (nd as Node3D).visible = lv >= int(k)
    for plot in houses:
        var up: bool = lv >= int(plot["grow"])
        plot["unbuilt"] = not up
        var h: Node3D = plot["node"]
        if not is_instance_valid(h):
            continue
        h.visible = up
        h.scale.y = float(plot["base_sy"]) * (1.2 if lv >= 5 else 1.0)
        for _dn in plot.get("dress", []):
            if is_instance_valid(_dn):
                (_dn as Node3D).visible = up
    for e in _lots:
        if is_instance_valid(e[1]):
            (e[1] as Node3D).visible = lv < int((e[0] as Dictionary)["grow"])
    for key in specials:
        var sp: Dictionary = specials[key]
        var plot: Dictionary = sp["plot"]
        var on: bool = lv >= int(UNLOCK[key])
        (sp["node"] as Node3D).visible = on
        if on:
            plot["special"] = key
        else:
            plot.erase("special")
        var h: Node3D = plot["node"]
        if not is_instance_valid(h):
            continue
        if key == "guild":
            if on:
                h.scale.y = float(plot["base_sy"]) * 1.32
        elif on:
            h.visible = false
            for _dn in plot.get("dress", []):
                if is_instance_valid(_dn):
                    (_dn as Node3D).visible = false
    var wm: Material = town._stone() if lv >= 4 else _palisade
    for w in town.wall_parts:
        if is_instance_valid(w):
            w.set("material_override", wm)
    # D-S251: road surface progression
    var rm: Material = town._mat.get("_road_strip") as Material
    if rm != null:
        var cobble_src: StandardMaterial3D = town._mat.get("MI_Cobble") as StandardMaterial3D
        var dirt_src: StandardMaterial3D = town._mat.get("MI_Dirt") as StandardMaterial3D
        if cobble_src != null and dirt_src != null:
            var paved := lv >= 3
            var src: StandardMaterial3D = cobble_src if paved else dirt_src
            (rm as StandardMaterial3D).albedo_texture = src.albedo_texture
            (rm as StandardMaterial3D).albedo_color = src.albedo_color if paved else Color(0.78, 0.66, 0.52)
    if quiet or was <= 0 or lv <= was:
        return
    var feed: Array = town.feed
    var built := 0
    for plot in houses:
        if int(plot["grow"]) > was and int(plot["grow"]) <= lv:
            built += 1
    if built > 0:
        # FX-25 followup: route through chronicle_line for SFX chime + log echo
        if town.has_method("chronicle_line"):
            town.chronicle_line("%d new houses go up in Bellmire." % built, "growth")
        else:
            feed.append("%d new houses go up in Bellmire." % built)
            if town.has_method("tag_feed"): town.tag_feed("growth")     # D60
    for l in range(was + 1, lv + 1):
        for line in NEWS.get(l, []):
            if town.has_method("chronicle_line"):
                town.chronicle_line(String(line), "growth")
            else:
                feed.append(String(line))
                if town.has_method("tag_feed"): town.tag_feed("growth")     # D60

    # D31a: visible construction. For every plot/special that newly turned
    # on this level-up, raise a scaffolding frame around it; _process clears
    # it after SCAFFOLD_LIFE real seconds.
    if was > 0 and lv > was:
        var scaffold_count := 0
        var scaffolded_kinds := {}
        for plot in houses:
            var g := int(plot["grow"])
            if g > was and g <= lv:
                _raise_scaffold_plot(plot, "house")
                scaffold_count += 1
                scaffolded_kinds["house"] = true
        for key in specials:
            var ul := int(UNLOCK[key])
            if ul > was and ul <= lv:
                _raise_scaffold_plot((specials[key] as Dictionary)["plot"], key)
                scaffold_count += 1
                scaffolded_kinds[key] = true
        if scaffold_count > 0:
            # S289: per-kind crier lines from C-363 town_scaffolds
            var said := false
            for k in scaffolded_kinds:
                var line := _scaffold_line(k, "up")
                if line != "":
                    if town.has_method("chronicle_line"):
                        town.chronicle_line(line, "growth")
                    else:
                        feed.append(line)
                        if town.has_method("tag_feed"): town.tag_feed("growth")
                    said = true
            if not said:
                var _sc_line: String = "Builders raise scaffolding across Bellmire."
                var _sc_pool := _scaffold_pool()
                if not _sc_pool.is_empty():
                    _sc_line = String(_sc_pool[randi() % _sc_pool.size()])
                if town.has_method("chronicle_line"):
                    town.chronicle_line(_sc_line, "growth")
                else:
                    feed.append(_sc_line)
                    if town.has_method("tag_feed"): town.tag_feed("growth")
    # S290: emit crier text for decorative features whose tier just advanced
    if not quiet and old_econ > 0 and _econ_level > old_econ:
        _emit_feature_criers(old_econ, _econ_level)
func stats() -> Dictionary:
    var built := 0
    for plot in houses:
        if not plot.get("unbuilt", false):
            built += 1
    var open: Array = []
    for key in specials:
        if (specials[key]["node"] as Node3D).visible:
            open.append(key)
    return {"level": level, "houses": houses.size(), "built": built, "specials": open,
            "stone_wall": level >= 4}

## ---------------------------------------------------------------- helpers
func _mats() -> void:
    var src = town._mat.get("MI_WoodTrim")
    _wood = (src as StandardMaterial3D).duplicate() if src != null else StandardMaterial3D.new()
    _wood.uv1_triplanar = true
    _wood.uv1_scale = Vector3(0.35, 0.35, 0.35)
    _wood.albedo_color = Color(0.58, 0.44, 0.32)
    _palisade = _wood.duplicate()
    _palisade.uv1_world_triplanar = true
    _palisade.uv1_scale = Vector3(0.5, 0.12, 0.5)
    _palisade.albedo_color = Color(0.52, 0.38, 0.26)
    _soil = StandardMaterial3D.new()
    _soil.albedo_color = Color(0.30, 0.22, 0.15)
    _soil.roughness = 1.0
    _glowmat = StandardMaterial3D.new()
    _glowmat.albedo_color = Color(1.0, 0.78, 0.45)
    _glowmat.emission_enabled = true
    _glowmat.emission = Color(1.0, 0.70, 0.35)
    _glowmat.emission_energy_multiplier = 2.2
    _arcane = StandardMaterial3D.new()
    _arcane.albedo_color = Color(0.72, 0.55, 1.0)
    _arcane.emission_enabled = true
    _arcane.emission = Color(0.62, 0.42, 1.0)
    _arcane.emission_energy_multiplier = 3.0
    _copper = StandardMaterial3D.new()
    _copper.albedo_color = Color(0.36, 0.62, 0.55)
    _copper.metallic = 0.6
    _copper.roughness = 0.45
    _dark = StandardMaterial3D.new()
    _dark.albedo_color = Color(0.14, 0.10, 0.08)
    _paper = StandardMaterial3D.new()
    _paper.albedo_color = Color(0.90, 0.86, 0.74)

func _layer(lv: int, nd: Node3D) -> Node3D:
    if not _layers.has(lv):
        _layers[lv] = []
    (_layers[lv] as Array).append(nd)
    return nd

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, yaw := 0.0) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    mi.material_override = mat
    mi.position = pos
    mi.rotation.y = yaw
    parent.add_child(mi)
    return mi

func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, seg := 16) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = r_top
    cm.bottom_radius = r_bot
    cm.height = h
    cm.radial_segments = seg
    mi.mesh = cm
    mi.material_override = mat
    mi.position = pos
    parent.add_child(mi)
    return mi

func _prop(parent: Node3D, dir_path: String, nm: String, pos: Vector3, yaw: float, sc: float) -> Node3D:
    var path := dir_path + nm + ".gltf"
    if not ResourceLoader.exists(path):
        path = dir_path + nm + ".glb"
    if not ResourceLoader.exists(path):
        return null
    if not _scenes.has(path):
        _scenes[path] = load(path)
    var nd: Node3D = (_scenes[path] as PackedScene).instantiate()
    nd.position = pos
    nd.rotation.y = yaw
    nd.scale = Vector3.ONE * sc
    parent.add_child(nd)
    Rig.fix_vcol(nd)
    if nm in ["Stall_Empty", "Stall_Cart_Empty"]:      # the sagging cloth read as an upside-down roof
        var roofs := preload("res://scripts/stall_roof.gd")
        roofs.fit(nd, roofs.COLOURS[absi(hash(Vector2i(int(pos.x * 3.0), int(pos.z * 3.0)))) % roofs.COLOURS.size()])
    if dir_path == MKPROPS:
        town._dress(nd, "red")
    return nd

func _label(parent: Node3D, text: String, pos: Vector3, size := 52, col := Color(0.95, 0.88, 0.66)) -> Label3D:
    var lb := Label3D.new()
    lb.text = text
    lb.font_size = size
    lb.pixel_size = 0.0062
    lb.modulate = col
    lb.outline_size = 14
    lb.outline_modulate = Color(0.10, 0.06, 0.03)
    lb.position = pos
    parent.add_child(lb)
    return lb

## S255: apply LOD culling to small decoration meshes — cull beyond dist,
## shadows off (flat/small geometry near houses, not worth shadow-mapping)
func _lod(parent: Node3D, dist: float) -> void:
    for c in parent.get_children():
        if c is GeometryInstance3D:
            c.visibility_range_end = dist
            c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        elif c.get_child_count() > 0:
            _lod(c, dist)

## the plot's frame: origin on the ground at the plot, +Z toward the street
func _frame(plot: Dictionary) -> Node3D:
    var nd := Node3D.new()
    var p: Vector3 = plot["pos"]
    nd.position = Vector3(p.x, town.height_at(p.x, p.z), p.z)
    nd.rotation.y = float(plot["yaw"])
    add_child(nd)
    return nd

func _shape_box(plot: Dictionary) -> Array:
    var sh := String(plot.get("shape", "a"))
    if town._house_box.has(sh):
        return town._house_box[sh]
    return [Vector2(5.0, 5.0), Vector2.ZERO, 7.0]

## ---------------------------------------------------------------- houses
## Upgrades hang off the house node itself, in its own (unscaled) frame, so
## they follow its scale, its storey and a raid's wreck.
func _upgrade(plot: Dictionary) -> void:
    var h: Node3D = plot["node"]
    var bx := _shape_box(plot)
    var he: Vector2 = bx[0]
    var c: Vector2 = bx[1]
    var top: float = float(bx[2])
    var sh := String(plot.get("shape", "a"))
    var door: Vector3 = town._house_door.get(sh, Vector3(c.x, 0.0, c.y + he.y))
    var lv := String(town.livery_of.get(plot["district"], "red"))
    var tint: Color = LIVERY_BANNER.get(lv, Color(0.6, 0.2, 0.15))
    var cloth := StandardMaterial3D.new()
    cloth.albedo_color = tint
    cloth.roughness = 0.9
    # village: a planter either side of the door
    var garden := Node3D.new()
    h.add_child(garden)
    for sgn in [-1.0, 1.0]:
        var gp := Vector3(door.x + float(sgn) * 1.75, 0.0, door.z + 0.42)
        _box(garden, Vector3(1.1, 0.45, 0.42), gp + Vector3(0, 0.22, 0), _wood)
        _box(garden, Vector3(1.0, 0.04, 0.34), gp + Vector3(0, 0.44, 0), _soil)
        var nm: String = ["Flower_3_Group", "Flower_4_Group", "Bush_Common_Flowers"][int(absf(gp.x * 7.0 + h.position.x)) % 3]
        _prop(garden, NATURE, nm, gp + Vector3(0, 0.45, 0), 0.0, 0.5 if nm != "Bush_Common_Flowers" else 0.32)
    _layer(2, garden)
    _lod(garden, 100.0)      # S255: flower boxes, bushes
    # S266: village yard storage behind the house — crates, barrels, work props.
    # Three rotating variants placed deterministically per house.
    var yard := Node3D.new()
    h.add_child(yard)
    var yard_v := int(absf(h.position.x * 3.0 + h.position.z * 7.0)) % 3
    var yp := Vector3(c.x - he.x * 0.35, 0.0, c.y - he.y - 0.8)
    match yard_v:
        0:
            # stacked crates with rope coil
            _prop(yard, PROPS, "Crate_Wooden", yp, 0.3, 1.3)
            _prop(yard, PROPS, "Crate_Wooden", yp + Vector3(0.05, 0.75, 0.1), 0.8, 1.2)
            _prop(yard, PROPS, "Rope_1", yp + Vector3(1.1, 0.0, 0.2), -0.2, 1.3)
        1:
            # barrel with wooden bucket
            _prop(yard, PROPS, "Barrel", yp, 0.1, 1.3)
            _prop(yard, PROPS, "Bucket_Wooden_1", yp + Vector3(0.9, 0.0, 0.3), -0.4, 1.3)
        2:
            # workbench with empty crate
            _prop(yard, PROPS, "Workbench", yp, 0.0, 1.0)
            _prop(yard, PROPS, "FarmCrate_Empty", yp + Vector3(-1.1, 0.0, 0.3), 0.2, 1.3)
    _layer(2, yard)
    _lod(yard, 70.0)         # S266: yard storage, back of houses
    # S267: market-town benches — a wooden bench at each house front, one side
    # of the door. Adds a lived-in gathering feel from L3 (market town) onwards.
    var bench_nd := Node3D.new()
    h.add_child(bench_nd)
    var bside := 1.0 if int(absf(h.position.x * 5.0 + h.position.z * 3.0)) % 2 == 0 else -1.0
    var bp := Vector3(door.x + bside * 2.6, 0.0, door.z + 0.15)
    _prop(bench_nd, PROPS, "Bench", bp, 0.0, 1.3)
    _prop(bench_nd, PROPS, "Bucket_Wooden_1", bp + Vector3(bside * 0.9, 0.0, 0.4), -0.3, 1.0)
    _layer(3, bench_nd)
    _lod(bench_nd, 75.0)      # S267: front-wall benches
    # S268: market-town produce displays — farm goods at the side of each house.
    # Three rotating variants placed deterministically. Gives L3+ a bustling
    # market-town feel with crates, barrels and produce on the street side.
    var produce := Node3D.new()
    h.add_child(produce)
    var pr_v := int(absf(h.position.x * 7.0 + h.position.z * 2.0)) % 3
    var pr_side := 1.0 if int(absf(h.position.z * 4.0 + h.position.x)) % 2 == 0 else -1.0
    var pp := Vector3(c.x + pr_side * (he.x + 0.6), 0.0, c.y + 0.3)
    match pr_v:
        0:
            # apple barrel with carrot crate
            _prop(produce, PROPS, "Barrel_Apples", pp, 0.2, 1.3)
            _prop(produce, PROPS, "FarmCrate_Carrot", pp + Vector3(pr_side * 0.9, 0.0, 0.5), -0.1, 1.3)
        1:
            # farm crate apples with pot
            _prop(produce, PROPS, "FarmCrate_Apple", pp, 0.4, 1.3)
            _prop(produce, PROPS, "Pot_1", pp + Vector3(pr_side * 0.8, 0.0, -0.4), 0.0, 1.0)
        2:
            # barrel with wooden bag
            _prop(produce, PROPS, "Barrel", pp, -0.3, 1.3)
            _prop(produce, PROPS, "Bag", pp + Vector3(pr_side * 0.85, 0.0, 0.3), 0.5, 1.2)
    _layer(3, produce)
    _lod(produce, 65.0)       # S268: street-side produce displays
    # S275: market-town window flower boxes — small wooden planters with flowers
    # below the upper windows on the front face, one on each side of the door.
    # Adds colour to house facades visible from the stream camera at L3+.
    var wbox := Node3D.new()
    h.add_child(wbox)
    for sgn in [-1.0, 1.0]:
        var wx := door.x + float(sgn) * 2.4
        var wz := door.z - 0.05  # flush with front wall
        _box(wbox, Vector3(0.9, 0.28, 0.32), Vector3(wx, 1.72, wz), _wood)
        _box(wbox, Vector3(0.82, 0.04, 0.26), Vector3(wx, 1.86, wz), _soil)
        var fnm: String = ["Flower_3_Group", "Flower_4_Group"][int(absf(wx * 5.0 + h.position.z * 3.0)) % 2]
        _prop(wbox, NATURE, fnm, Vector3(wx, 1.87, wz), 0.0, 0.42)
    _layer(3, wbox)
    _lod(wbox, 80.0)      # S275: window flower boxes
    # market town: a hanging sign in the district's colour and a lamp by the door
    var signs := Node3D.new()
    h.add_child(signs)
    var sx := door.x + 1.35
    _box(signs, Vector3(0.08, 0.08, 1.0), Vector3(sx, 2.95, door.z + 0.45), _wood)
    _box(signs, Vector3(0.05, 0.62, 0.78), Vector3(sx, 2.55, door.z + 0.62), cloth)
    _box(signs, Vector3(0.07, 0.68, 0.06), Vector3(sx, 2.55, door.z + 1.03), _wood)
    _box(signs, Vector3(0.22, 0.3, 0.22), Vector3(door.x - 1.2, 2.3, door.z + 0.2), _glowmat)
    _layer(3, signs)
    _lod(signs, 100.0)      # S255: hanging signs, door lamps
    # walled town: a stone plinth round the back and sides, and a chimney
    var stone := Node3D.new()
    h.add_child(stone)
    var sm: Material = town._stone()
    var ix := maxf(he.x - 0.55, 1.0)
    var iz := maxf(he.y - 0.55, 1.0)
    _box(stone, Vector3(ix * 2.0, 1.2, 0.36), Vector3(c.x, 0.3, c.y - iz), sm)
    for sgn in [-1.0, 1.0]:
        _box(stone, Vector3(0.36, 1.2, iz * 2.0 - 0.6), Vector3(c.x + float(sgn) * ix, 0.3, c.y - 0.3), sm)
    var ch_h := top * 0.45 + 0.9
    var chp := Vector3(c.x + he.x * 0.42, top * 0.55 + ch_h * 0.5, c.y - he.y * 0.38)
    _box(stone, Vector3(0.9, ch_h, 0.9), chp, sm)
    _box(stone, Vector3(1.1, 0.18, 1.1), chp + Vector3(0, ch_h * 0.5, 0), sm)
    # S262: chimney smoke — a thin wisp rising from each chimney at L4+
    var chs := CPUParticles3D.new()
    chs.amount = 8
    chs.lifetime = 4.0
    chs.one_shot = false
    chs.direction = Vector3.UP
    chs.spread = 10.0
    chs.gravity = Vector3(0.25, 0.15, 0.0)
    chs.initial_velocity_min = 0.25
    chs.initial_velocity_max = 0.55
    chs.scale_amount_min = 0.3
    chs.scale_amount_max = 1.0
    chs.scale_amount_curve = null
    var chmesh := QuadMesh.new()
    chmesh.size = Vector2(0.45, 0.45)
    chs.mesh = chmesh
    var chmat := StandardMaterial3D.new()
    chmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    chmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    chmat.albedo_color = Color(0.72, 0.70, 0.68, 0.22)
    chmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    chs.material_override = chmat
    chs.position = chp + Vector3(0, ch_h * 0.5 + 0.25, 0)
    chs.visibility_range_end = 65.0
    chs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    stone.add_child(chs)
    _layer(4, stone)
    _lod(stone, 120.0)      # S255: stone plinths, chimneys
    # free city: a cloth awning above the door, in the district's livery
    var awning := Node3D.new()
    h.add_child(awning)
    var aw := _box(awning, Vector3(2.8, 0.04, 1.8),
        Vector3(door.x, 2.35, door.z + 1.0), cloth)
    aw.rotation.x = -0.12
    _box(awning, Vector3(2.9, 0.08, 0.08),
        Vector3(door.x, 2.18, door.z + 1.9), _wood)
    for sgn in [-1.0, 1.0]:
        _cyl(awning, 0.04, 0.05, 2.18,
            Vector3(door.x + sgn * 1.25, 1.09, door.z + 1.9), _wood, 6)
    _layer(5, awning)
    _lod(awning, 80.0)       # S264: door awnings
    # seat of the valley: a pennant on the ridge
    var pen := Node3D.new()
    h.add_child(pen)
    _box(pen, Vector3(0.09, 2.2, 0.09), Vector3(c.x - he.x * 0.25, top + 0.6, c.y), _wood)
    _box(pen, Vector3(1.1, 0.5, 0.04), Vector3(c.x - he.x * 0.25 + 0.58, top + 1.4, c.y), cloth)
    _layer(6, pen)
    _lod(pen, 100.0)        # S255: ridge pennants

## a staked lot: pegs, a line, cleared earth and the timber waiting for it
func _lot(plot: Dictionary) -> void:
    var bx := _shape_box(plot)
    var he: Vector2 = bx[0]
    var c: Vector2 = bx[1]
    var lot := _frame(plot)
    var hx := maxf(he.x - 0.7, 1.5)
    var hz := maxf(he.y - 0.7, 1.5)
    _box(lot, Vector3(hx * 2.0, 0.06, hz * 2.0), Vector3(c.x, 0.02, c.y), _soil)
    for sx in [-1.0, 1.0]:
        for sz in [-1.0, 1.0]:
            _box(lot, Vector3(0.12, 1.0, 0.12), Vector3(c.x + float(sx) * hx, 0.4, c.y + float(sz) * hz), _wood)
    for sz in [-1.0, 1.0]:
        _box(lot, Vector3(hx * 2.0, 0.025, 0.025), Vector3(c.x, 0.78, c.y + float(sz) * hz), _paper)
    for sx in [-1.0, 1.0]:
        _box(lot, Vector3(0.025, 0.025, hz * 2.0), Vector3(c.x + float(sx) * hx, 0.78, c.y), _paper)
    # timber stacked on two sleepers, a crate of nails
    var tp := Vector3(c.x - hx * 0.35, 0.0, c.y - hz * 0.2)
    for i in range(2):
        _box(lot, Vector3(0.25, 0.2, 1.6), tp + Vector3(-1.2 + 2.4 * float(i), 0.1, 0), _wood)
    for r in range(3):
        for k in range(3 - r):
            _box(lot, Vector3(3.4, 0.24, 0.24), tp + Vector3(0, 0.32 + 0.24 * float(r), -0.3 + 0.27 * float(k) + 0.13 * float(r)), _wood)
    _prop(lot, PROPS, "Crate_Wooden", Vector3(c.x + hx * 0.45, 0.0, c.y + hz * 0.3), 0.4, 1.3)
    _lod(lot, 80.0)            # S255: staked lots (pegs, timber, crate)
    _lots.append([plot, lot])

## ---------------------------------------------------------------- new buildings
func _pick_specials() -> void:
    var used := {}
    var lm: Dictionary = town.landmarks
    var near := func(key: String) -> Vector3:
        return (lm[key][0] as Vector3) if lm.has(key) else Vector3.ZERO
    _special("market_hall", func(p: Dictionary) -> float: return town._dist_to_market(p["pos"]), used)
    var bar: Vector3 = near.call("lm_barracks")
    _special("stables", func(p: Dictionary) -> float: return (p["pos"] as Vector3).distance_to(bar), used)
    var hall: Vector3 = near.call("lm_hall")
    _special("guild", func(p: Dictionary) -> float: return (p["pos"] as Vector3).distance_to(hall), used)
    _special("bathhouse", func(p: Dictionary) -> float:
        var q: Vector3 = p["pos"]
        return town.river_dist(q.x, q.z), used)
    var chap: Vector3 = near.call("lm_chapel")
    _special("mage_tower", func(p: Dictionary) -> float: return (p["pos"] as Vector3).distance_to(chap), used)

func _special(key: String, score: Callable, used: Dictionary) -> void:
    var best: Dictionary = {}
    var bs := INF
    for plot in houses:
        if plot.has("back") or used.has(plot["cell"]) or int(plot["grow"]) > int(UNLOCK[key]):
            continue
        var he: Vector2 = _shape_box(plot)[0]
        if minf(he.x, he.y) < 3.2:
            continue
        var s: float = score.call(plot)
        if s < bs:
            bs = s
            best = plot
    if best.is_empty():
        push_warning("growth: no plot for " + key)
        return
    used[best["cell"]] = true
    var nd := _frame(best)
    nd.name = key
    nd.visible = false
    # S217: try the tier-1 art mesh first (the building just appeared); fall back to
    # base mesh, then procedural. town.tiers is NULL here (growth.setup runs before
    # _tiers_ready), so we use the naming convention directly.
    var _loaded_mesh := ""
    var _mesh_node: Node3D = null
    var _base := "res://assets/buildings/"
    for candidate in [_base + "town_%s_t1.glb" % key, _base + "town_%s.glb" % key]:
        if FileAccess.file_exists(candidate + ".import") and ResourceLoader.exists(candidate):
            var sc: PackedScene = load(candidate)
            if sc != null:
                _mesh_node = sc.instantiate()
                nd.add_child(_mesh_node)
                var lv_str: String = String(town.livery_of.get(best["district"], "red"))
                town._dress(_mesh_node, lv_str)
                _loaded_mesh = candidate
                break
    if _loaded_mesh == "":
        match key:
            "market_hall":
                _market_hall(nd, best)
            "stables":
                _stables(nd, best)
            "guild":
                _guild(nd, best)
            "bathhouse":
                _bathhouse(nd, best)
            "mage_tower":
                _mage_tower(nd, best)
    specials[key] = {"plot": best, "node": nd, "mesh": _loaded_mesh, "tier_mesh": _mesh_node}

## S217: swap a special building's art mesh to path (or restore procedural when "").
## Returns 1 on success, 0 when already at that path, -1 on load failure.
func swap_special_mesh(key: String, path: String) -> int:
    if not specials.has(key):
        return -1
    var info: Dictionary = specials[key]
    if String(info.get("mesh", "")) == path:
        return 0
    var nd = info.get("node", null)
    if not (is_instance_valid(nd) and nd is Node3D):
        return -1
    var ps = load(path) if path != "" else null
    if path != "" and not (ps is PackedScene):
        return -1
    var old = info.get("tier_mesh", null)
    if is_instance_valid(old):
        (old as Node).queue_free()
    info["tier_mesh"] = null
    # hide/show base children (procedural geometry or the founding mesh)
    for c in (nd as Node3D).get_children():
        if c is Node3D and c != old:
            (c as Node3D).visible = path == ""
    if path != "":
        var mi: Node3D = (ps as PackedScene).instantiate()
        (nd as Node3D).add_child(mi)
        var plot: Dictionary = info.get("plot", {})
        town._dress(mi, String(town.livery_of.get(plot.get("district", ""), "red")))
        info["tier_mesh"] = mi
    info["mesh"] = path
    return 1

var _roofs := {}
## the district's roof tiles, laid world-triplanar: a PrismMesh's own UVs
## stretch the tiles across the whole slope
func _roof_mat(plot: Dictionary) -> Material:
    var lv := String(town.livery_of.get(plot["district"], "red"))
    if _roofs.has(lv):
        return _roofs[lv]
    var m = town._roof.get(lv)
    if m == null:
        return town._stone()
    var d := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
    d.uv1_triplanar = true
    d.uv1_world_triplanar = true
    d.uv1_scale = Vector3(0.45, 0.45, 0.45)
    _roofs[lv] = d
    return d

## an open hall on stone pillars, stalls under its roof
func _market_hall(nd: Node3D, plot: Dictionary) -> void:
    var bx := _shape_box(plot)
    var he: Vector2 = bx[0]
    var c: Vector2 = bx[1]
    var hx := he.x * 0.9
    var hz := he.y * 0.9
    var sm: Material = town._stone()
    _box(nd, Vector3(hx * 2.0, 0.3, hz * 2.0), Vector3(c.x, 0.05, c.y), sm)
    for px in [-1.0, 0.0, 1.0]:
        for pz in [-1.0, 1.0]:
            _box(nd, Vector3(0.55, 3.6, 0.55), Vector3(c.x + float(px) * (hx - 0.4), 1.9, c.y + float(pz) * (hz - 0.4)), sm)
    for pz in [-1.0, 1.0]:
        _box(nd, Vector3(hx * 2.0, 0.4, 0.45), Vector3(c.x, 3.85, c.y + float(pz) * (hz - 0.4)), _wood)
    for px in [-1.0, 1.0]:
        _box(nd, Vector3(0.45, 0.4, hz * 2.0), Vector3(c.x + float(px) * (hx - 0.4), 3.85, c.y), _wood)
    var roof := MeshInstance3D.new()
    var pm := PrismMesh.new()
    pm.size = Vector3(hx * 2.0 + 0.9, 2.6, hz * 2.0 + 0.9)
    roof.mesh = pm
    roof.material_override = _roof_mat(plot)
    roof.position = Vector3(c.x, 4.05 + 1.3, c.y)
    nd.add_child(roof)
    for sgn in [-1.0, 1.0]:
        _prop(nd, PROPS, "Stall_Empty", Vector3(c.x + float(sgn) * hx * 0.45, 0.2, c.y + 0.6), 0.0, 1.45)
    _prop(nd, PROPS, "Barrel_Apples", Vector3(c.x - hx * 0.15, 0.2, c.y - hz * 0.5), 0.0, 1.45)
    _prop(nd, PROPS, "FarmCrate_Apple", Vector3(c.x + hx * 0.2, 0.2, c.y - hz * 0.55), 0.3, 1.45)
    _prop(nd, PROPS, "FarmCrate_Carrot", Vector3(c.x + hx * 0.55, 0.2, c.y - hz * 0.4), -0.2, 1.45)
    _prop(nd, PROPS, "Stall_Cart_Empty", Vector3(c.x - hx * 0.6, 0.2, c.y - hz * 0.45), 0.5, 1.45)
    _label(nd, NAMES["market_hall"], Vector3(c.x, 4.75, c.y + hz + 0.5), 60)

## a long timber barn, open to the street, a horse in each stall
func _stables(nd: Node3D, plot: Dictionary) -> void:
    var bx := _shape_box(plot)
    var he: Vector2 = bx[0]
    var c: Vector2 = bx[1]
    var hx := he.x * 0.9
    var hz := he.y * 0.85
    _box(nd, Vector3(hx * 2.0, 0.12, hz * 2.0), Vector3(c.x, 0.04, c.y), _soil)
    _box(nd, Vector3(hx * 2.0, 3.2, 0.3), Vector3(c.x, 1.5, c.y - hz), _wood)
    for sgn in [-1.0, 1.0]:
        _box(nd, Vector3(0.3, 3.2, hz * 2.0), Vector3(c.x + float(sgn) * hx, 1.5, c.y), _wood)
    var stalls := maxi(2, int(hx * 2.0 / 3.2))
    var w := hx * 2.0 / float(stalls)
    for i in range(stalls + 1):
        var x := c.x - hx + w * float(i)
        _box(nd, Vector3(0.28, 3.2, 0.28), Vector3(x, 1.5, c.y + hz - 0.15), _wood)
        if i > 0 and i < stalls:
            _box(nd, Vector3(0.14, 1.5, hz * 1.2), Vector3(x, 0.75, c.y - hz * 0.4), _wood)
    _box(nd, Vector3(hx * 2.0, 0.35, 0.35), Vector3(c.x, 3.1, c.y + hz - 0.15), _wood)
    var roof := MeshInstance3D.new()
    var pm := PrismMesh.new()
    pm.size = Vector3(hz * 2.0 + 1.2, 2.2, hx * 2.0 + 0.8)
    roof.mesh = pm
    roof.rotation.y = PI * 0.5
    roof.material_override = _roof_mat(plot)
    roof.position = Vector3(c.x, 3.25 + 1.1, c.y + 0.2)
    nd.add_child(roof)
    for i in range(stalls):
        if i % 2 == 1 and stalls > 2:
            continue
        var hp := Vector3(c.x - hx + w * (float(i) + 0.5), 0.1, c.y + hz * 0.5)
        var horse := _prop(nd, HORSE, "Horse", hp, 0.0, HORSE_SCALE)
        if horse:
            horse.name = "StableHorse"
            horse.rotation.y = PI * (0.5 if i % 4 == 0 else -0.5)    # stood side-on in the stall
            var hap := Rig.find(horse)          # D17a: idling in the stall, not frozen in the bind pose
            if hap:
                Rig.prep(hap)
                Rig.play(hap, "Idle", 0.0)
                hap.seek(randf() * 2.0, true)
    for i in range(stalls):
        _prop(nd, PROPS, "FarmCrate_Empty", Vector3(c.x - hx + w * (float(i) + 0.5) + w * 0.3, 0.1, c.y - hz + 0.6), 0.0, 1.3)
    _prop(nd, PROPS, "Bucket_Wooden_1", Vector3(c.x + hx - 0.8, 0.1, c.y + hz - 0.9), 0.0, 1.45)
    _box(nd, Vector3(hx * 1.2, 0.8, 0.08), Vector3(c.x, 3.85, c.y + hz + 0.05), _wood)
    _label(nd, NAMES["stables"], Vector3(c.x, 3.85, c.y + hz + 0.12), 54)

## the house stays, raised high: guild banners, a notice board, a hung sign
func _guild(nd: Node3D, plot: Dictionary) -> void:
    var bx := _shape_box(plot)
    var he: Vector2 = bx[0]
    var c: Vector2 = bx[1]
    var lv := String(town.livery_of.get(plot["district"], "red"))
    var cloth := StandardMaterial3D.new()
    cloth.albedo_color = LIVERY_BANNER.get(lv, Color(0.6, 0.2, 0.15))
    var gold := StandardMaterial3D.new()
    gold.albedo_color = Color(0.85, 0.66, 0.22)
    gold.metallic = 0.7
    var fz := c.y + he.y + 0.25
    for sgn in [-1.0, 1.0]:
        var x := c.x + float(sgn) * (he.x - 0.4)
        _box(nd, Vector3(0.16, 7.5, 0.16), Vector3(x, 3.75, fz), _wood)
        _box(nd, Vector3(1.3, 3.2, 0.06), Vector3(x, 5.4, fz + 0.12), cloth)
        _box(nd, Vector3(1.4, 0.12, 0.1), Vector3(x, 7.05, fz + 0.12), gold)
    var sh := String(plot.get("shape", "a"))
    var door: Vector3 = town._house_door.get(sh, Vector3(c.x, 0.0, c.y + he.y))
    _box(nd, Vector3(3.6, 0.8, 0.1), Vector3(door.x, 3.75, door.z + 0.35), _wood)
    _label(nd, NAMES["guild"], Vector3(door.x, 3.75, door.z + 0.42), 46)
    # the notice board where the deep's work is pinned
    var bp := Vector3(door.x - 2.6, 0.0, door.z + 0.9)
    for sgn in [-1.0, 1.0]:
        _box(nd, Vector3(0.12, 2.0, 0.12), bp + Vector3(float(sgn) * 0.8, 1.0, 0), _wood)
    _box(nd, Vector3(1.8, 1.1, 0.08), bp + Vector3(0, 1.45, 0), _wood)
    for i in range(5):
        _box(nd, Vector3(0.32, 0.4, 0.02), bp + Vector3(-0.6 + 0.3 * float(i), 1.45 + 0.18 * float(i % 2) - 0.08, 0.06), _paper)
    _prop(nd, PROPS, "WeaponStand", Vector3(door.x + 2.6, 0.0, door.z + 0.9), 0.0, 1.45)

## stone walls, a copper dome, steam
func _bathhouse(nd: Node3D, plot: Dictionary) -> void:
    var bx := _shape_box(plot)
    var he: Vector2 = bx[0]
    var c: Vector2 = bx[1]
    var hx := he.x * 0.85
    var hz := he.y * 0.82
    var sm: Material = town._stone()
    _box(nd, Vector3(hx * 2.0, 3.4, hz * 2.0), Vector3(c.x, 1.5, c.y), sm)
    _box(nd, Vector3(hx * 2.0 + 0.4, 0.3, hz * 2.0 + 0.4), Vector3(c.x, 3.3, c.y), sm)
    var r := minf(hx, hz) * 0.72
    var dome := MeshInstance3D.new()
    var sp := SphereMesh.new()
    sp.radius = r
    sp.height = r
    sp.is_hemisphere = true
    dome.mesh = sp
    dome.material_override = _copper
    dome.position = Vector3(c.x, 3.45, c.y)
    nd.add_child(dome)
    _cyl(nd, 0.25, 0.3, 0.9, Vector3(c.x, 3.45 + r + 0.3, c.y), _copper, 8)
    # the door, two lamps, a low step
    var fz := c.y + hz
    _box(nd, Vector3(1.6, 2.3, 0.12), Vector3(c.x, 1.15, fz + 0.02), _dark)
    _box(nd, Vector3(2.4, 0.2, 0.8), Vector3(c.x, 0.1, fz + 0.4), sm)
    for sgn in [-1.0, 1.0]:
        _box(nd, Vector3(0.25, 0.35, 0.25), Vector3(c.x + float(sgn) * 1.25, 2.2, fz + 0.15), _glowmat)
    # small vents with steam rising off the roof
    for v in [Vector3(-hx * 0.65, 0, -hz * 0.6), Vector3(hx * 0.65, 0, -hz * 0.55), Vector3(0, 0, -hz * 0.75)]:
        var vp := Vector3(c.x, 3.6, c.y) + (v as Vector3)
        _box(nd, Vector3(0.5, 0.5, 0.5), vp, sm)
        var steam := CPUParticles3D.new()
        steam.amount = 14
        steam.lifetime = 3.5
        steam.direction = Vector3.UP
        steam.spread = 18.0
        steam.gravity = Vector3(0.15, 0.35, 0.0)
        steam.initial_velocity_min = 0.4
        steam.initial_velocity_max = 0.8
        steam.scale_amount_min = 0.6
        steam.scale_amount_max = 1.4
        var pm := SphereMesh.new()
        pm.radius = 0.35
        pm.height = 0.7
        pm.radial_segments = 8
        pm.rings = 4
        var smat := StandardMaterial3D.new()
        smat.albedo_color = Color(0.95, 0.95, 0.95, 0.28)
        smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        pm.material = smat
        steam.mesh = pm
        steam.position = vp + Vector3(0, 0.3, 0)
        nd.add_child(steam)
    _label(nd, NAMES["bathhouse"], Vector3(c.x, 2.85, fz + 0.1), 50)

## a round stone tower, a tiled cap, windows that burn violet
func _mage_tower(nd: Node3D, plot: Dictionary) -> void:
    var bx := _shape_box(plot)
    var he: Vector2 = bx[0]
    var c: Vector2 = bx[1]
    var r := clampf(minf(he.x, he.y) * 0.72, 2.4, 4.4)
    var hgt := 17.0
    var sm: Material = town._stone()
    _cyl(nd, r + 0.45, r + 0.6, 1.4, Vector3(c.x, 0.4, c.y), sm, 20)
    _cyl(nd, r, r + 0.15, hgt, Vector3(c.x, hgt * 0.5, c.y), sm, 20)
    for y in [hgt * 0.36, hgt * 0.7, hgt - 0.2]:
        _cyl(nd, r + 0.2, r + 0.2, 0.4, Vector3(c.x, float(y), c.y), sm, 20)
    for y in [hgt * 0.52, hgt * 0.84]:
        for k in range(4):
            var a := TAU * float(k) / 4.0 + (0.4 if y > hgt * 0.6 else 0.0)
            var wp := Vector3(c.x + sin(a) * (r + 0.02), float(y), c.y + cos(a) * (r + 0.02))
            _box(nd, Vector3(0.55, 1.2, 0.2), wp, _arcane, a)
    # the cap: MegaKit's round tiled tower roof, fitted to the drum
    var cap := _prop(nd, MKPROPS, "Roof_Tower_RoundTiles", Vector3.ZERO, 0.0, 1.0)
    if cap:
        var ab := AABB()
        var first := true
        for m in cap.find_children("*", "MeshInstance3D", true, false):
            var mi := m as MeshInstance3D
            var a2: AABB = mi.transform * mi.get_aabb()
            ab = a2 if first else ab.merge(a2)
            first = false
        var k2 := (r * 2.0 + 1.2) / maxf(ab.size.x, 0.1)
        cap.scale = Vector3.ONE * k2
        cap.position = Vector3(c.x - ab.get_center().x * k2, hgt - ab.position.y * k2, c.y - ab.get_center().z * k2)
        for m in cap.find_children("*", "MeshInstance3D", true, false):
            (m as MeshInstance3D).material_override = _roof_mat(plot)
    else:
        _cyl(nd, 0.05, r + 0.8, 5.0, Vector3(c.x, hgt + 2.5, c.y), _roof_mat(plot), 20)
    # a crystal turning slowly over the cap, and its light
    var crystal := MeshInstance3D.new()
    var pm := PrismMesh.new()
    pm.size = Vector3(0.7, 1.4, 0.7)
    crystal.mesh = pm
    crystal.material_override = _arcane
    crystal.position = Vector3(c.x, hgt + r * 1.6 + 2.0, c.y)
    crystal.name = "TowerCrystal"
    nd.add_child(crystal)
    var tw := crystal.create_tween().set_loops()
    tw.tween_property(crystal, "rotation:y", TAU, 6.0).from(0.0)
    var l := OmniLight3D.new()
    l.light_color = Color(0.70, 0.50, 1.0)
    l.light_energy = 2.2
    l.omni_range = 16.0
    l.position = crystal.position
    nd.add_child(l)
    # door
    _box(nd, Vector3(1.4, 2.4, 0.3), Vector3(c.x, 1.3, c.y + r + 0.05), _dark)
    _box(nd, Vector3(0.22, 0.3, 0.22), Vector3(c.x - 1.0, 2.4, c.y + r + 0.25), _arcane)
    _label(nd, NAMES["mage_tower"], Vector3(c.x, 3.1, c.y + r + 0.3), 50, Color(0.85, 0.75, 1.0))



## D-S252: street lanterns along main roads from level 3 (market town)
func _street_lanterns() -> void:
    ## S299: load tiered GLB meshes instead of procedural geometry.
    ## Art: street_lantern_t{1,2,3}.glb (origin at post foot, front +Z faces
    ## the street so the arm overhangs the road). Tier selected by economy level
    ## via _econ_to_tier() and _TIER_AT [1,5,9]. Nodes tracked in _lantern_nodes
    ## for tier swapping when economy advances.
    var segs: Array = town._road_segs
    if segs.is_empty():
        return
    var init_tier := maxi(_econ_to_tier(_econ_level), 1)
    var sc: PackedScene = _load_lantern(init_tier)
    if sc == null:
        return
    _lantern_tier = init_tier
    var step := 7          # every 7th segment ~ 14 m
    var side := 1.0
    var count := 0
    for seg in segs:
        var hw: float = float(seg[2])
        if hw < 3.0:
            continue
        if count % step == 0:
            var a: Vector3 = seg[0] as Vector3
            var b: Vector3 = seg[1] as Vector3
            var mid := (a + b) * 0.5
            var d := (b - a)
            if d.length_squared() < 0.01:
                count += 1
                continue
            d = d.normalized()
            var perp := Vector3(-d.z, 0.0, d.x)
            var off := hw + 0.6
            var lx := mid.x + perp.x * side * off
            var lz := mid.z + perp.z * side * off
            var nd := Node3D.new()
            nd.position = Vector3(lx, town.height_at(lx, lz), lz)
            nd.rotation.y = atan2(-perp.x * side, -perp.z * side)
            add_child(nd)
            var mi: Node3D = sc.instantiate()
            nd.add_child(mi)
            # warm light beside the lantern head - daylight.gd picks this up
            var l := OmniLight3D.new()
            l.light_color = Color(1.0, 0.82, 0.55)
            l.light_energy = 1.3
            l.omni_range = 8.0
            l.position = Vector3(0, 2.7, 0.6)
            l.distance_fade_enabled = true
            l.distance_fade_begin = 50.0
            l.distance_fade_length = 10.0
            nd.add_child(l)
            _lantern_nodes.append({nd = nd, mesh = mi})
            _layer(3, nd)
            side *= -1.0
        count += 1

func _load_lantern(tier: int) -> PackedScene:
    var path := _LANTERN_GLB % tier
    if FileAccess.file_exists(path + ".import") and ResourceLoader.exists(path):
        return load(path)
    return null

## S299: swap every placed lantern to a new tier mesh.
func _update_lantern_tier(new_tier: int) -> void:
    if new_tier < 1 or new_tier == _lantern_tier:
        return
    var sc: PackedScene = _load_lantern(new_tier)
    if sc == null:
        return
    _lantern_tier = new_tier
    for entry in _lantern_nodes:
        var nd: Node3D = entry["nd"] as Node3D
        if not is_instance_valid(nd):
            continue
        var old_mesh: Node3D = entry["mesh"] as Node3D
        if is_instance_valid(old_mesh):
            old_mesh.queue_free()
        var mi: Node3D = sc.instantiate()
        nd.add_child(mi)
        entry["mesh"] = mi


## S312: swap all special building meshes to the new decorative tier.
## Follows the same _econ_to_tier / _TIER_AT pattern as street lanterns.
func _update_building_tiers(new_tier: int) -> void:
    if new_tier < 1 or new_tier == _building_tier:
        return
    _building_tier = new_tier
    var bld := "res://assets/buildings/"
    for key in specials:
        var path := bld + "town_%s_t%d.glb" % [key, new_tier]
        if not ResourceLoader.exists(path):
            # S312: handle naming variants (e.g. market_hall -> markethall)
            var alt := bld + "town_%s_t%d.glb" % [key.replace("_", ""), new_tier]
            if ResourceLoader.exists(alt):
                path = alt
            else:
                continue
        swap_special_mesh(key, path)


## S263: street banners along main roads at L5+ (free city)
## livery-coloured cloth on wooden poles, alternating sides ~20 m apart
func _street_banners() -> void:
    var segs: Array = town._road_segs
    if segs.is_empty():
        return
    var step := 10          # every 10th segment ~ 20 m
    var side := 1.0
    var count := 0
    var colors := LIVERY_BANNER.values()
    var ci := 0
    for seg in segs:
        var hw: float = float(seg[2])
        if hw < 3.0:
            continue
        if count % step == 0:
            var a: Vector3 = seg[0] as Vector3
            var b: Vector3 = seg[1] as Vector3
            var mid := (a + b) * 0.5
            var d := (b - a)
            if d.length_squared() < 0.01:
                count += 1
                continue
            d = d.normalized()
            var perp := Vector3(-d.z, 0.0, d.x)
            var off := hw + 0.6
            var bx := mid.x + perp.x * side * off
            var bz := mid.z + perp.z * side * off
            var nd := Node3D.new()
            nd.position = Vector3(bx, town.height_at(bx, bz), bz)
            nd.rotation.y = atan2(d.x, d.z)
            add_child(nd)
            # wooden pole
            _cyl(nd, 0.06, 0.08, 4.8, Vector3(0, 2.4, 0), _wood, 8)
            # finial cap
            _box(nd, Vector3(0.2, 0.14, 0.2), Vector3(0, 4.85, 0), _dark)
            # crossbar the banner hangs from
            _box(nd, Vector3(0.06, 0.06, 1.1), Vector3(0, 4.3, 0), _wood)
            # cloth banner — hangs from the crossbar, both faces rendered
            var cloth := StandardMaterial3D.new()
            cloth.albedo_color = colors[ci % colors.size()]
            cloth.roughness = 0.9
            cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
            _box(nd, Vector3(0.04, 1.8, 0.85), Vector3(0, 3.35, 0), cloth)
            _lod(nd, 100.0)
            _layer(5, nd)
            side *= -1.0
            ci += 1
        count += 1


## S265: market vendor carts and barrel clusters along main roads at L3+ (market town).
## Stall carts with produce barrels make the roads look busy once trade arrives.
## Placed every ~30 m on alternating sides, offset from lanterns and banners.
func _market_carts() -> void:
    var segs: Array = town._road_segs
    if segs.is_empty():
        return
    var step := 15          # every 15th segment ~ 30 m
    var side := -1.0        # opposite start to lanterns
    var count := 0
    var variant := 0
    for seg in segs:
        var hw: float = float(seg[2])
        if hw < 3.0:
            continue
        if count % step == 0:
            var a: Vector3 = seg[0] as Vector3
            var b: Vector3 = seg[1] as Vector3
            var mid := (a + b) * 0.5
            var d := (b - a)
            if d.length_squared() < 0.01:
                count += 1
                continue
            d = d.normalized()
            var perp := Vector3(-d.z, 0.0, d.x)
            var off := hw + 1.2
            var cx := mid.x + perp.x * side * off
            var cz := mid.z + perp.z * side * off
            var nd := Node3D.new()
            nd.position = Vector3(cx, town.height_at(cx, cz), cz)
            nd.rotation.y = atan2(d.x, d.z) + (0.15 if side > 0 else -0.15)
            add_child(nd)
            match variant % 3:
                0:
                    # a stall cart with a barrel beside it
                    _prop(nd, PROPS, "Stall_Cart_Empty", Vector3(0, 0, 0), 0.0, 1.3)
                    _prop(nd, PROPS, "Barrel", Vector3(1.6, 0, 0.3), 0.2, 1.3)
                1:
                    # barrel cluster with a farm crate
                    _prop(nd, PROPS, "Barrel", Vector3(0, 0, 0), 0.0, 1.3)
                    _prop(nd, PROPS, "Barrel_Apples", Vector3(0.75, 0, 0.2), 0.5, 1.3)
                    _prop(nd, PROPS, "FarmCrate_Carrot", Vector3(-0.6, 0, 0.5), -0.3, 1.3)
                2:
                    # a stall with produce crates
                    _prop(nd, PROPS, "Stall_Empty", Vector3(0, 0, 0), 0.0, 1.35)
                    _prop(nd, PROPS, "FarmCrate_Apple", Vector3(-1.2, 0, 0.3), 0.1, 1.3)
                    _prop(nd, PROPS, "Bucket_Wooden_1", Vector3(1.3, 0, 0.4), -0.4, 1.3)
            _lod(nd, 80.0)
            _layer(3, nd)
            side *= -1.0
            variant += 1
        count += 1


## ---------------------------------------------------------------- D31a scaffolding
func _process(delta: float) -> void:
    if _scaffolds.is_empty():
        return
    var now := float(Time.get_ticks_msec()) * 0.001
    var keep: Array = []
    var removed_kinds := {}
    for s in _scaffolds:
        if now >= float(s["until"]):
            var nd: Node = s["node"]
            if is_instance_valid(nd):
                nd.queue_free()
            var k: String = s.get("kind", "")
            if k != "":
                removed_kinds[k] = true
        else:
            keep.append(s)
    _scaffolds = keep
    # S289: per-kind "down" crier text from C-363 town_scaffolds
    for k in removed_kinds:
        var still := false
        for s in keep:
            if s.get("kind", "") == k:
                still = true
                break
        if not still:
            var line := _scaffold_line(k, "down")
            if line != "" and town != null:
                (town.feed as Array).append(line)
                if town.has_method("tag_feed"): town.tag_feed("growth")

func _ensure_scaffold_parent() -> Node3D:
    if _scaffold_parent == null or not is_instance_valid(_scaffold_parent):
        _scaffold_parent = Node3D.new()
        _scaffold_parent.name = "Scaffolds"
        add_child(_scaffold_parent)
    return _scaffold_parent

func _raise_scaffold_plot(plot: Dictionary, kind: String) -> void:
    if plot == null or not (plot is Dictionary):
        return
    if not plot.has("pos"):
        return
    var bx := _shape_box(plot)
    var he: Vector2 = bx[0]
    var top: float = float(bx[2])
    var p: Vector3 = plot["pos"]
    var yaw: float = float(plot.get("yaw", 0.0))
    _raise_scaffold_at(Vector3(p.x, town.height_at(p.x, p.z), p.z), yaw, he, top, kind)

func _raise_scaffold_at(origin: Vector3, yaw: float, extent: Vector2, top: float, kind: String) -> void:
    var parent := _ensure_scaffold_parent()
    var nd := Node3D.new()
    nd.name = "Scaffold_" + kind
    nd.position = origin
    nd.rotation.y = yaw
    parent.add_child(nd)
    var hx := maxf(extent.x + 0.35, 1.8)
    var hz := maxf(extent.y + 0.35, 1.8)
    var h := maxf(top * 0.95, 2.6)
    # 4 corner poles
    for sx in [-1.0, 1.0]:
        for sz in [-1.0, 1.0]:
            _cyl(nd, 0.07, 0.07, h, Vector3(sx * hx, h * 0.5, sz * hz), _wood, 6)
    # 2 plank layers around the perimeter (front and back + sides, thin boxes)
    for ring_h in [h * 0.33, h * 0.70]:
        for sz in [-1.0, 1.0]:
            _box(nd, Vector3(hx * 2.0, 0.12, 0.28), Vector3(0.0, ring_h, sz * hz), _wood)
        for sx in [-1.0, 1.0]:
            _box(nd, Vector3(0.28, 0.12, hz * 2.0), Vector3(sx * hx, ring_h, 0.0), _wood)
    # a diagonal brace on each long side (just a thin box rotated a touch; stays axis-aligned to keep it cheap)
    for sz in [-1.0, 1.0]:
        var br := _box(nd, Vector3(hx * 1.4, 0.08, 0.18), Vector3(0.0, h * 0.5, sz * hz), _wood)
        br.rotation.z = 0.35 * sz
    # FX-22-parallel (Dec 13): previously this placed a 0.6x0.35 cloth pennant
    # floating 1.1m above the scaffold top (about where a roof should be),
    # which read as a "mystery floating thing" above unfinished plots on
    # Mr E's stream test. Now the crosspole is half-height and sits ON the
    # scaffold rather than above it, and the pennant is a quarter of its
    # former size and tucked against the crosspole. Still visible at a glance
    # for "there's construction here" but no longer floating in roof-space.
    _cyl(nd, 0.05, 0.05, 0.5, Vector3(0.0, h + 0.25, 0.0), _wood, 6)
    var cloth := StandardMaterial3D.new()
    cloth.albedo_color = Color(0.85, 0.70, 0.22)
    cloth.roughness = 0.9
    _box(nd, Vector3(0.28, 0.16, 0.03), Vector3(0.15, h + 0.4, 0.0), cloth)
    # a stack of planks on the ground (the builder's pile)
    for i in range(3):
        _box(nd, Vector3(1.6, 0.08, 0.26), Vector3(hx * 0.6, 0.06 + 0.1 * i, hz * 0.4), _wood)
    var until := float(Time.get_ticks_msec()) * 0.001 + SCAFFOLD_LIFE
    _scaffolds.append({"node": nd, "until": until, "kind": kind})

func active_scaffolds() -> int:
    var n := 0
    for s in _scaffolds:
        if is_instance_valid(s["node"]):
            n += 1
    return n

## S289: lazy-load town_scaffolds from lore_lines.json (C-363 content).
## Scaffold-tier crier text and per-kind up/down lines.
func _scaffold_text_ready() -> bool:
    if not _scaffold_text.is_empty():
        return true
    if _scaffold_text_tried:
        return false
    _scaffold_text_tried = true
    var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
    if f:
        var d = JSON.parse_string(f.get_as_text())
        if d is Dictionary:
            var ts = (d as Dictionary).get("town_scaffolds")
            if ts is Dictionary:
                _scaffold_text = ts as Dictionary
    return not _scaffold_text.is_empty()

## S289: pick a random "up" or "down" line for the given scaffold kind.
func _scaffold_line(kind: String, dir: String) -> String:
    if not _scaffold_text_ready():
        return ""
    var kinds = _scaffold_text.get("kinds", {})
    if not (kinds is Dictionary) or not (kinds as Dictionary).has(kind):
        return ""
    var arr = ((kinds as Dictionary)[kind] as Dictionary).get(dir, [])
    if arr is Array and not (arr as Array).is_empty():
        return String((arr as Array).pick_random())
    return ""

## S290/S291: lazy-load all 9 town_* feature texts from lore_lines.json.
## Each key has tiers[]{name, crier, plaque} used for crier lines on tier-up.
func _feature_text_ready() -> bool:
    if not _feature_text.is_empty():
        return true
    if _feature_text_tried:
        return false
    _feature_text_tried = true
    var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
    if f:
        var d = JSON.parse_string(f.get_as_text())
        if d is Dictionary:
            for key in _FEATURE_KEYS:
                var val = (d as Dictionary).get(key)
                if val is Dictionary:
                    _feature_text[key] = val as Dictionary
    return not _feature_text.is_empty()

## S290: compute the tier (1-3) for a given economy level using _TIER_AT.
## Returns 0 if below the first threshold.
func _econ_to_tier(econ_lv: int) -> int:
    var t := 0
    for threshold in _TIER_AT:
        if econ_lv >= int(threshold):
            t += 1
    return t

## S290: emit crier text for each decorative feature whose tier advanced.
## Called from show_level() after the visual layer toggle.
func _emit_feature_criers(old_econ: int, new_econ: int) -> void:
    if not _feature_text_ready():
        return
    var old_tier := _econ_to_tier(old_econ)
    var new_tier := _econ_to_tier(new_econ)
    if new_tier <= old_tier:
        return
    var feed: Array = town.feed
    for key in _FEATURE_KEYS:
        if not _feature_text.has(key):
            continue
        var data: Dictionary = _feature_text[key] as Dictionary
        var tiers = data.get("tiers", [])
        if not (tiers is Array):
            continue
        # S293: sub-feature containers (street_life, house_trim) have no direct tiers;
        # iterate their sub-features instead
        if tiers.is_empty():
            for sub_key in (data as Dictionary).keys():
                if sub_key.begins_with("_"):
                    continue
                var sub = (data as Dictionary)[sub_key]
                if sub is Dictionary and (sub as Dictionary).has("tiers"):
                    _emit_sub_crier(sub_key, (sub as Dictionary)["tiers"] as Array,
                        old_tier, new_tier, feed)
            continue
        _emit_sub_crier(key, tiers as Array, old_tier, new_tier, feed)

## S290: emit crier for one feature/sub-feature if its tier advanced.
func _emit_sub_crier(label: String, tiers: Array, old_tier: int,
        new_tier: int, feed: Array) -> void:
    # Emit crier for each newly-crossed tier (old_tier+1 .. new_tier)
    for t in range(old_tier, new_tier):
        if t < tiers.size():
            var entry = tiers[t]
            if entry is Dictionary:
                var crier = (entry as Dictionary).get("crier", "")
                if crier is String and String(crier) != "":
                    if town.has_method("chronicle_line"):
                        town.chronicle_line(String(crier), "growth")
                    else:
                        feed.append(String(crier))
                        if town.has_method("tag_feed"): town.tag_feed("growth")


# FX-25 followup: load scaffold-fallback variants once per session
var _scaffold_cache: Array = []
var _scaffold_loaded := false
func _scaffold_pool() -> Array:
    if _scaffold_loaded:
        return _scaffold_cache
    _scaffold_loaded = true
    var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
    if f:
        var parsed: Variant = JSON.parse_string(f.get_as_text())
        if parsed is Dictionary:
            var v: Variant = (parsed as Dictionary).get("economy_lines", {}).get("scaffold_fallback", [])
            if v is Array:
                _scaffold_cache = v as Array
    return _scaffold_cache
