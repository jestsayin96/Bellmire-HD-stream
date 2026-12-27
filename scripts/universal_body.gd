class_name UniversalBody
extends RefCounted

## Realistic townsfolk: a Quaternius Universal Base body in a modular outfit, one Skeleton3D
## driving body, clothes and hair, animated by the Universal Animation Library.
## The files live in assets/local_only/ubc (git-ignored), so available() is false on a
## fresh clone. See docs/UNIVERSAL_TOWNSFOLK_HANDOFF.md.

const ROOT := "res://assets/local_only/ubc/"
const BASE := ROOT + "base/Superhero_Male_FullBody.gltf"
const BASE_F := ROOT + "base/Superhero_Female_FullBody.gltf"
const SKIN_LIGHT := ROOT + "base/T_Superhero_Male_Light.png"
const SKIN_LIGHT_F := ROOT + "base/T_Superhero_Female_Light.png"
const ANIM := ROOT + "anim/UAL1_Standard.glb"
const ANIM2 := ROOT + "anim/UAL2_Standard.glb"
## our clip name -> UAL clip
const CLIPS := {"Idle": "Idle_Loop", "Walking_A": "Walk_Loop", "Walking_B": "Walk_Loop",
        "Walking_C": "Walk_Carry_Loop", "Running_B": "Jog_Fwd_Loop", "Running_A": "Sprint_Loop",
        "Idle_B": "Idle_Talking_Loop", "Interact": "Interact", "Use_Item": "Consume", "PickUp": "PickUp_Table",
        "Cheer": "Yes", "Sit_Chair_Down": "Sitting_Enter", "Sit_Chair_Idle": "Sitting_Idle_Loop",
        "Sit_Chair_StandUp": "Sitting_Exit", "Chopping": "TreeChopping_Loop", "Pickaxing": "TreeChopping_Loop",
        "Hammering": "TreeChopping_Loop", "Sawing": "Fixing_Kneeling", "Digging": "Farm_Harvest",
        "Working_A": "Interact", "Working_B": "Farm_Watering", "Working_C": "Fixing_Kneeling",
        "Holding_A": "Idle_Lantern_Loop", "Holding_B": "Idle_Talking_Loop", "Holding_C": "Idle_Lantern_Loop",
        "Hit_A": "Hit_Chest", "Death_A": "Death01", "1H_Melee_Attack_Chop": "Sword_Attack",
        "Idle_Talk": "Idle_Talking_Loop", "Idle_Arms": "Idle_FoldArms_Loop",
        "2H_Melee_Idle": "Sword_Idle",
        # heroes (item 5). No bow or two-handed-axe clip exists in UAL: the nearest stand in.
        "Hit_B": "Hit_Head", "Death_B": "Death01",
        "1H_Melee_Attack_Slice_Diagonal": "Sword_Regular_A", "1H_Melee_Attack_Slice_Horizontal": "Sword_Regular_B",
        "1H_Melee_Attack_Stab": "Sword_Regular_C", "2H_Melee_Attack_Chop": "Sword_Heavy_Combo",
        "2H_Melee_Attack_Slice": "Sword_Regular_Combo", "2H_Melee_Attack_Stab": "Sword_Dash",
        "2H_Melee_Attack_Spin": "Sword_Regular_Combo", "1H_Ranged_Shoot": "Pistol_Shoot",
        "2H_Ranged_Shoot": "Pistol_Shoot", "1H_Ranged_Aiming": "Pistol_Aim_Neutral",
        "2H_Ranged_Aiming": "Pistol_Aim_Neutral", "2H_Ranged_Reload": "Pistol_Reload", "1H_Ranged_Reload": "Pistol_Reload",
        "Spellcast_Shoot": "Spell_Simple_Shoot", "Spellcast_Raise": "Spell_Simple_Enter",
        "Spellcast_Long": "Spell_Simple_Idle_Loop", "Spellcasting": "Spell_Simple_Idle_Loop",
        "Block": "Sword_Block", "Blocking": "Idle_Shield_Loop", "Block_Attack": "Shield_OneShot",
        "Jump_Full_Short": "Jump_Start", "Unarmed_Idle": "Idle_Loop",
        "Unarmed_Melee_Attack_Punch_A": "Punch_Jab", "Unarmed_Melee_Attack_Kick": "Melee_Hook",
        "Block_Hit": "Sword_Block", "Idle_Combat": "Sword_Idle", "Running_C": "Sprint_Loop",
        "Sit_Floor_Idle": "Sitting_Idle_Loop", "Lie_Idle": "Sitting_Idle_Loop", "Chop": "TreeChopping_Loop",
        "Hammer": "TreeChopping_Loop", "Pickaxe": "TreeChopping_Loop", "Dig": "Farm_Harvest",
        "Work_B": "Farm_Watering", "Work_C": "Fixing_Kneeling"}
## Mr E 16 Dec: at true size they read small beside the chibi heroes - 125%
const SCALE := 1.25
## Walk_Loop covers 1.02 m/s where the KayKit walk Rig.GAIT_MPS is written for covers 0.8; a bigger body strides further
const STRIDE_K := 1.28 * SCALE
const GEAR := "res://assets/gear/"
const PROPS := "res://assets/props/"
const MUG := "res://addons/kaykit_character_pack_adventures/Assets/gltf/mug_full.gltf"
## the trades: outfit, Peasant colourway, cloth tint, right-hand tool, left-hand tool
const TRADES := {
    "farmer": ["Peasant", 1, Color.WHITE, GEAR + "shovel.gltf", ""],
    "miner": ["Peasant", 3, Color(0.78, 0.74, 0.70), GEAR + "pickaxe.gltf", GEAR + "lantern.gltf"],
    "lumberjack": ["Ranger", 1, Color.WHITE, GEAR + "axe.gltf", ""],
    "smith": ["Peasant", 3, Color(0.58, 0.46, 0.40), GEAR + "hammer.gltf", GEAR + "tongs.gltf"],
    "merchant": ["Peasant", 2, Color(1.25, 0.80, 0.70), GEAR + "journal_closed.gltf", ""],
    "trader": ["Ranger", 1, Color(1.30, 1.00, 0.70), GEAR + "map_rolled.gltf", ""],
    "miller": ["Peasant", 1, Color(1.28, 1.26, 1.20), PROPS + "Bag.gltf", ""],
    "innkeeper": ["Peasant", 2, Color(1.05, 0.92, 0.72), MUG, ""],
}
const HAIR_M := [["Hair_SimpleParted"], ["Hair_SimpleParted", "Hair_Beard"], ["Hair_Long"]]
const HAIR_F := [["Hair_Long"], ["Hair_Buns"]]
const HeadwearScript := preload("res://scripts/headwear.gd")
const HAIR_TINTS := [Color(0.34, 0.22, 0.13), Color(0.62, 0.30, 0.12), Color(0.12, 0.09, 0.07),
        Color(0.72, 0.56, 0.30), Color(0.45, 0.43, 0.40)]
const HAIR_TINT := Color(0.34, 0.22, 0.13)
## base-body skin that stays: head, neck, forearms and hands. The outfit replaces the rest.
const KEEP_BONES := ["Head", "neck_01", "lowerarm_", "hand_", "index_", "middle_", "ring_", "pinky_", "thumb_"]

const COLLAR_R := 0.11

static func available() -> bool:
    return ResourceLoader.exists(BASE) and ResourceLoader.exists(ANIM)

## colour 1 is the outfit as shipped; 2 and 3 are the pack's other Peasant colourways
static func build(outfit := "Male_Peasant", hair := ["Hair_SimpleParted"], light_skin := true,
        colour := 1, hair_tint := HAIR_TINT, cloth := Color.WHITE, keep: Array = []) -> Node3D:
    if not available():
        return null
    var female := outfit.begins_with("Female")
    var skin := SKIN_LIGHT_F if female else SKIN_LIGHT
    # The OUTFIT's skeleton drives everything. The outfits are cut for slimmer hips and longer
    # shins than the Superhero base, so clothes forced onto the base skeleton stand bow-legged.
    var body := (load(ROOT + "outfits/%s.gltf" % outfit) as PackedScene).instantiate() as Node3D
    var skel := _first(body, "Skeleton3D") as Skeleton3D
    for mi: MeshInstance3D in _meshes(body):
        # townsfolk go bare-headed and unarmoured: no ranger hood or pauldron
        var drop := String(mi.name).contains("Hood") or String(mi.name).contains("Pauldron")
        if drop and not keep.any(func(k): return String(mi.name).contains(k)):
            mi.get_parent().remove_child(mi)
            mi.free()
    var dye := ROOT + "outfits/T_Peasant_%d_BaseColor.png" % colour
    if colour > 1 and outfit.ends_with("Peasant") and ResourceLoader.exists(dye):
        for mi: MeshInstance3D in _meshes(body):
            _reskin(mi, load(dye))
    if cloth != Color.WHITE:
        for mi: MeshInstance3D in _meshes(body):
            _tint(mi, cloth)
    var base := (load(BASE_F if female else BASE) as PackedScene).instantiate()
    for mi: MeshInstance3D in _meshes(base):
        if String(mi.name).to_lower().begins_with("superhero"):
            _keep_head(mi)
            if light_skin and ResourceLoader.exists(skin):
                _reskin(mi, load(skin))
        elif String(mi.name).begins_with("Eyebrows"):
            _tint(mi, hair_tint)
        _move(mi, skel)
    base.free()
    for h: String in hair:
        _wear(skel, ROOT + "hair/%s.gltf" % h, hair_tint)
    _animate(body, skel, outfit)
    body.scale = Vector3.ONE * SCALE
    body.set_meta("universal", true)
    MeshMerge.watch(skel)
    return body

## ---- heroes. Plate is cut from the Ranger outfit's own surface (tools/blender/make_plate.py).
const PLATE := ROOT + "armour/%s_Plate.glb"
const HELM := GEAR + "grab3d/great-helm.glb"

static func steel() -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(0.66, 0.69, 0.74)
    m.metallic = 0.75
    m.roughness = 0.38
    return m

## the callings. cloth = dye for the Ranger cloth; pieces = our plate_*/robe/mantle/hat meshes, each with
## its colour (null = steel); keep = outfit parts townsfolk drop; helm = a CC0 helmet; metal = steel tint
const FULL := {"Breast": null, "Fauld": null, "Cuisse": null, "Greave": null, "Rerebrace": null}
const HELM_V := GEAR + "grab3d/viking-helmet.glb"
const HEROES := {
    "knight": {"cloth": Color(0.22, 0.21, 0.22), "plate": true, "cape": Color(0.62, 0.05, 0.06), "helm": HELM, "keep": ["Pauldron"]},
    "warden": {"cloth": Color(0.25, 0.30, 0.24), "plate": true, "skip": ["Cuisse"], "cape": Color(0.16, 0.26, 0.20), "helm": HELM_V, "keep": ["Pauldron"]},
    "paladin": {"cloth": Color(0.90, 0.86, 0.70), "plate": true, "metal": Color(1.0, 0.86, 0.52), "cape": Color(0.96, 0.93, 0.80), "helm": HELM, "keep": ["Pauldron"], "hair": 2},
    "barbarian": {"cloth": Color(0.44, 0.26, 0.14), "mantle": Color(0.34, 0.24, 0.15), "helm": HELM_V, "keep": ["Pauldron"], "beard": true},
    # Mr E 16 Dec: near-black read as a hole at the game camera - slate with a crimson shoulder wrap
    "rogue": {"cloth": Color(0.42, 0.47, 0.60), "mantle": Color(0.66, 0.11, 0.13), "keep": ["Hood"], "ring": Color(0.62, 0.66, 0.78)},
    "duelist": {"cloth": Color(0.50, 0.08, 0.20), "cape": Color(0.20, 0.03, 0.08), "hair": 2},
    "ranger": {"cloth": Color(0.24, 0.42, 0.16), "cape": Color(0.13, 0.26, 0.09), "keep": ["Hood"]},
    "mage": {"cloth": Color(0.16, 0.24, 0.70), "robe": Color(0.13, 0.20, 0.62), "hat": Color(0.13, 0.18, 0.55)},
    "sage": {"cloth": Color(0.55, 0.80, 0.82), "robe": Color(0.62, 0.88, 0.90), "cape": Color(0.20, 0.52, 0.56), "hair": 0, "white": true},
    "cleric": {"cloth": Color(0.95, 0.93, 0.86), "robe": Color(0.95, 0.93, 0.86), "plate": true, "skip": ["Cuisse", "Greave", "Rerebrace"], "cape": Color(0.85, 0.66, 0.18), "hair": 1},
    "necromancer": {"cloth": Color(0.24, 0.42, 0.32), "robe": Color(0.20, 0.40, 0.31), "cape": Color(0.13, 0.25, 0.19),
            "mantle": Color(0.86, 0.83, 0.70), "keep": ["Hood"], "ring": Color(0.35, 0.95, 0.55)},      # bone-white shoulders
    "druid": {"cloth": Color(0.34, 0.40, 0.16), "robe": Color(0.28, 0.32, 0.12), "mantle": Color(0.22, 0.42, 0.14), "hair": 2, "beard": true},
    "warlock": {"cloth": Color(0.36, 0.12, 0.50), "robe": Color(0.28, 0.08, 0.40), "hat": Color(0.22, 0.05, 0.32)},
    "monk": {"cloth": Color(0.95, 0.52, 0.10), "cape": Color(0.58, 0.14, 0.08), "straw": Color(0.86, 0.72, 0.38),
            "ring": Color(0.95, 0.52, 0.10)},
    "bard": {"cloth": Color(0.80, 0.14, 0.14), "cape": Color(0.92, 0.70, 0.14), "hair": 2},
}

static func _paint(col: Color, rough := 0.9) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = col
    m.roughness = rough
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    return m

static func hero(cls: String, female: bool, seed_i := 0) -> Node3D:
    var sex := "Female" if female else "Male"
    if not available() or not HEROES.has(cls) or not ResourceLoader.exists(PLATE % sex):
        return null
    var d: Dictionary = HEROES[cls]
    var keep: Array = d.get("keep", [])
    # hair even under a helm or hood: a bought hat takes the headgear off (dress)
    var cuts: Array = [HAIR_F[0]] if female else HAIR_M          # buns stood out through every hat
    var hair: Array = cuts[(int(d["hair"]) if d.has("hair") else absi(seed_i)) % cuts.size()].duplicate()
    if d.get("beard", false) and not female and not hair.has("Hair_Beard"):
        hair.append("Hair_Beard")
    var tint: Color = Color(0.80, 0.80, 0.78) if d.get("white", false) else HAIR_TINTS[(absi(seed_i) / 3) % HAIR_TINTS.size()]
    var body := build(sex + "_Ranger", hair, true, 1, tint, Color.WHITE, ["Pauldron", "Hood"])
    var sk := _first(body, "Skeleton3D") as Skeleton3D
    for mi: MeshInstance3D in _meshes(body):
        var mn := String(mi.name)
        if mn.to_lower().begins_with("superhero"):
            _keep_head(mi, true)             # full sleeves to the wrist: no bare forearm under them to poke through the elbow
        if mn.contains("Hair") and not mn.contains("Beard"):
            mi.set_meta("part", "hair")
            mi.visible = d.has("hair") or d.has("hat") or not (d.has("helm") or keep.has("Hood"))
        elif mn.contains("Hood"):
            mi.visible = keep.has("Hood")
        elif mn.contains("Pauldron"):
            mi.visible = keep.has("Pauldron")
    var metal := steel()
    if d.has("metal"):
        metal.albedo_color = d["metal"]
    var cloth: Color = d["cloth"]
    var grey := ROOT + "outfits/T_Ranger_Grey.png"
    for mi: MeshInstance3D in _meshes(body):
        var nm := String(mi.name)
        if not nm.contains("Ranger"):
            continue
        if d.get("plate", false) and (nm.contains("Pauldron") or nm.contains("Bracer") or nm.contains("KneePads") or nm.contains("Boots")):
            for s in mi.mesh.get_surface_count():
                mi.set_surface_override_material(s, metal)
        elif not nm.contains("Boots") and ResourceLoader.exists(grey):
            _reskin(mi, load(grey))
            _tint(mi, cloth)
    var part := (load(PLATE % sex) as PackedScene).instantiate()
    for mi: MeshInstance3D in _meshes(part):
        var piece := String(mi.name).trim_prefix("Plate_")
        var mat: Material = null
        if piece == "Cape":
            continue            # the cloak that hangs is built below, not cut in Blender
        elif piece == "Cape" and d.has("cape"):
            mat = _paint(d["cape"])
        elif piece == "Robe" and d.has("robe"):
            mat = _paint((d["robe"] as Color).darkened(0.28))       # it read a shade paler than the tunic, a loose cone
        elif piece == "Mantle" and d.has("mantle"):
            mat = _paint(d["mantle"], 1.0)
        elif piece == "Hat" and d.has("hat"):
            mat = _paint(d["hat"])
        elif FULL.has(piece) and d.get("plate", false) and not (d.get("skip", []) as Array).has(piece):
            mat = metal
        if piece == "Robe":
            continue            # round two: the skirt is made below, skinned to the legs (it was a rigid cone)
        _move(mi, sk)
        if piece == "Breast":
            _stiffen(mi)        # a cuirass does not bend with the shoulders (fit audit: it stretched 3.5 times)
        mi.set_meta("part", piece)
        if piece == "Rerebrace" and female:
            mi.mesh = _swollen(mi.mesh, 0.013)      # the sleeve came through it in a swing
        mi.visible = mat != null
        if mat == null:
            mat = metal if FULL.has(piece) else _paint(cloth)
        for s in mi.mesh.get_surface_count():
            mi.set_surface_override_material(s, mat)
    part.free()
    if d.has("robe"):
        var skirt := ArmourKit.skirt(sk, 0.07, 0.40, 0.6, (d["robe"] as Color).darkened(0.28), (d["robe"] as Color).darkened(0.55), 0.07, 2, 0.012 if female else 0.009)
        skirt.name = "Skirt"
        skirt.set_meta("part", "Robe")
    body.set_meta("female", female)
    _cloak(body, sk, d.get("cape", d["cloth"]), d.has("cape"))
    if d.get("plate", false) and not (d.get("skip", []) as Array).has("Cuisse"):
        _knees(sk, metal)
    body.set_meta("female", female)
    if d.has("helm"):
        var closed: bool = d["helm"] == HELM
        HeadwearScript.wear(body, sk, "great_helm" if closed else "horned_helm", Color(0.62, 0.65, 0.70), "eq_helm")
        for mi: MeshInstance3D in _meshes(body):
            var mn := String(mi.name)
            if mn.contains("Beard") and closed:
                mi.visible = false
            elif mn.contains("Hair") and not mn.contains("Beard") and not mn.contains("brow"):
                mi.visible = not closed                  # short hair shows under an open helm: no bald nape
    if d.has("straw"):
        HeadwearScript.wear(body, sk, "straw_hat", d["straw"], "eq_helm")
    if d.has("hat"):
        for mi: MeshInstance3D in _meshes(body):
            if String(mi.get_meta("part", "")) == "Hat":
                mi.visible = false
                mi.set_meta("part", "OldHat")            # the baked cone floated and let hair through
        HeadwearScript.wear(body, sk, "wizard_hat", d["hat"], "eq_wizard")
    # the pack's hood lets the crown of the head through: stand it out a finger
    for mi: MeshInstance3D in _meshes(body):
        var out_by := 0.014 if String(mi.name).contains("Hood") else (MANTLE_OUT if String(mi.get_meta("part", "")) == "Mantle" else 0.0)
        if out_by > 0.0:
            for s in mi.mesh.get_surface_count():
                var src := mi.get_active_material(s) as BaseMaterial3D
                if src:
                    var gm := src.duplicate() as BaseMaterial3D
                    gm.grow = true
                    gm.grow_amount = out_by
                    gm.cull_mode = BaseMaterial3D.CULL_DISABLED
                    mi.set_surface_override_material(s, gm)
    body.set_meta("universal", true)
    body.set_meta("class", cls)
    var named := {}
    for mi: MeshInstance3D in _meshes(body):
        if mi.has_meta("part"):
            named[String(mi.get_meta("part"))] = mi
    _skirted(_meshes(body), named)
    for mi: MeshInstance3D in _meshes(body):
        var mats: Array = []
        for s in mi.mesh.get_surface_count():
            mats.append(mi.get_surface_override_material(s))
        mi.set_meta("base_mats", mats)
        mi.set_meta("base_vis", mi.visible)
    return body

## ---- what a hero has bought. Gear's cosmetics are laid out on KayKit's bones, in KayKit's sizes.
## A "frame" is a stand-in for one of those bones: on the matching realistic bone, upright like the
## chibi one, and shrunk to these proportions, so every hat, cloak, ring and boot builds unchanged.
const FRAMES := {"chest": ["spine_03", Vector3(0.45, 0.90, 0.36)], "head": ["Head", Vector3(0.22, 0.22, 0.22)],
        "hand.l": ["hand_l", Vector3(0.5, 0.5, 0.5)], "hand.r": ["hand_r", Vector3(0.5, 0.5, 0.5)],
        "foot.l": ["foot_l", Vector3(0.45, 0.45, 0.45)], "foot.r": ["foot_r", Vector3(0.45, 0.45, 0.45)]}

static func framed(sk: Skeleton3D, bone: String) -> bool:
    return sk.find_bone(bone) < 0 and FRAMES.has(bone) and sk.find_bone("spine_03") >= 0

static func frame(sk: Skeleton3D, bone: String) -> Node3D:
    var i := sk.find_bone(String(FRAMES[bone][0]))
    var rest := sk.get_bone_global_rest(i)
    var basis := Basis.IDENTITY
    if bone.begins_with("hand."):
        # KayKit's hand: +Y from the wrist to the knuckles, +Z the back of the hand
        var side := bone.trim_prefix("hand.")
        var along := (sk.get_bone_global_rest(sk.find_bone("middle_01_" + side)).origin - rest.origin).normalized()
        var out := Vector3(signf(rest.origin.x), 0.4, 0.0)
        var back := (out - along * out.dot(along)).normalized()
        basis = Basis(along.cross(back), along, back)
    var n := Node3D.new()
    n.name = "frame"
    n.transform = rest.affine_inverse() * Transform3D(basis * Basis.from_scale(FRAMES[bone][1]), rest.origin)
    return n

## dress the body for this hero's save: armour tier, a bought cloak, a dye, a hat. Starts from the
## calling's own look every time, so taking something off undoes it.
static func dress(body: Node3D, h: Dictionary) -> void:
    if not body.has_meta("class"):
        return
    var sk := _first(body, "Skeleton3D") as Skeleton3D
    var d: Dictionary = HEROES.get(String(body.get_meta("class")), {})
    _clear(sk, "eq_ov_")       # before the meshes are listed: the old overlays are among them
    # the helms first: the list of pieces below must not hold one that is about to go
    var old := sk.get_node_or_null("eq_helm")
    if old and old.has_meta("tier"):
        old.free()
    var own_helm := sk.get_node_or_null("eq_helm_base") as Node3D
    if own_helm:                     # the calling's own helm, set aside by a tier: back on
        own_helm.name = "eq_helm"
        own_helm.visible = true
    var parts := {}
    var meshes := _meshes(body)
    for mi: MeshInstance3D in meshes:
        if not mi.has_meta("base_mats"):
            continue
        var mats: Array = mi.get_meta("base_mats")
        for s in mats.size():
            mi.set_surface_override_material(s, mats[s])
        mi.visible = bool(mi.get_meta("base_vis"))
        if mi.has_meta("part"):
            parts[String(mi.get_meta("part"))] = mi
    var cos: Dictionary = h.get("cos", {})
    var acc: Dictionary = h.get("acc", {})
    var headwear: bool = d.has("helm") or d.has("hat") or d.has("straw") or (d.get("keep", []) as Array).has("Hood")
    # ---- armour tier
    var tier := int(h.get("armour", 0))
    var piece := Gear.armour_id(h)
    var look: Dictionary = Gear.ARMOUR_LOOK[clampi(tier, 0, Gear.ARMOUR_LOOK.size() - 1)]
    if piece != "" and tier > 0:
        look = Gear.armour_piece_look(piece, tier)
    _wear_tier(body, sk, d, look, tier, piece, meshes, parts, headwear)
    _robe_tier(body, sk, d, tier if not look.is_empty() else 0, meshes, parts, Color.html(String((Roster.items().get("dyes", {}) as Dictionary).get(String(cos["dye"]), "ffffff"))) if cos.has("dye") else Color(0, 0, 0, 0))
    # ---- cloak and dye: the cape is the cloth everyone can see
    var cloth := Color(0, 0, 0, 0)
    if acc.has("cloak") and not Gear.acc_ctx(String(acc["cloak"])).is_empty():
        cloth = Gear.acc_ctx(String(acc["cloak"]))["cloth"]
    var dye := Color(0, 0, 0, 0)
    if cos.has("dye"):
        dye = Color.html(String((Roster.items().get("dyes", {}) as Dictionary).get(String(cos["dye"]), "ffffff")))
        cloth = dye
    if cloth.a > 0.0 and parts.has("Cape"):
        _cover(parts["Cape"], _cloth_mat(cloth))
    if dye.a > 0.0:
        for mi: MeshInstance3D in meshes:
            var mn := String(mi.name)
            var p := String(mi.get_meta("part", ""))
            if p == "Robe" or p == "Hat" or p == "Mantle":
                _cover(mi, _paint(dye), mi.visible)
            elif mi.visible and (FULL.has(p) or mn.contains("Ranger")) and not mn.contains("Boots"):
                for s in mi.mesh.get_surface_count():
                    var src := mi.get_active_material(s) as BaseMaterial3D
                    if src:
                        var dm := src.duplicate() as BaseMaterial3D
                        dm.albedo_color = dye.lerp(src.albedo_color, 0.25)
                        mi.set_surface_override_material(s, dm)
    # ---- a bought hat goes on a bare head: the calling's own headgear comes off
    var helm := sk.get_node_or_null("eq_helm") as Node3D
    if helm:
        helm.visible = not cos.has("hat")
    var wizard := sk.get_node_or_null("eq_wizard") as Node3D
    if wizard:
        wizard.visible = not cos.has("hat")
    if cos.has("hat"):
        for mi: MeshInstance3D in meshes:
            if String(mi.name).contains("Hood") or String(mi.get_meta("part", "")) == "Hat":
                mi.visible = false
            elif String(mi.get_meta("part", "")) == "hair":
                mi.visible = true
    _waist(body, sk, d, look, tier, parts, dye)
    _rarity(body, sk, h, tier, piece, meshes)
    _tuck(sk, meshes)
    if not look.is_empty():
        preload("res://scripts/armour_style.gd").trim(body, sk, tier, bool(look.get("robe", false)), _metal_for(tier, look, piece))

## ---- armour by tier: cloth, leather, mail, plate, engraved plate and tabard, dark scale. The calling keeps its
## own colour on its cloth; a tier is what is worn over it, never a tint over the whole body.
const STEEL_TIERS := [Color(0.50, 0.52, 0.56), Color(0.50, 0.52, 0.56), Color(0.48, 0.50, 0.55), Color(0.60, 0.63, 0.68), Color(0.74, 0.76, 0.82), Color(0.23, 0.25, 0.30)]

static func _metal_for(tier: int, look: Dictionary, piece: String) -> StandardMaterial3D:
    var col: Color = STEEL_TIERS[clampi(tier, 0, 5)]
    if piece != "" and not look.is_empty():
        col = col.lerp(look["col"], 0.3)       # a named piece shows its own colour in the metal
    var m := _paint(col, 0.42)
    m.metallic = 0.75
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    preload("res://scripts/armour_style.gd").surface(m, tier, false)
    return m

static func _wear_tier(body: Node3D, sk: Skeleton3D, d: Dictionary, look: Dictionary, tier: int, piece: String,
        meshes: Array, parts: Dictionary, headwear: bool) -> void:
    var plate := bool(d.get("plate", false))
    var robed := d.has("robe")
    var cut := String(look.get("cut", "robe" if robed else ("heavy" if plate else "light")))
    if look.is_empty():
        tier = 0
    var steel_m := _metal_for(tier, look, piece)
    var leather := _paint(Color(0.34, 0.20, 0.10), 0.8)
    preload("res://scripts/armour_style.gd").surface(leather, 1, false)
    var mail := _paint(Color(0.52, 0.55, 0.60), 0.5)
    mail.metallic = 0.65
    preload("res://scripts/armour_style.gd").surface(mail, 2, false)
    var trim := leather
    if tier == 4:
        trim = _paint(Color(0.86, 0.66, 0.28), 0.35)
        trim.metallic = 0.8
    elif tier >= 5:
        trim = _paint((d.get("cape", d["cloth"]) as Color).lightened(0.15), 0.4)
        trim.metallic = 0.5
    elif tier == 3:
        trim = _paint(Color(0.32, 0.34, 0.38), 0.4)
        trim.metallic = 0.7
    # which plates show. A plate calling starts in a padded coat and earns its steel a piece at a time.
    var show: Array = []
    if plate:
        if tier >= 1: show.append("Breast")
        if tier >= 1: show.append("Greave")
        if tier >= 2: show.append("Fauld")
        if tier >= 3: show.append_array(["Cuisse", "Rerebrace", "Kneecop_l", "Kneecop_r"])
    elif not robed:
        if tier >= 3: show.append_array(["Breast", "Fauld"])
    for p: String in FULL.keys() + ["Kneecop_l", "Kneecop_r"]:
        if parts.has(p):
            var on := show.has(p) and not (d.get("skip", []) as Array).has(p)
            _cover(parts[p], steel_m, on and p != "Breast")
    if show.has("Breast"):
        # our own smooth plate: the cut one was sculpted with a chest and stomach and read as bare muscle
        var cur := ArmourKit.cuirass(sk, meshes, bool(body.get_meta("female", false)), steel_m, trim)
        cur.name = "eq_ov_cuirass"
    for mi: MeshInstance3D in meshes:
        var mn := String(mi.name)
        if not mn.contains("Ranger") or mi.skin == null:
            continue
        if mn.contains("Pauldron"):
            _cover(mi, leather, mi.visible and tier < 2)  # leather to begin with; the layered plates take over
        elif mn.contains("Boots") and tier >= 3 and not robed:
            _cover(mi, steel_m)
        elif mn.contains("Boots") and tier < 3:
            _cover(mi, leather, mi.visible)
        elif (mn.contains("Bracer") or mn.to_lower().contains("kneepads")) and not robed:
            _cover(mi, steel_m if tier >= 3 else leather, mi.visible)
        elif not robed and cut != "robe" and (mn.contains("Arms") or mn.contains("Legs")) and tier >= (2 if plate else 3):
            _cover(mi, mail, mi.visible)                  # mail under the plate
        elif not robed and cut != "robe" and mn.contains("Body") and not mn.contains("Belts") and tier == 2:
            _cover(mi, mail, mi.visible)
    # shoulders: overlapping lames, more of them and bigger with each tier
    if tier >= 2 and not robed:
        var cloth_shoulder := not plate and tier < 3
        var size := 0.86 + 0.09 * (tier - 2)
        var lames := clampi(tier - 1, 1, 3)
        for side: String in ["l", "r"]:
            var at_bone := sk.find_bone("upperarm_" + side)
            var origin := sk.get_bone_global_rest(at_bone).origin
            var out := signf(origin.x)
            var at := _on_bone(sk, "eq_ov_shoulder_" + side, "upperarm_" + side, origin + Vector3(out * 0.028, 0.022, 0.0))
            ArmourKit.pauldron(at, out, size, lames, leather if cloth_shoulder else steel_m, trim)
    # knees from tier three
    if tier >= 3 and not robed:
        for side: String in ["l", "r"]:
            var origin := sk.get_bone_global_rest(sk.find_bone("calf_" + side)).origin
            var at := _on_bone(sk, "eq_ov_knee_" + side, "calf_" + side, origin + Vector3(0, 0.0, 0.045))
            ArmourKit.kneecop(at, 1.0, steel_m, trim)
    # a tabard in the calling's colour for the best plate; a robe's hem takes the tier's trim
    if tier >= 4 and not robed:
        var tab := ArmourKit.skirt(sk, 0.56 if tier == 4 else 0.48, 0.23, 0.15, (d.get("cape", d["cloth"]) as Color).darkened(0.15), trim.albedo_color, 0.04)
        tab.name = "eq_ov_tabard"
    # a calling that wears the closed helm earns it: an open one to tier two, the great helm, then horns
    var base_helm := sk.get_node_or_null("eq_helm") as Node3D
    if base_helm != null and d.get("helm", "") == HELM:
        var shape := "guard_helm" if tier < 3 else ("horned_helm" if tier >= 5 else "")
        if shape != "":
            base_helm.name = "eq_helm_base"
            base_helm.visible = false
            HeadwearScript.wear(body, sk, shape, Color(0.62, 0.65, 0.70), "eq_helm")
            var nh := sk.get_node_or_null("eq_helm")
            if nh:
                nh.set_meta("tier", true)
                if tier >= 1:
                    for mi: MeshInstance3D in nh.find_children("*", "MeshInstance3D", true, false):
                        mi.material_override = steel_m
                for mi: MeshInstance3D in meshes:        # a face again: hair and beard show
                    var mn := String(mi.name)
                    if mn.contains("Beard") or (mn.contains("Hair") and not mn.contains("brow")):
                        mi.visible = true
    if tier >= 3 and not headwear and cut == "heavy":
        HeadwearScript.wear(body, sk, "great_helm" if tier < 5 else "horned_helm", Color(0.62, 0.65, 0.70), "eq_helm")
        var hm := sk.get_node_or_null("eq_helm")
        if hm:
            hm.set_meta("tier", true)
            for mi: MeshInstance3D in hm.find_children("*", "MeshInstance3D", true, false):
                mi.material_override = steel_m
            for mi: MeshInstance3D in meshes:
                var mn := String(mi.name)
                if mn.contains("Beard") or (mn.contains("Hair") and not mn.contains("brow")):
                    mi.visible = false

## ---- robes by tier (27 Dec): each step changes the outline as well as the colour.
## [cloth shade (+ lighter, - darker), hem bands, skirt flare, shoulder cape drop (-1 none), collar, shoulder guards]
const ROBE_STEPS := [[], [-0.26, 1, 0.38, -1.0, 0.0, 0.0], [-0.10, 2, 0.40, 0.0, 0.0, 0.0], [-0.34, 2, 0.41, 0.06, 0.08, 0.0],
        [0.06, 3, 0.43, 0.10, 0.11, 0.9], [-0.62, 4, 0.47, 0.17, 0.18, 1.2]]

static func _robe_tier(body: Node3D, sk: Skeleton3D, d: Dictionary, tier: int, meshes: Array, parts: Dictionary, dye: Color) -> void:
    var wizard := sk.get_node_or_null("eq_wizard")
    if wizard:                                   # the hat's own colours back first
        for mi: MeshInstance3D in wizard.find_children("*", "MeshInstance3D", true, false):
            if mi.has_meta("own"):
                mi.material_override = mi.get_meta("own")
    if not d.has("robe") or not parts.has("Robe") or tier < 1:
        return
    var step: Array = ROBE_STEPS[clampi(tier, 1, 5)]
    var base: Color = d["robe"]
    var shade: float = step[0]
    var col := base.lightened(shade) if shade > 0.0 else base.darkened(-shade)
    if dye.a > 0.0:
        col = dye.darkened(maxf(0.0, -shade) * 0.5)
    var accent: Color = (d.get("ring", d.get("cape", d["cloth"])) as Color).lightened(0.35)
    var trim_col: Color = [Color.BLACK, Color(0.46, 0.29, 0.13), Color(0.60, 0.63, 0.70), Color(0.92, 0.94, 0.98), Color(0.93, 0.72, 0.24), accent][clampi(tier, 1, 5)]
    var trim := _paint(trim_col, 0.45)
    if tier >= 3:
        trim.metallic = 0.6 if tier < 5 else 0.2
    if tier >= 5:
        trim.emission_enabled = true
        trim.emission = trim_col
        trim.emission_energy_multiplier = 0.22
    var cloth := _paint(col, 0.88)
    var fresh := ArmourKit.skirt(sk, 0.07, float(step[2]), 0.6, col, trim_col, 0.07, int(step[1]), 0.012 if bool(body.get_meta("female", false)) else 0.009)
    fresh.name = "eq_ov_skirt"
    (parts["Robe"] as MeshInstance3D).visible = false
    for mi: MeshInstance3D in meshes:            # the tunic follows the skirt
        var mn := String(mi.name)
        if mn.contains("Ranger") and (mn.contains("Body") or mn.contains("Arms")) and not mn.contains("Belts"):
            for s in mi.mesh.get_surface_count():
                var src := mi.get_active_material(s) as BaseMaterial3D
                if src:
                    var m := src.duplicate() as BaseMaterial3D
                    m.albedo_color = col
                    mi.set_surface_override_material(s, m)
    var drop: float = step[3]
    if drop >= 0.0:
        var own: Color = d.get("mantle", col.darkened(0.3) if tier < 5 else col.lightened(0.12))
        var mc := _paint(own if dye.a <= 0.0 else col.darkened(0.3), 0.9)
        var mantle := ArmourKit.mantle(sk, mc, trim, drop)
        mantle.name = "eq_ov_mantle"
        if parts.has("Mantle"):
            (parts["Mantle"] as MeshInstance3D).visible = false
        var cloak := sk.get_node_or_null("Cloak/drive")
        if cloak and not cloak.has_meta("behind"):
            cloak.set_meta("behind", true)
            cloak.deep += Vector3(0.075, 0.06, 0.0)
    var high: float = step[4]
    var neck := sk.get_bone_global_rest(sk.find_bone("neck_01")).origin
    if high > 0.0:
        ArmourKit.collar(_on_bone(sk, "eq_ov_collar", "neck_01", neck + Vector3(0, -0.01, 0.0)), high, cloth, trim)
    var guard: float = step[5]
    if guard > 0.0:
        for side: String in ["l", "r"]:
            var origin := sk.get_bone_global_rest(sk.find_bone("upperarm_" + side)).origin
            var out := signf(origin.x)
            var at := _on_bone(sk, "eq_ov_shoulder_" + side, "upperarm_" + side, origin + Vector3(out * 0.045, 0.06, 0.0))
            ArmourKit.pauldron(at, out, guard, 1 if tier < 5 else 3, trim if tier < 5 else cloth, trim)
            if tier >= 5:
                for k in 3:
                    var spike := MeshInstance3D.new()
                    var cm := CylinderMesh.new()
                    cm.top_radius = 0.0
                    cm.bottom_radius = 0.028
                    cm.height = 0.17 - 0.03 * k
                    cm.radial_segments = 6
                    spike.mesh = cm
                    spike.material_override = trim
                    spike.position = Vector3(out * (0.035 + 0.04 * k), 0.12 - 0.035 * k, 0.0)
                    spike.rotation.z = -out * (0.25 + 0.28 * k)
                    at.add_child(spike)
    if wizard and tier >= 2:
        for mi: MeshInstance3D in wizard.find_children("*", "MeshInstance3D", true, false):
            var old := mi.material_override as BaseMaterial3D
            if old and old.metallic < 0.5:
                mi.set_meta("own", old)
                mi.material_override = cloth
            elif old:
                mi.set_meta("own", old)
                mi.material_override = trim

## Mr E 16 Dec: plate left black under-cloth showing from the ribs to the knees' thighs, and a robe's skirt
## started in mid-air. Armoured callings wear a tasset round the hips; robed ones are belted over the join.
static func _waist(body: Node3D, sk: Skeleton3D, d: Dictionary, look: Dictionary, tier: int, parts: Dictionary,
        dye := Color(0, 0, 0, 0)) -> void:
    _clear(sk, "eq_ov_waist")
    var hips := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin.y
    var robed: bool = parts.has("Robe") and (parts["Robe"] as MeshInstance3D).visible
    var plate := bool(d.get("plate", false))
    if not robed and not plate:
        return
    var mid := hips + (0.09 if robed else -0.02)
    var half := 0.04 if robed else 0.13
    var col := Color(0.20, 0.13, 0.08)
    var metal := 0.0
    if robed and tier >= 3:
        col = [Color(0.92, 0.94, 0.98), Color(0.93, 0.72, 0.24), (d.get("ring", d.get("cape", d["cloth"])) as Color).lightened(0.35)][clampi(tier, 3, 5) - 3]
        metal = 0.4
    if not robed and tier >= 2 and not look.is_empty():
        col = (STEEL_TIERS[clampi(tier, 0, 5)] as Color).darkened(0.15)
        metal = 0.7
    if not robed:
        if dye.a > 0.0:
            col = dye.lerp(col, 0.25)          # as the rest of the armour takes a dye
    var mat := _band_mat(col, half, metal)
    for src: MeshInstance3D in _meshes(body):
        var mn := String(src.name)
        if src.skin == null or not src.visible or not mn.contains("Ranger") or mn.contains("Boots") or mn.contains("Arm"):
            continue
        _overlay(src, "eq_ov_waist_%s_%d" % [mn, 1 if robed else 0], func(v: Vector3, w: Dictionary) -> Vector2:
            return Vector2(v.y - mid, 1.0 if _arm(w) or absf(v.x) > 0.24 else 0.0), half + 0.03, 0.016 if robed else 0.013, mat)
    if robed or (d.get("skip", []) as Array).has("Cuisse"):
        return
    # and over the knees, where thigh plate and greave did not meet
    if tier < 3:
        return
    var knee := sk.get_bone_global_rest(sk.find_bone("calf_l")).origin.y + 0.02
    var kmat := _band_mat(col, 0.09, metal)
    for src: MeshInstance3D in _meshes(body):
        var mn := String(src.name)
        if src.skin == null or not src.visible or not mn.contains("Ranger") or mn.contains("Arm"):
            continue
        _overlay(src, "eq_ov_waist_knee_" + mn, func(v: Vector3, w: Dictionary) -> Vector2:
            return Vector2(v.y - knee, 1.0 if _arm(w) else 0.0), 0.12, 0.011, kmat)

## legs under a robe punched through it on every stride: under a skirt there are none
static func _skirted(meshes: Array, parts: Dictionary) -> void:
    var robed: bool = parts.has("Robe") and (parts["Robe"] as MeshInstance3D).visible
    for mi: MeshInstance3D in meshes:
        var mn := String(mi.name).to_lower()
        if mn.contains("ranger") and (mn.contains("legs") or mn.contains("kneepads")):
            mi.visible = not robed
    for p: String in ["Cuisse", "Greave"]:
        if parts.has(p) and robed:
            (parts[p] as MeshInstance3D).visible = false

## ---- what armour covers is drawn in under it (18 Dec fit audit: cloth showed through the breastplate and boots
## through the greaves). A copy of each clothing mesh, with any vertex that lies at or just outside a plate moved
## to a centimetre inside it, along the line from its bone. Built once per body and set of plates.
const PLATE_PARTS := ["Breast", "Fauld", "Cuisse", "Greave", "Rerebrace"]
static var _tuck_cache := {}

static func _tuck(sk: Skeleton3D, meshes: Array) -> void:
    var plates: Array = []
    var key := ""
    for mi: MeshInstance3D in meshes:
        if mi.visible and mi.skin != null and String(mi.get_meta("part", "")) in PLATE_PARTS:
            plates.append(mi)
            key += String(mi.get_meta("part", ""))
    for mi: MeshInstance3D in meshes:
        if not String(mi.name).contains("Ranger") or String(mi.name).contains("Pauldron") or mi.skin == null:
            continue
        if String(mi.name).contains("Belts") and key.contains("Breast"):
            mi.visible = false          # a belt under a cuirass is covered altogether
            continue
        if not mi.has_meta("whole"):
            mi.set_meta("whole", mi.mesh)
        var whole: Mesh = mi.get_meta("whole")
        var mats: Array = []
        for s in mi.mesh.get_surface_count():
            mats.append(mi.get_surface_override_material(s))
        var mesh: Mesh = whole
        var over: Array = plates.duplicate()
        var over_key := key
        if not over.is_empty() and mi.visible:
            var ck := "%d_%s" % [whole.get_instance_id(), over_key]
            if not _tuck_cache.has(ck):
                _tuck_cache[ck] = _tucked(sk, mi, whole, over)
            mesh = _tuck_cache[ck]
        mi.mesh = mesh
        for s in mats.size():
            mi.set_surface_override_material(s, mats[s])

## a vertex's hold on the skeleton as [bone, weight] pairs
static func _weights_of(sk: Skeleton3D, skin: Skin, arr: Array, i: int) -> Array:
    var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
    var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
    var per := bones.size() / (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
    var out: Array = []
    for j in per:
        var b := skin.get_bind_bone(bones[i * per + j])
        if b < 0:
            b = sk.find_bone(skin.get_bind_name(bones[i * per + j]))
        out.append([b, weights[i * per + j]])
    return out

## the bone that holds a vertex most, as a skeleton index
static func _main_bone(sk: Skeleton3D, skin: Skin, arr: Array, i: int) -> int:
    var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
    var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
    var per := bones.size() / (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
    var best := i * per
    for j in per:
        if weights[i * per + j] > weights[best]:
            best = i * per + j
    var b := skin.get_bind_bone(bones[best])
    return b if b >= 0 else sk.find_bone(skin.get_bind_name(bones[best]))

## a skinned mesh's rest vertex in the skeleton's space (bind pose and rest cancel for any one bone)
static func _rest_at(sk: Skeleton3D, skin: Skin, arr: Array, i: int) -> Vector3:
    var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
    var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
    var v: Vector3 = arr[Mesh.ARRAY_VERTEX][i]
    var per := bones.size() / (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
    var p := Vector3.ZERO
    for j in per:
        var w := weights[i * per + j]
        if w <= 0.0:
            continue
        var bind := bones[i * per + j]
        var b := skin.get_bind_bone(bind)
        if b < 0:
            b = sk.find_bone(skin.get_bind_name(bind))
        p += (sk.get_bone_global_rest(maxi(b, 0)) * skin.get_bind_pose(bind) * v) * w
    return p

static func _rest_frame(sk: Skeleton3D, skin: Skin, arr: Array, i: int) -> Transform3D:
    var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
    var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
    var per := bones.size() / (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
    var best := i * per
    for j in per:
        if weights[i * per + j] > weights[best]:
            best = i * per + j
    var b := skin.get_bind_bone(bones[best])
    if b < 0:
        b = sk.find_bone(skin.get_bind_name(bones[best]))
    return sk.get_bone_global_rest(maxi(b, 0)) * skin.get_bind_pose(bones[best])

static func _tucked(sk: Skeleton3D, mi: MeshInstance3D, whole: Mesh, plates: Array) -> Mesh:
    var by_bone := {}           # bone -> plate triangles near it, three points each
    for pl: MeshInstance3D in plates:
        var src: Mesh = pl.mesh
        for s in src.get_surface_count():
            var arr := src.surface_get_arrays(s)
            var n: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
            var ids = arr[Mesh.ARRAY_INDEX]
            var idx: PackedInt32Array = ids if ids != null else PackedInt32Array(range(n))
            for f in range(0, idx.size(), 3):
                var tri := [_rest_at(sk, pl.skin, arr, idx[f]), _rest_at(sk, pl.skin, arr, idx[f + 1]), _rest_at(sk, pl.skin, arr, idx[f + 2])]
                tri.append(_weights_of(sk, pl.skin, arr, idx[f]))
                var seen := {}
                for c in 3:
                    var b := _main_bone(sk, pl.skin, arr, idx[f + c])
                    for near in [b, sk.get_bone_parent(b)] + Array(sk.get_bone_children(b)):
                        if near >= 0 and not seen.has(near):
                            seen[near] = true
                            if not by_bone.has(near):
                                by_bone[near] = []
                            (by_bone[near] as Array).append(tri)
    var bind_of := {}          # skeleton bone -> this cloth's own bind for it
    for bi in mi.skin.get_bind_count():
        var bb := mi.skin.get_bind_bone(bi)
        bind_of[bb if bb >= 0 else sk.find_bone(mi.skin.get_bind_name(bi))] = bi
    var out := ArrayMesh.new()
    for s in whole.get_surface_count():
        var arr := whole.surface_get_arrays(s)
        var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        var vb: PackedInt32Array = arr[Mesh.ARRAY_BONES]
        var vw: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
        var per := vb.size() / verts.size()
        for i in verts.size():
            var b := _main_bone(sk, mi.skin, arr, i)
            if not by_bone.has(b):
                continue
            var p := _rest_at(sk, mi.skin, arr, i)
            var a := sk.get_bone_global_rest(b).origin
            var kids := sk.get_bone_children(b)
            var axis := a if kids.is_empty() else Geometry3D.get_closest_point_to_segment(p, a, sk.get_bone_global_rest(kids[0]).origin)
            var r := p.distance_to(axis)
            if r < 0.01:
                continue
            var dir := (p - axis) / r
            var hit := -1.0
            var like: Array = []
            for tri: Array in by_bone[b]:
                var q = Geometry3D.ray_intersects_triangle(axis, dir, tri[0], tri[1], tri[2])
                if q != null and axis.distance_to(q) > hit:
                    hit = axis.distance_to(q)
                    like = tri[3]
            # under the plate or a little past it; far past it is something else (the other leg, a sleeve)
            var deep := 0.034 if sk.get_bone_name(b).begins_with("upperarm") else 0.012    # sleeves swelled through the rerebrace in a swing
            if hit > 0.0 and r > hit - deep and r - hit < 0.14:
                var k := maxf(0.2, (hit - (0.025 if String(mi.name).contains("Boots") else deep)) / r)
                var bind_back: Basis = (_rest_frame(sk, mi.skin, arr, i)).basis.inverse()
                verts[i] += bind_back * ((axis - p) * (1.0 - k))
                for j in per:
                    var has: bool = j < like.size() and bind_of.has(like[j][0])
                    vb[i * per + j] = int(bind_of[like[j][0]]) if has else 0
                    vw[i * per + j] = float(like[j][1]) if has else 0.0
        arr[Mesh.ARRAY_VERTEX] = verts
        arr[Mesh.ARRAY_BONES] = vb
        arr[Mesh.ARRAY_WEIGHTS] = vw
        var flags := 0
        if whole is ArrayMesh:
            flags = (whole as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
        out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
        out.surface_set_material(s, whole.surface_get_material(s))
    return out

## a copy of a mesh with every vertex moved out along its normal
static var _swell_cache := {}
static func _swollen(src: Mesh, by: float) -> Mesh:
    if not (src is ArrayMesh):
        return src
    if not _swell_cache.has(src):
        var out := ArrayMesh.new()
        var whole := src as ArrayMesh
        for s in whole.get_surface_count():
            var arr := whole.surface_get_arrays(s)
            var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
            var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
            for i in v.size():
                v[i] += nrm[i] * by
            arr[Mesh.ARRAY_VERTEX] = v
            out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, whole.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
            out.surface_set_material(s, whole.surface_get_material(s))
        _swell_cache[src] = out
    return _swell_cache[src]

## every weight a plate has on an arm or a shoulder goes to the upper spine instead: the piece rides the chest
static var _stiff_cache := {}
static func _stiffen(mi: MeshInstance3D) -> void:
    if mi.skin == null or not (mi.mesh is ArrayMesh):
        return
    if _stiff_cache.has(mi.mesh):
        mi.mesh = _stiff_cache[mi.mesh]
        return
    var chest := -1
    var loose := {}
    var all := true           # the whole cuirass rides one bone of the back: a shell, not a shirt
    for b in mi.skin.get_bind_count():
        var n := String(mi.skin.get_bind_name(b))
        if n == "" and mi.skin.get_bind_bone(b) >= 0 and mi.get_parent() is Skeleton3D:
            n = (mi.get_parent() as Skeleton3D).get_bone_name(mi.skin.get_bind_bone(b))
        if n == "spine_03":
            chest = b
        elif n.begins_with("upperarm") or n.begins_with("lowerarm") or n.begins_with("clavicle"):
            loose[b] = true
    if chest < 0 or loose.is_empty():
        return
    var whole := mi.mesh as ArrayMesh
    var out := ArrayMesh.new()
    for s in whole.get_surface_count():
        var arr := whole.surface_get_arrays(s)
        var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
        for i in bones.size():
            if loose.has(bones[i]):
                bones[i] = chest
        arr[Mesh.ARRAY_BONES] = bones
        out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, whole.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
        out.surface_set_material(s, whole.surface_get_material(s))
    _stiff_cache[whole] = out
    mi.mesh = out

static func _rarity(body: Node3D, sk: Skeleton3D, h: Dictionary, tier: int, piece: String, meshes: Array) -> void:
    var R := preload("res://scripts/rarity.gd")
    var worn: String = R.of_piece(Gear.armour_piece(piece), tier)
    for mi: MeshInstance3D in meshes:
        var p := String(mi.get_meta("part", ""))
        if p in PLATE_PARTS:
            mi.material_overlay = R.material(worn, true) if R.HUE.has(worn) and tier > 0 else null
    var hat := String((h.get("cos", {}) as Dictionary).get("hat", ""))
    var on_head := sk.get_node_or_null("eq_helm")
    if on_head != null and on_head.has_meta("tier"):
        R.dress(on_head, worn)

static func _trim_metal(look: Dictionary) -> StandardMaterial3D:
    var m := _paint(look["col"], 0.42)
    m.metallic = maxf(0.45, float(look["metal"]))
    return m

static func _cover(mi: MeshInstance3D, mat: Material, show := true) -> void:
    mi.visible = show
    for s in mi.mesh.get_surface_count():
        mi.set_surface_override_material(s, mat)

## ---- the cloak: a sheet of our own that hangs and clears the legs (cape.gdshader, cape.gd)
const CAPE_SHADER := "res://assets/shaders/cape.gdshader"
const MANTLE_OUT := 0.026
static var _cape_mesh: ArrayMesh

static func _cloth_mat(col: Color) -> ShaderMaterial:
    var m := ShaderMaterial.new()
    m.shader = load(CAPE_SHADER)
    m.set_shader_parameter("col", col)
    return m

static func _cloak(body: Node3D, sk: Skeleton3D, col: Color, show: bool) -> void:
    var y := sk.get_bone_global_rest(sk.find_bone("neck_01")).origin.y
    if _cape_mesh == null:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        var cols := 33
        var rows := 24
        for r in rows:
            for c in cols:
                st.set_normal(Vector3.BACK)
                st.add_vertex(Vector3(c / float(cols - 1) * 2.0 - 1.0, 1.1 * r / float(rows - 1), 0.0))
        for r in rows - 1:
            for c in cols - 1:
                var a := r * cols + c
                for i in [a, a + 1, a + cols, a + 1, a + cols + 1, a + cols]:
                    st.add_index(i)
        _cape_mesh = st.commit()
    var mi := MeshInstance3D.new()
    mi.name = "Cloak"
    mi.mesh = _cape_mesh
    mi.custom_aabb = AABB(Vector3(-1.5, -0.5, -1.8), Vector3(3.0, 3.0, 3.6))
    mi.set_surface_override_material(0, _cloth_mat(col))
    mi.set_meta("part", "Cape")
    mi.visible = show
    sk.add_child(mi)
    var drive: Node = preload("res://scripts/cape.gd").new()
    drive.name = "drive"
    drive.sk = sk
    drive.cloak = mi
    for c in sk.get_children():
        if c is MeshInstance3D and String(c.get_meta("part", "")) == "Robe":
            drive.robe = c
    var bone := func(n: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(n)).origin
    # how far behind each bone this body's back is, with a finger of air
    drive.deep = Vector3((bone.call("neck_01") as Vector3).z - surface_z(body, y - 0.08, false),
            (bone.call("spine_02") as Vector3).z - surface_z(body, (bone.call("spine_02") as Vector3).y, false),
            (bone.call("pelvis") as Vector3).z - surface_z(body, (bone.call("pelvis") as Vector3).y, false)) + Vector3(0.082, 0.072, 0.052)
    for c in sk.get_children():
        if c is MeshInstance3D and String(c.get_meta("part", "")) == "Mantle" and (c as MeshInstance3D).visible:
            drive.deep += Vector3(MANTLE_OUT + 0.03, MANTLE_OUT + 0.02, 0.0)
    mi.add_child(drive)

## a dome over each knee, where the thigh and shin plates stop
static func _knees(sk: Skeleton3D, mat: Material) -> void:
    var dome := SphereMesh.new()
    dome.radius = 0.066
    dome.height = 0.132
    for side in ["l", "r"]:
        var i := sk.find_bone("calf_" + side)
        var at := _on_bone(sk, "eq_knee_" + side, "calf_" + side, sk.get_bone_global_rest(i).origin + Vector3(0, -0.005, 0.072))
        var mi := MeshInstance3D.new()
        mi.mesh = dome
        mi.scale = Vector3(1.0, 1.15, 0.75)
        mi.set_surface_override_material(0, mat)
        mi.set_meta("part", "Kneecop_" + side)
        at.add_child(mi)

## the monk's wide straw cone, our own two primitives, on the stand-in head bone
static func _straw_hat(body: Node3D, col: Color) -> void:
    var sk := _first(body, "Skeleton3D") as Skeleton3D
    var att := BoneAttachment3D.new()
    att.name = "eq_helm"
    att.bone_name = "Head"
    sk.add_child(att)
    var f := frame(sk, "head")
    att.add_child(f)
    for part in [[0.04, 1.15, 0.42, 0.98, col], [1.15, 1.15, 0.03, 0.76, col.darkened(0.3)]]:
        var cm := CylinderMesh.new()
        cm.top_radius = part[0]
        cm.bottom_radius = part[1]
        cm.height = part[2]
        var mi := MeshInstance3D.new()
        mi.mesh = cm
        mi.material_override = _paint(part[4])
        mi.position = Vector3(0, part[3], 0)
        f.add_child(mi)

## a rigid CC0 piece on the head bone, placed in the body's own upright space
static func wear_on_head(body: Node3D, path: String, scale: float, offset: Vector3) -> void:
    if not ResourceLoader.exists(path):
        return
    var sk := _first(body, "Skeleton3D") as Skeleton3D
    var rest := sk.get_bone_global_rest(sk.find_bone("Head"))
    var att := BoneAttachment3D.new()
    att.name = "eq_helm"
    att.bone_name = "Head"
    sk.add_child(att)
    var piece := (load(path) as PackedScene).instantiate() as Node3D
    piece.transform = rest.affine_inverse() * Transform3D(Basis.from_scale(Vector3.ONE * scale), rest.origin + offset)
    att.add_child(piece)

## The fist as KayKit's "handslot" bone has it (+Y out past the thumb, i.e. forward when the arm hangs;
## +X down in the right hand, up in the left), in the hand bone's own space. Every held_rot and held_pos
## tuned for the chibi heroes then means the same thing here.
static func hand_slot(sk: Skeleton3D, side: String) -> Transform3D:
    var hand := sk.find_bone("hand_" + side)
    var rest := sk.get_bone_global_rest(hand)
    var h := rest.origin
    var m := sk.get_bone_global_rest(sk.find_bone("middle_01_" + side)).origin
    var thumb := (sk.get_bone_global_rest(sk.find_bone("index_01_" + side)).origin
            - sk.get_bone_global_rest(sk.find_bone("pinky_01_" + side)).origin).normalized()
    var along := (m - h).normalized()
    var y := (thumb - along * thumb.dot(along)).normalized()
    var x := along if side == "r" else -along
    var z := x.cross(y)
    var palm := z if z.dot(Vector3(-signf(h.x), -1.0, 0.0)) > 0.0 else -z
    return rest.affine_inverse() * Transform3D(Basis(x, y, z), h + (m - h) * 0.85 + palm * 0.025)

## ---- small wearables, fitted to the wearer. A copy of part of the body's own mesh, stood a few
## millimetres off it, on the same bones: nothing floats, and a man's and a woman's fit alike.
const BAND := "res://assets/shaders/fitted_band.gdshader"

static var _overlay_cache := {}      # source mesh + kind -> the cut-out, built once
static func _overlay(src: MeshInstance3D, name: String, field: Callable, reach: float, push: float, mat: Material) -> void:
    var key := "%d_%s" % [src.mesh.get_instance_id(), name]
    if not _overlay_cache.has(key):
        _overlay_cache[key] = _cut(src, field, reach, push)
    var mesh: ArrayMesh = _overlay_cache[key]
    if mesh == null:
        return
    var mi := MeshInstance3D.new()
    mi.name = name
    mi.mesh = mesh
    mi.skin = src.skin
    for s in mesh.get_surface_count():
        mi.set_surface_override_material(s, mat)
    var sk := src.get_parent() as Skeleton3D
    sk.add_child(mi)
    mi.skeleton = NodePath("..")

static func _cut(src: MeshInstance3D, field: Callable, reach: float, push: float) -> ArrayMesh:
    var out := ArrayMesh.new()
    var names := PackedStringArray()
    var sk := src.get_parent() as Skeleton3D
    for i in src.skin.get_bind_count():
        var n := String(src.skin.get_bind_name(i))
        names.append(n if n != "" else sk.get_bone_name(src.skin.get_bind_bone(i)))
    for s in src.mesh.get_surface_count():
        var a := src.mesh.surface_get_arrays(s)
        var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
        var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
        var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
        var per := bones.size() / verts.size()
        var uv2 := PackedVector2Array()
        uv2.resize(verts.size())
        var moved := verts.duplicate()
        for v in verts.size():
            var w := {}
            for k in per:
                var bn := names[bones[v * per + k]]
                w[bn] = float(w.get(bn, 0.0)) + weights[v * per + k]
            uv2[v] = field.call(verts[v], w)
            moved[v] = verts[v] + normals[v] * push
        var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
        var cut := PackedInt32Array()
        for t in range(0, idx.size(), 3):
            var lo := INF
            var hi := -INF
            var off := 0
            for c in 3:
                var d := uv2[idx[t + c]]
                lo = minf(lo, d.x)
                hi = maxf(hi, d.x)
                off += 1 if d.y > 0.5 else 0
            if off < 3 and lo <= reach and hi >= -reach:
                cut.append_array(PackedInt32Array([idx[t], idx[t + 1], idx[t + 2]]))
        if cut.is_empty():
            continue
        a[Mesh.ARRAY_VERTEX] = moved
        a[Mesh.ARRAY_TEX_UV2] = uv2
        a[Mesh.ARRAY_INDEX] = cut
        for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
            a[c] = null
        out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
    return out if out.get_surface_count() > 0 else null

static func _band_mat(col: Color, half: float, metal := 0.0, glow := 0.0) -> ShaderMaterial:
    var m := ShaderMaterial.new()
    m.shader = load(BAND)
    m.set_shader_parameter("col", col)
    m.set_shader_parameter("half_width", half)
    m.set_shader_parameter("metal", metal)
    m.set_shader_parameter("rough", 0.4 if metal > 0.5 else 0.8)
    m.set_shader_parameter("glow", glow)
    return m

static func _clear(sk: Skeleton3D, prefix: String) -> void:
    for c in sk.get_children():
        if String(c.name).begins_with(prefix):
            sk.remove_child(c)
            c.queue_free()      # free() dropped its material while the renderer still held it

## the clothes on the trunk that are showing just now (cloth, or the breastplate over it)
static func _trunk(body: Node3D) -> Array:
    return _meshes(body).filter(func(mi: MeshInstance3D) -> bool:
        return mi.visible and mi.skin != null and (String(mi.name).contains("Ranger_Body") or String(mi.get_meta("part", "")) == "Breast"))

static func _arm(w: Dictionary) -> bool:
    var t := 0.0
    for b: String in w:
        if b.begins_with("upperarm") or b.begins_with("lowerarm") or b.begins_with("hand"):
            t += float(w[b])
    return t > 0.5

## guild rank: a sash from the right shoulder to the left hip, lying on the chest and back
static func sash(body: Node3D, col: Color, glow := 0.0) -> void:
    var sk := _first(body, "Skeleton3D") as Skeleton3D
    _clear(sk, "eq_ov_sash")
    var mid := sk.get_bone_global_rest(sk.find_bone("spine_02")).origin.y + 0.05
    for src: MeshInstance3D in _trunk(body):
        _overlay(src, "eq_ov_sash_" + String(src.name), func(v: Vector3, w: Dictionary) -> Vector2:
            return Vector2((v.y - mid) + v.x * 1.15, 1.0 if _arm(w) or absf(v.x) > 0.19 else 0.0), 0.09, 0.012,
            _band_mat(col, 0.038, 0.35, glow))

## elf ears, orc tusks, a dwarf's beard, sized to a real head
static func species_parts(body: Node3D, parts: Array, flesh: Color) -> void:
    var sk := _first(body, "Skeleton3D") as Skeleton3D
    var head := sk.get_bone_global_rest(sk.find_bone("Head")).origin
    var at := _on_bone(sk, "eq_species", "Head", head)
    for p in parts:
        for s in [-1.0, 1.0]:
            if String(p) == "ears":
                var ear := CylinderMesh.new()
                ear.top_radius = 0.001
                ear.bottom_radius = 0.018
                ear.height = 0.085
                _solid(at, ear, flesh, Vector3(0.092 * s, 0.10, -0.01), 0.0)
                (at.get_child(at.get_child_count() - 1) as Node3D).rotation = Vector3(-0.5, 0, -0.55 * s)
            elif String(p) == "tusks":
                var tusk := CylinderMesh.new()
                tusk.top_radius = 0.001
                tusk.bottom_radius = 0.007
                tusk.height = 0.028
                _solid(at, tusk, Color(0.95, 0.92, 0.82), Vector3(0.022 * s, 0.035, 0.099), 0.0)
    if parts.has("beard") and _meshes(body).all(func(m: MeshInstance3D) -> bool: return not String(m.name).contains("Beard")):
        _wear(sk, ROOT + "hair/Hair_Beard.gltf", HAIR_TINT)

## everything bought that is worn close: amulet, ring, gloves, boots, cloak trim, banner
static func wear_small(body: Node3D, h: Dictionary) -> void:
    var sk := _first(body, "Skeleton3D") as Skeleton3D
    _clear(sk, "eq_ov_acc")
    var acc: Dictionary = h.get("acc", {})
    var cos: Dictionary = h.get("cos", {})
    var dye := Color(0, 0, 0, 0)
    if cos.has("dye"):
        dye = Color.html(String((Roster.items().get("dyes", {}) as Dictionary).get(String(cos["dye"]), "ffffff")))
    var neck := sk.get_bone_global_rest(sk.find_bone("neck_01")).origin
    var meshes := _meshes(body)
    if acc.has("amulet"):
        var c := Gear.acc_ctx(String(acc["amulet"]))
        if not c.is_empty():
            var y := neck.y - 0.17
            for src: MeshInstance3D in _trunk(body):
                _overlay(src, "eq_ov_acc_chain_" + String(src.name), func(v: Vector3, w: Dictionary) -> Vector2:
                    return Vector2(absf(v.x) - (v.y - y) * 0.48, 1.0 if v.z < 0.0 or v.y < y or _arm(w) else 0.0), 0.03, 0.012,
                    _band_mat(c["metal"], 0.006, 0.8, 0.25))
            var at := _on_bone(sk, "eq_amulet", "spine_03", Vector3(0, y - 0.015, surface_z(body, y, true) + 0.016))
            _gem(at, int(c["variant"]), c["metal"], Gear.D94_STAT_GEM.get(String(c.get("stat", "")), (c["metal"] as Color).lightened(0.4)))
    if acc.has("ring"):
        var c := Gear.acc_ctx(String(acc["ring"]))
        var b := sk.find_bone("ring_01_l")
        if not c.is_empty() and b >= 0:
            var from := sk.get_bone_global_rest(b).origin
            var to := sk.get_bone_global_rest(sk.find_bone("ring_02_l")).origin
            var up := (to - from).normalized()
            var side := up.cross(Vector3.FORWARD).normalized()
            var at := _on_bone(sk, "eq_ring", "ring_01_l", from.lerp(to, 0.45), Basis(side, up, side.cross(up)))
            var band := TorusMesh.new()
            band.inner_radius = 0.010
            band.outer_radius = 0.015
            _solid(at, band, c["metal"], Vector3.ZERO, 0.8)
            var stone := SphereMesh.new()
            stone.radius = 0.007
            stone.height = 0.012
            _solid(at, stone, (c["metal"] as Color).lightened(0.5), Vector3(signf(from.x) * 0.014, 0, 0), 0.8)
    if acc.has("gloves"):
        var c := Gear.acc_ctx(String(acc["gloves"]))
        if not c.is_empty():
            var cloth: Color = dye if dye.a > 0.0 else c["cloth"]
            for src: MeshInstance3D in meshes:
                if src.visible and src.skin != null and String(src.name).to_lower().begins_with("superhero"):
                    _overlay(src, "eq_ov_acc_glove", func(_v: Vector3, w: Dictionary) -> Vector2:
                        var hand := 0.0
                        for bn: String in w:
                            if bn.begins_with("hand") or bn.begins_with("index") or bn.begins_with("middle") \
                                    or bn.begins_with("ring") or bn.begins_with("pinky") or bn.begins_with("thumb"):
                                hand += float(w[bn])
                        return Vector2(0.0 if hand > 0.5 else 1.0, 0.0), 0.5, 0.011, _band_mat(cloth.darkened(0.2), 0.5))
    if acc.has("boots"):
        var c := Gear.acc_ctx(String(acc["boots"]))
        if not c.is_empty():
            var cloth: Color = dye if dye.a > 0.0 else c["cloth"]
            for src: MeshInstance3D in meshes:
                if src.visible and src.skin != null and String(src.name).contains("Boots"):
                    _cover(src, _paint(cloth, 0.7))
                    var top := sk.get_bone_global_rest(sk.find_bone("calf_l")).origin.y * 0.72
                    _overlay(src, "eq_ov_acc_cuff_" + String(src.name), func(v: Vector3, _w: Dictionary) -> Vector2:
                        return Vector2(v.y - top, 0.0), 0.06, 0.006, _band_mat(c["metal"], 0.022, 0.7))
    if acc.has("cloak"):
        var c := Gear.acc_ctx(String(acc["cloak"]))
        if not c.is_empty():
            var cloth: Color = dye if dye.a > 0.0 else c["cloth"]
            var d: Dictionary = HEROES.get(String(body.get_meta("class", "")), {})
            for mi: MeshInstance3D in meshes:
                var part := String(mi.get_meta("part", ""))
                if part == "Mantle" and (int(c["variant"]) in [1, 3] or d.has("mantle")) and not d.has("mantle"):
                    _cover(mi, _paint(cloth.darkened(0.3), 1.0))
                elif String(mi.name).contains("Hood") and int(c["variant"]) == 0 and not cos.has("hat") \
                        and not d.has("helm") and not d.has("hat") and not d.has("straw"):
                    _cover(mi, _paint(cloth))
                elif part == "hair" and int(c["variant"]) == 0 and not cos.has("hat") \
                        and not d.has("helm") and not d.has("hat") and not d.has("straw"):
                    mi.visible = false
            var y := neck.y - 0.05
            var at := _on_bone(sk, "eq_cloak", "spine_03", Vector3(0, y, surface_z(body, y, true) - 0.004))
            var clasp := BoxMesh.new()
            clasp.size = Vector3(0.09, 0.022, 0.014)
            _solid(at, clasp, c["metal"], Vector3.ZERO, 0.8)
    if cos.has("banner"):
        var y := sk.get_bone_global_rest(sk.find_bone("spine_03")).origin.y
        # the pole lies on the back, outside the cape, from the belt to well over the head
        var z := surface_z(body, y - 0.2, false) - 0.062
        var at := _on_bone(sk, "eq_banner", "spine_03", Vector3(0.05, y, z))
        var pole := CylinderMesh.new()
        pole.top_radius = 0.012
        pole.bottom_radius = 0.012
        pole.height = 1.25
        _solid(at, pole, Color(0.35, 0.25, 0.15), Vector3(0, 0.27, 0), 0.0)
        var cloth := BoxMesh.new()
        cloth.size = Vector3(0.24, 0.34, 0.012)
        _solid(at, cloth, Color.html(String(Roster.item(String(cos["banner"])).get("colour", "aa2222"))), Vector3(-0.13, 0.72, 0), 0.0)
        var strap := BoxMesh.new()
        strap.size = Vector3(0.06, 0.05, 0.11)
        _solid(at, strap, Color(0.24, 0.17, 0.10), Vector3(-0.01, -0.02, 0.055), 0.0)

## an upright holder on a bone, at a place in the body's own space
static func _on_bone(sk: Skeleton3D, name: String, bone: String, at: Vector3, basis := Basis.IDENTITY) -> Node3D:
    var att := BoneAttachment3D.new()
    att.name = name
    att.bone_name = bone
    sk.add_child(att)
    var n := Node3D.new()
    n.transform = sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse() * Transform3D(basis, at)
    att.add_child(n)
    return n

static func _solid(at: Node3D, mesh: Mesh, col: Color, pos: Vector3, metal: float) -> void:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    var m := _paint(col, 0.4 if metal > 0.5 else 0.8)
    m.metallic = metal
    mi.material_override = m
    mi.position = pos
    at.add_child(mi)

static func _gem(at: Node3D, variant: int, metal: Color, gem: Color) -> void:
    var back := CylinderMesh.new()
    back.top_radius = 0.022
    back.bottom_radius = 0.022
    back.height = 0.008
    var disc := Node3D.new()
    disc.rotation.x = PI * 0.5
    at.add_child(disc)
    _solid(disc, back, metal, Vector3.ZERO, 0.8)
    var stone := SphereMesh.new()
    stone.radius = 0.009 + 0.002 * (variant % 3)
    stone.height = stone.radius * (1.4 + 0.5 * (variant % 2))
    _solid(at, stone, gem, Vector3(0, 0, 0.007), 0.3)

## bows level with their limbs upright, crossbows level and pointing ahead, staffs stood up: in the
## hand slot alone they pointed wherever the wrist did (a crossbow stuck up like a sword)
static func carry(body: Node, grip: Node3D, m: Node3D, path: String) -> void:
    var f := path.get_file().to_lower()
    var aim := Vector3.ZERO
    var shift := Vector3.ZERO           # in the hero's own space: -x is its right side, +x its left
    var loose: Array = ["Death"]
    if f.begins_with("shield"):
        aim = Vector3(0, 52, 0)          # face turned out to the front-left, on the forearm side, clear of the hips
        shift = Vector3(0.08, 0.02, -0.02)
        loose.append("Block")
    elif f.contains("sword") or f.contains("axe") or f.contains("dagger") or f.contains("mace") or f.contains("hammer") \
            or f.contains("blade") or f.contains("knife") or f.contains("club"):
        aim = Vector3(152, 0, 6)         # point down and a little forward, the way an idle arm lets it hang
        loose.append_array(["Melee", "Attack", "Spell", "Hit", "Block"])
    elif f.contains("crossbow"):
        aim = Vector3.ZERO
    elif f.begins_with("bow_golden"):
        aim = Vector3(0, -90, 0)
    elif f.begins_with("bow_"):
        aim = Vector3(0, 0, 90)
    elif f.contains("staff") or f.contains("sceptre") or f.contains("halberd") or f.contains("spear"):
        aim = Vector3(6, 0, 12)          # upright beside the body, the head leaning out, clear of face and brim
        loose.append("Melee")
    else:
        return
    var a: Node3D = preload("res://scripts/aim.gd").new()
    a.name = "aim"
    a.face = body as Node3D
    a.anim = body.get_node_or_null("AnimationPlayer") as AnimationPlayer
    a.held = m
    a.aim = aim
    a.shift = shift
    a.in_pos = m.position
    a.in_hand = m.rotation_degrees
    a.loose = loose
    grip.remove_child(m)
    grip.add_child(a)
    a.add_child(m)

## the rearmost (or foremost) point of the clothed body at this height, in the body's own space
static var _surface_cache := {}
static func surface_z(body: Node3D, y: float, front: bool, x := 0.0) -> float:
    var key := "%s|%.3f|%s|%.3f" % [body.get_meta("female", false), y, front, x]
    for mi: MeshInstance3D in _meshes(body):
        if mi.visible and String(mi.get_meta("part", "")) == "Breast":
            key += "|plate"
    if _surface_cache.has(key):
        return _surface_cache[key]
    var best := 0.0
    for mi: MeshInstance3D in _meshes(body):
        var mn := String(mi.name)
        if not mi.visible or not (mn.contains("Body") or String(mi.get_meta("part", "")) == "Breast"):
            continue
        for s in mi.mesh.get_surface_count():
            for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
                if absf(v.y - y) < 0.05 and absf(v.x - x) < 0.07:
                    best = maxf(best, v.z) if front else minf(best, v.z)
    _surface_cache[key] = best
    return best

## the quiver, slung across the back outside the cape
static func on_back(body: Node3D, att: BoneAttachment3D, m: Node3D) -> void:
    var sk := att.get_parent() as Skeleton3D
    var rest := sk.get_bone_global_rest(sk.find_bone(att.bone_name))
    var y := rest.origin.y - 0.05
    var at := Vector3(0.03, y, surface_z(body, y, false) - 0.095)
    m.transform = rest.affine_inverse() * Transform3D(Basis(Vector3.BACK, deg_to_rad(-28.0)).scaled(Vector3.ONE * 0.52), at)

## KayKit's weapons are sized for chibi fists
const HAND_K := 0.62
## pieces still too big for a realistic fist after HAND_K
const HELD_K := {"WarhammerModel.glb": 0.7, "Skeleton_Crossbow.gltf": 0.7, "crossbow_2handed.gltf": 0.8, "AxeModel.glb": 0.85,
        "shield_square.gltf": 0.8, "spellbook_closed.gltf": 0.6, "spellbook_open.gltf": 0.6}

## one townsperson of a trade; `seed_i` picks hair and hair colour
static func person(role: String, seed_i: int, female: bool) -> Node3D:
    if not available():
        return null
    var k := absi(seed_i)
    # watch, chapel and guild folk dress as the matching calling, with their own role's props
    if NPC_AS.has(role):
        var npc := hero(NPC_AS[role], female, k)
        if npc:
            Gear.dress_role(npc, role, k)
            return npc
    var t: Array = TRADES.get(role, ["Peasant", 1 + k % 3, Color.WHITE, "", ""])
    var hair: Array = HAIR_F[k % HAIR_F.size()] if female else HAIR_M[k % HAIR_M.size()]
    var body := build("%s_%s" % ["Female" if female else "Male", t[0]], hair, true, t[1],
            HAIR_TINTS[(k / 3) % HAIR_TINTS.size()], t[2])
    if body:
        if TRADES.has(role):
            hold(body, t[3], "r")
            hold(body, t[4], "l")
        else:
            Gear.dress_role(body, role, k)
    return body

const NPC_AS := {"guard": "warden", "gateguard": "warden", "watch": "warden", "lookout": "ranger", "fletcher": "ranger",
        "chief": "sage", "healer": "cleric", "priest": "cleric", "apothecary": "sage", "crier": "bard", "bandit": "rogue"}

## the ground ring that tells one calling from another at the game camera
static func ring_colour(cls: String) -> Color:
    var d: Dictionary = HEROES.get(cls, {})
    var c: Color = d.get("cape", d.get("robe", d.get("mantle", d.get("cloth", Color(1.0, 0.82, 0.3)))))
    if d.has("metal"):
        c = d["metal"]
    c = d.get("ring", c)
    return Color.from_hsv(c.h, c.s, maxf(c.v, 0.85))

## put a tool in a hand. The socket is worked out from the finger bones: the handle runs across the
## fist, out past the thumb. Mugs, lanterns and bags hang upright instead of turning with the wrist.
static func hold(body: Node3D, path: String, side: String) -> void:
    if path == "" or not ResourceLoader.exists(path):
        return
    var sk := _first(body, "Skeleton3D") as Skeleton3D
    var hand := sk.find_bone("hand_" + side)
    var rest := sk.get_bone_global_rest(hand)
    var h := rest.origin
    var m := sk.get_bone_global_rest(sk.find_bone("middle_01_" + side)).origin
    var thumbward := (sk.get_bone_global_rest(sk.find_bone("index_01_" + side)).origin
            - sk.get_bone_global_rest(sk.find_bone("pinky_01_" + side)).origin).normalized()
    var along := (m - h).normalized()
    var z := (along - thumbward * along.dot(thumbward)).normalized()
    var x := thumbward.cross(z)
    var palm := x if x.dot(Vector3(-signf(h.x), -1.0, 0.0)) > 0.0 else -x
    var socket := Transform3D(Basis(x, thumbward, z), h + (m - h) * 0.85 + palm * 0.025)
    var att := BoneAttachment3D.new()
    att.name = "eq_" + side
    att.bone_name = "hand_" + side
    sk.add_child(att)
    var grip := Node3D.new()
    grip.transform = rest.affine_inverse() * socket
    att.add_child(grip)
    var tool := (load(path) as PackedScene).instantiate() as Node3D
    var f := path.get_file()
    if f == "lantern.gltf" or f.begins_with("mug_") or f == "Bag.gltf":
        var up: Node3D = preload("res://scripts/upright.gd").new()
        up.face = body
        grip.add_child(up)
        up.add_child(tool)
        tool.scale = Vector3.ONE * (0.36 if f == "lantern.gltf" else (0.5 if f.begins_with("mug_") else 0.6))
        tool.position = Vector3(0, -0.38 if f == "lantern.gltf" else (0.0 if f.begins_with("mug_") else -0.3), 0)
        if f.begins_with("mug_"):      # handle to the hand, cup to the front
            tool.rotation_degrees.y = 90.0
            tool.position.z = 0.135
    else:
        tool.scale = Vector3.ONE * (0.42 if f == "journal_closed.gltf" else 0.55)
        # a fist held by the side points a handle level; let the head drop toward the ground
        if f != "map_rolled.gltf" and f != "journal_closed.gltf":
            tool.rotation_degrees.x = -122.0 if f == "shovel.gltf" else 58.0      # the shovel model points blade-down
        grip.add_child(tool)

## hang a skinned mesh on the villager's skeleton (every part has the same 65 bone names)
static func _move(mi: MeshInstance3D, skel: Skeleton3D) -> void:
    mi.owner = null
    mi.get_parent().remove_child(mi)
    skel.add_child(mi)
    mi.skeleton = NodePath("..")

static func _wear(skel: Skeleton3D, path: String, tint: Color) -> void:
    if not ResourceLoader.exists(path):
        push_warning("[UBC] missing part " + path)
        return
    var part := (load(path) as PackedScene).instantiate()
    for mi: MeshInstance3D in _meshes(part):
        _move(mi, skel)
        _tint(mi, tint)
    part.free()

## one copy of each dyed material for everyone who wears it: a copy each stopped bodies sharing meshes and draws
static var _mat_cache := {}
static func _shared(m: BaseMaterial3D, col: Variant, tex: Texture2D) -> BaseMaterial3D:
    var k := [m, col, tex]
    if not _mat_cache.has(k):
        var d := m.duplicate() as BaseMaterial3D
        if col != null:
            d.albedo_color = col
        if tex != null:
            d.albedo_texture = tex
        _mat_cache[k] = d
    return _mat_cache[k]

static func _tint(mi: MeshInstance3D, col: Color) -> void:
    for s in mi.mesh.get_surface_count():
        var m := mi.get_active_material(s) as BaseMaterial3D
        if m:
            mi.set_surface_override_material(s, _shared(m, col, null))

static func _reskin(mi: MeshInstance3D, tex: Texture2D) -> void:
    for s in mi.mesh.get_surface_count():
        var m := mi.get_active_material(s) as BaseMaterial3D
        if m:
            mi.set_surface_override_material(s, _shared(m, null, tex))

## drop the base body's triangles below the neck so muscles cannot poke through the clothes
static var _head_cache := {}
static func _keep_head(mi: MeshInstance3D, sleeved := false) -> void:
    var src := mi.mesh
    var key := [src, sleeved]
    if not _head_cache.has(key):
        var keep := {}
        var neck := Vector3.INF      # base of the neck in mesh space: open collars show skin around it
        for i in mi.skin.get_bind_count():
            var nm := String(mi.skin.get_bind_name(i))
            if nm == "":
                nm = (mi.get_parent() as Skeleton3D).get_bone_name(mi.skin.get_bind_bone(i))
            if nm == "neck_01":
                neck = mi.skin.get_bind_pose(i).affine_inverse().origin
            for k: String in KEEP_BONES:
                if nm.begins_with(k) and not (sleeved and k == "lowerarm_"):
                    keep[i] = true
        var out := ArrayMesh.new()
        for s in src.get_surface_count():
            var a := src.surface_get_arrays(s)
            var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
            var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
            var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
            var per := bones.size() / verts.size()
            var good := PackedByteArray()
            good.resize(verts.size())
            for v in verts.size():
                var w := 0.0
                for k in per:
                    if keep.has(bones[v * per + k]):
                        w += weights[v * per + k]
                good[v] = 1 if w >= 0.35 or verts[v].distance_to(neck) < COLLAR_R else 0
            var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
            var cut := PackedInt32Array()
            for t in range(0, idx.size(), 3):
                if good[idx[t]] and good[idx[t + 1]] and good[idx[t + 2]]:
                    cut.append_array(PackedInt32Array([idx[t], idx[t + 1], idx[t + 2]]))
            a[Mesh.ARRAY_INDEX] = cut
            # the female mesh carries custom channels the material never reads, and their packed
            # format does not survive a rebuild
            for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
                a[c] = null
            var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
            out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
            out.surface_set_material(s, src.surface_get_material(s))
        _head_cache[key] = out
    mi.mesh = _head_cache[key]

## Round two: Mixamo and KayKit clips retargeted onto this rig replace the stand-ins. The baked file is NOT in the
## repo (Mixamo's clips may not be passed on): make it with tools/bake_mixamo.gd. Without it the Universal and
## KayKit stand-ins play.
const MOVES := "res://assets/animation/mixamo_baked/ubc_moves.res"
static var _moves_warned := false
static func _retargeted(lib: AnimationLibrary, skel: Skeleton3D, path: String) -> void:
    if not ResourceLoader.exists(MOVES):
        if not _moves_warned:
            _moves_warned = true
            push_warning("[UBC] no baked Mixamo clips at %s - using the stand-ins (see tools/README.md)" % MOVES)
        return
    var moves := load(MOVES) as AnimationLibrary
    var hip := skel.get_bone_global_rest(skel.find_bone("pelvis")).origin.y / float(moves.get_meta("pelvis", 0.96))
    for nm: StringName in moves.get_animation_list():
        var an := moves.get_animation(nm).duplicate(true) as Animation
        for t in an.get_track_count():
            var bone := String(an.track_get_path(t).get_concatenated_subnames())
            an.track_set_path(t, NodePath(path + ":" + bone))
            if an.track_get_type(t) == Animation.TYPE_POSITION_3D:
                for k in an.track_get_key_count(t):
                    an.track_set_key_value(t, k, (an.track_get_key_value(t, k) as Vector3) * hip)
        if lib.has_animation(nm):
            lib.remove_animation(nm)
        lib.add_animation(nm, an)

## UAL clips on this skeleton. Rotations carry over (feet are corrected for the flatter boots); positions are kept for root and pelvis only
## (scaled to this body's hip height) so the mannequin's bone lengths do not stretch the villager.
static var _lib_cache := {}      # outfit -> library: each outfit has its own proportions
static func _animate(body: Node3D, skel: Skeleton3D, outfit: String) -> void:
    var ap := AnimationPlayer.new()
    ap.name = "AnimationPlayer"
    body.add_child(ap)
    if not _lib_cache.has(outfit):
        var lib := AnimationLibrary.new()
        var path := String(body.get_path_to(skel))
        for file: String in [ANIM, ANIM2]:
            if not ResourceLoader.exists(file):
                continue
            var src := (load(file) as PackedScene).instantiate()
            var sap := _first(src, "AnimationPlayer") as AnimationPlayer
            var sskel := _first(src, "Skeleton3D") as Skeleton3D
            var hip := skel.get_bone_rest(skel.find_bone("pelvis")).origin.length() \
                    / sskel.get_bone_rest(sskel.find_bone("pelvis")).origin.length()
            for ours: String in CLIPS:
                var theirs := String(CLIPS[ours])
                if not sap.has_animation(theirs):
                    theirs = theirs.trim_suffix("_Loop")      # the importer may strip the suffix
                if lib.has_animation(ours) or not sap.has_animation(theirs):
                    continue
                var an := sap.get_animation(theirs).duplicate(true) as Animation
                for t in range(an.get_track_count() - 1, -1, -1):
                    var bone := String(an.track_get_path(t).get_concatenated_subnames())
                    var kind := an.track_get_type(t)
                    if skel.find_bone(bone) < 0 or kind == Animation.TYPE_SCALE_3D \
                            or (kind == Animation.TYPE_POSITION_3D and bone != "pelvis" and bone != "root"):
                        an.remove_track(t)
                        continue
                    an.track_set_path(t, NodePath(path + ":" + bone))
                    if kind == Animation.TYPE_POSITION_3D:
                        for k in an.track_get_key_count(t):
                            an.track_set_key_value(t, k, (an.track_get_key_value(t, k) as Vector3) * hip)
                if ours == "Walking_A" or ours == "Walking_B":
                    _lengthen_stride(an, STRIDE_SWING)
                elif ours == "Running_B":
                    _lengthen_stride(an, JOG_SWING)
                _level_feet(an, skel, sskel)
                an.loop_mode = Animation.LOOP_LINEAR
                lib.add_animation(ours, an)
            src.free()
        _retargeted(lib, skel, path)
        for ours: String in CLIPS:
            if not lib.has_animation(ours):
                push_warning("[UBC] no clip " + String(CLIPS[ours]))
        _lib_cache[outfit] = lib
    ap.add_animation_library("", _lib_cache[outfit])
    ap.set_meta("rig_walk_gain", STRIDE_GAIN)
    ap.set_meta("rig_run_mps", RUN_MPS)
    if ap.has_animation("Idle"):
        ap.play("Idle")

## Mr E 16 Dec: at 2.5 m/s the walk had to be played 1.9x to keep the feet planted - 173 steps a minute, a
## running rhythm. A longer stride (the thighs swing further about their own middle) covers the ground in fewer.
const STRIDE_SWING := 1.32
const STRIDE_GAIN := 1.40       # ground covered by the lengthened walk, against the clip as made
## Round three (foot sliding, measured with tools/_stride.gd): the jog as made covers 7.8 m/s, far past a hero's
## run, so its stride is shortened; and the gait code is told what each run really covers, per unit of the body's
## stride scale. It had the chibi's figures, and every running body's feet raced under it.
const JOG_SWING := 0.72
const RUN_MPS := {"Running_B": 3.6, "Running_A": 7.2}
static func _lengthen_stride(an: Animation, swing: float) -> void:
    for t in an.get_track_count():
        if an.track_get_type(t) != Animation.TYPE_ROTATION_3D:
            continue
        var bone := String(an.track_get_path(t).get_concatenated_subnames())
        if bone != "thigh_l" and bone != "thigh_r":
            continue
        var n := an.track_get_key_count(t)
        var first: Quaternion = an.track_get_key_value(t, 0)
        var sum := Vector4.ZERO
        for k in n:
            var q: Quaternion = an.track_get_key_value(t, k)
            var v := Vector4(q.x, q.y, q.z, q.w)
            sum += v if q.dot(first) >= 0.0 else -v
        sum = sum.normalized()
        var mid := Quaternion(sum.x, sum.y, sum.z, sum.w)
        for k in n:
            var q: Quaternion = an.track_get_key_value(t, k)
            an.track_set_key_value(t, k, mid.slerp(q, swing))

## Limbs can copy the mannequin's rotations outright; the ankle cannot, because the rest slope from
## ankle to toe differs between the two bodies and copying it points the toes into the ground.
static func _level_feet(an: Animation, skel: Skeleton3D, sskel: Skeleton3D) -> void:
    for side: String in ["_l", "_r"]:
        var foot := _rest_fix(skel, sskel, "foot" + side)
        var ball := _rest_fix(skel, sskel, "ball" + side)
        for t in an.get_track_count():
            if an.track_get_type(t) != Animation.TYPE_ROTATION_3D:
                continue
            var bone := String(an.track_get_path(t).get_concatenated_subnames())
            if bone != "foot" + side and bone != "ball" + side:
                continue
            for k in an.track_get_key_count(t):
                var q: Quaternion = an.track_get_key_value(t, k)
                an.track_set_key_value(t, k, q * foot if bone.begins_with("foot") else foot.inverse() * q * ball)

## the turn from the mannequin's rest orientation of a bone to this body's
static func _rest_fix(skel: Skeleton3D, sskel: Skeleton3D, bone: String) -> Quaternion:
    var src := sskel.get_bone_global_rest(sskel.find_bone(bone)).basis.get_rotation_quaternion()
    var dst := skel.get_bone_global_rest(skel.find_bone(bone)).basis.get_rotation_quaternion()
    return src.inverse() * dst

static func _first(n: Node, cls: String) -> Node:
    if n.is_class(cls):
        return n
    for c in n.get_children():
        var r := _first(c, cls)
        if r:
            return r
    return null

static func _meshes(n: Node) -> Array:
    return n.find_children("*", "MeshInstance3D", true, false)
