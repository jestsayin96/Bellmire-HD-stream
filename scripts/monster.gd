class_name Monster
extends Node3D
const Bank := preload("res://scripts/audio_bank.gd")   # not the autoload name: bare test scripts have no autoloads
## A creature of the dungeon, built from a Bestiary def. Loads the body,
## normalises its size, maps its animations, arms it (Gear), tints it for its
## strain (with a glow when the strain has one), and - for the eight lords -
## adds the boss trappings: a ground aura that breathes, a crown of light, a
## title over its head. States: IDLE, PATROL (wanders an area), ATTACK (faces a
## target; casters throw Spells, the rest swing/bite), DEAD.

enum S { IDLE, PATROL, ATTACK, DEAD }

## SV-176 e18: emitted at the end of _ready AFTER every yield has
## resolved. Callers that need to wait for the Monster to be fully
## constructed (dungeon_hd._people spawning serially) can
## `await m.setup_complete` instead of guessing at a frame count.
## Also emitted on every early-return path (bad body load, tree-exit
## mid-build) so awaiters never deadlock.
signal setup_complete

var def: Dictionary = {}
var state: int = S.PATROL
var home := Vector3.ZERO
var roam := 6.0
var target: Node3D = null
var ground_fn: Callable            # (x, z) -> y; keeps its own height when unset (D83)
var _ap: AnimationPlayer
var _body: Node3D
var _goal := Vector3.ZERO
var _t := 0.0
var _swing := 1.0
var _rng := RandomNumberGenerator.new()
var _aura: MeshInstance3D
var body_r := 0.3                  # D91: centre to shoulder in the shared Crowd (Delve sets it from the mesh)
var move_dir := Vector3.ZERO       # D91: this step's heading, so the Crowd's yield can read it

func _ready() -> void:
    call_deferred("_fx13_ring")
    _rng.randomize()
    home = global_position if home == Vector3.ZERO else home
    # SV-199-E: enemy spawn sfx by family (throttled 2s per family inside AudioBank)
    var _spawn_fam := String(def.get("family", ""))
    var _spawn_name := String(def.get("name", ""))
    var _spawn_boss := bool(def.get("boss", false))
    Bank.play_enemy_spawn_for(_spawn_fam, _spawn_name, _spawn_boss, self, global_position)
    # L29a: a lord's phase count is DATA, not decoration, so it is set before anything that can
    # bail out. _ready returns early when the body model will not load, and a lord that lost its
    # mesh should still fight in phases - the fight is not the model.
    if bool(def.get("boss", false)):
        phase_count = 3
    var ps: PackedScene = load(String(def.get("path", "")))
    if ps == null:
        setup_complete.emit()          # SV-176 e18: wake awaiters on failure too
        return
    _body = ps.instantiate()
    add_child(_body)
    if not (def.get("skin", {}) as Dictionary).is_empty():
        _apply_skin(_body, def["skin"])
    # SV-176 e15: spread per-monster _ready cost across frames so the
    # first spawn of each type doesn't stack everything into one frame.
    # instantiate + add_child fires _ready on the body's whole
    # AnimationPlayer / MeshInstance3D subtree - the single heaviest
    # step; _tint duplicates every material; Gear.equip loads + inst's
    # a weapon .gltf + attaches to a bone. Yield between the heaviest
    # chunks. Each yield checks is_inside_tree + _body so we bail
    # cleanly if the floor was freed under us mid-build.
    await get_tree().process_frame
    if not is_inside_tree() or _body == null:
        setup_complete.emit()          # SV-176 e18
        return
    # scale to a real height from the body's own bounds, measured in body space
    var hb := _local_bounds(_body)
    if def.has("h") and hb.size.y > 0.01:
        _body.scale = Vector3.ONE * (float(def["h"]) / (hb.size.y * _posed()))
    elif def.has("scale"):
        _body.scale = Vector3.ONE * float(def["scale"])
    if bool((def.get("anims", {}) as Dictionary).get("ual", false)):
        # SV-205-F: only graft UAL anims onto a body that has a Skeleton3D.
        # leech.glb ships with 0 joints and no Armature - every UAL track
        # (~195 per clip across 43 clips) fails to resolve its
        # `Armature/Skeleton3D:<bone>` path, piling up thousands of warnings
        # per spawn. SV-204 §1 stripped A_TPose but the other 42 clips hit
        # the same wall. For bodies without a skeleton, leave the AP unset -
        # procedural step-and-rock gait (Delve's walking path) carries the
        # mesh without animations.
        if _has_skeleton3d(_body):
            _graft_ual()
        else:
            print("[GRAFT-SKIP] no Skeleton3D on ", String(def.get("name", "?")), " - UAL anims not grafted")
    var st: Array = [_body]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is AnimationPlayer and _ap == null:
            _ap = c
        for g in c.get_children():
            st.append(g)
    if _ap:
        Rig.prep(_ap)
        for a in _ap.get_animation_list():
            var s := String(a)
            if s.contains("Idle") or s.contains("Walk") or s.contains("Run") or s.contains("Flying"):
                _ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
        # a creature's own idle / walk always loops (an aiming bowman, a sentinel behind its shield)
        for k in ["idle", "walk", "run"]:
            var nm := String((def.get("anims", {}) as Dictionary).get(k, ""))
            if nm != "" and _ap.has_animation(nm):
                _ap.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
        _play("idle")
        _ap.seek(_rng.randf() * 1.5, true)
    if String(def.get("path", "")).contains("kaykit"):
        Gear.strip_props(_body)
    # SV-206-D: apply mayo-fallback material after kaykit prop strip and before
    # the def's own tint, so any surface that imported white/untextured gets a
    # family-tinted StandardMaterial3D override. The def tint pass that follows
    # still runs over everything (including the fallback).
    # SV-207-E: this is the post-spawn hook for every monster/raider/boss -
    # runs at _ready() so runtime-spawned raiders (not the boot sweep) catch
    # mayo materials too. Logs once per monster name.
    Monster.apply_mayo_fallback(_body, String(def.get("family", "")))
    preload("res://scripts/creature_paint.gd").paint(_body, String(def.get("path", "")))
    if not Monster._mayo_spawn_logged.has(String(def.get("name", "?"))):
        Monster._mayo_spawn_logged[String(def.get("name", "?"))] = true
        print("[MAYO-POST-SPAWN] hook fired for ", String(def.get("name", "?")), " family=", String(def.get("family", "")))
    var tint: Color = def.get("tint", Color(1, 1, 1))
    var glow: Color = def.get("glow", Color(0, 0, 0))
    if tint != Color(1, 1, 1) or glow != Color(0, 0, 0):
        _tint(_body, tint, glow)
    if String(def.get("particle", "")) != "":
        _strain_motes(String(def["particle"]), glow if glow != Color(0, 0, 0) else tint)
    # SV-176 e15: second yield before the weapon loads/instantiates -
    # these are the other big per-instance cost (a weapon .gltf is
    # loaded and instantiated and BoneAttachment3D'd per hand).
    await get_tree().process_frame
    if not is_inside_tree() or _body == null:
        setup_complete.emit()          # SV-176 e18
        return
    if String(def.get("hand", "")) != "":
        Gear.equip(_body, String(def["hand"]), "handslot.r", "weapon", float(def.get("wscale", 1.0)), float(def.get("wglow", 0.0)))
    if String(def.get("off", "")) != "":
        Gear.equip(_body, String(def["off"]), "handslot.l", "offhand", float(def.get("wscale", 1.0)), float(def.get("wglow", 0.0)))
    max_hp = float(def.get("boss_hp", float(def.get("hp", 1.0)) * 30.0))
    hp = max_hp
    if bool(def.get("boss", false)):
        _trappings()            # L29a sets phase_count at the top of _ready, before any bail-out
    _label()
    Monster.voice(self, false)            # S2: it makes itself known (one voice a beat, the biggest / nearest)
    # SV-176 e18: fully constructed; waiters on setup_complete proceed.
    setup_complete.emit()

static var _ual: Array = []

## Mr E 16 Dec: the dragon's resting mesh, wings and all, is 1.8x the height of the dragon as it flies, so sizing
## from it drew every wyrm at just over half its h. Its h is now the height seen on screen.
const DRAGON_POSED := 0.556
func _is_dragon() -> bool:
    return String(def.get("path", "")).ends_with("Dragon.glb")

func _posed() -> float:
    return DRAGON_POSED if _is_dragon() else 1.0

## bounds of every visible mesh, in the space of `top` (node transforms only;
## does not depend on the tree having resolved globals yet)
func _local_bounds(top: Node3D) -> AABB:
    var box := AABB()
    var first := true
    var st: Array = [[top, Transform3D.IDENTITY]]
    while not st.is_empty():
        var e: Array = st.pop_back()
        var c: Node = e[0]
        var xf: Transform3D = e[1]
        if c is MeshInstance3D and (c as MeshInstance3D).visible and (c as MeshInstance3D).mesh:
            var ab: AABB = xf * (c as MeshInstance3D).get_aabb()
            box = ab if first else box.merge(ab)
            first = false
        for g in c.get_children():
            if g is HealthBar3D:
                continue      # the bar sits above the height: measuring it made it climb every frame
            var gx := xf * (g as Node3D).transform if g is Node3D else xf
            st.append([g, gx])
    return box

## SV-206-D: mayo-fallback material. Walk every MeshInstance3D under `root`
## and apply a family-tinted StandardMaterial3D override to any surface whose
## material has `albedo_texture == null` AND an albedo_color brighter than
## ~0.9 (r,g,b). Fires for GLBs that imported without their materials
## resolving - live verify saw townsfolk, bandits and some buildings ship as
## pure-white "mayonnaise". Log once per unique MeshInstance3D node name.
## `kind` picks the tint: bandit / scholar / villager / undead / pantheon /
## fiend / beast / wyrm / building_wall / building_roof (free text). Sites
## pass the character family or a building hint; unknown values fall back to
## the tan villager colour.
static var _mayo_logged := {}
static var _miniboss_anim_logged := {}
## SV-207-E: per-name log dedup for the post-spawn hook (so every raider
## spawn doesn't print; we only want to see which types are hit).
static var _mayo_spawn_logged := {}
## SV-214-D: cap of 40 miss-trace prints per boot so triage buffer stays readable.
static var _miss_count := 0
static func _is_garment_name(nm: String) -> bool:
    var l := nm.to_lower()
    for w in ["robe", "tunic", "shirt", "cloak", "cape", "dress", "garment", "outfit"]:
        if l.contains(w):
            return true
    return false

static var _tunic_sh: Shader = null
static func _tunic_shader() -> Shader:
    if _tunic_sh == null:
        _tunic_sh = Shader.new()
        _tunic_sh.code = """shader_type spatial;
uniform vec4 top : source_color;
uniform vec4 bottom : source_color;
uniform vec4 belt : source_color;
uniform vec4 skin : source_color;
uniform vec4 hat : source_color;
uniform float y0;
uniform float hh;
varying float ny;
void vertex() { ny = (VERTEX.y - y0) / hh; }
void fragment() {
    vec3 c = top.rgb;
    if (ny < 0.40) { c = bottom.rgb; }
    if (ny >= 0.40 && ny < 0.46) { c = belt.rgb; }
    if (ny >= 0.60) { c = skin.rgb; }
    if (ny >= 0.77) { c = hat.rgb; }
    ALBEDO = c;
    ROUGHNESS = 0.85;
}"""
    return _tunic_sh

static func apply_mayo_fallback(root: Node, kind: String) -> void:
    if root == null:
        return
    var tint: Color
    match kind:
        "bandit":        tint = Color(0.40, 0.25, 0.15)
        "scholar":       tint = Color(0.50, 0.50, 0.55)
        "villager":      tint = Color(0.75, 0.60, 0.40)
        "undead":        tint = Color(0.60, 0.65, 0.50)
        "the fallen":    tint = Color(0.60, 0.65, 0.50)
        "fiend":         tint = Color(0.56, 0.30, 0.22)
        "beast":         tint = Color(0.52, 0.42, 0.26)
        "wyrm":          tint = Color(0.58, 0.44, 0.22)
        "pantheon":      tint = Color(0.78, 0.22, 0.26)
        "ooze":          tint = Color(0.35, 0.60, 0.30)
        "building_roof": tint = Color(0.45, 0.30, 0.20)
        "building_wall": tint = Color(0.93, 0.89, 0.79)   # Mr E: flat khaki read as dirt; lime-plaster instead
        _:               tint = Color(0.75, 0.60, 0.40)
    # SV-211-B: per-building-part tints applied only when the surface
    # belongs to a roof / shingle / thatch / tile / door / shutter sub-
    # mesh (detected by node name). Walls keep the stone fallback above
    # (Mr E's directive: "building WALLS keep stone; ROOFS/DOORS/
    # SHUTTERS/THATCH get brown-wood or iron tint"). Gates on building
    # kinds only so the character gate is untouched.
    var _roof_tint := Color(0.42, 0.26, 0.17)      # dark weathered wood / shingle
    var _thatch_tint := Color(0.55, 0.42, 0.22)    # warm straw
    var _door_tint := Color(0.36, 0.22, 0.13)      # oiled oak / iron-banded
    var _tile_tint := Color(0.48, 0.32, 0.22)      # fired clay tile
    var st: Array = [root]
    while not st.is_empty():
        var n: Node = st.pop_back()
        var _is_mesh := n is MeshInstance3D and (n as MeshInstance3D).mesh != null
        var _skip := false
        if _is_mesh:
            var _nm := String((n as MeshInstance3D).name)
            # FX-2: the log showed a lowercase 'lantern' getting mayo'd (the list below is
            # case-sensitive). Only lantern/glow are matched case-insensitively - lower-casing
            # short entries like "rat"/"cow"/"bat" would swallow Pirate/Cowl/Combat meshes.
            var _nm_skip := _nm.to_lower()
            if _nm_skip.contains("lantern") or _nm_skip.contains("glow") or _nm_skip.contains("selectring"):   # FX-18 N
                _skip = true
            # FX-6 I: flowers/bushes/plants PLANTED inside a building scene are descendants of it; keep their real colour.
            if not _skip and (kind == "building_wall" or kind == "building_roof"):
                var _anc: Node = n.get_parent()
                while _anc != null and _anc != root:
                    var _al := String(_anc.name).to_lower()
                    if _al.contains("flower") or _al.contains("bush") or _al.contains("fern") or _al.contains("plant") or _al.contains("grass"):
                        _skip = true
                        break
                    _anc = _anc.get_parent()
            # FX-22-parallel (Dec 13): the monster-name entries in this skip list
            # (Slime/Bat/Rat/Spider/Frog/Snake/Wasp/Skeleton_) used to bail out on
            # EVERY mesh with that name, including the GLB root meshes of vanilla
            # monsters that still needed family tint. Now the monster-name skips
            # only apply when the mesh ALREADY has a material with a texture
            # (meaning it's a textured kaykit kit that should stay as-is). Vanilla
            # untextured meshes fall through to mayo analysis so slimes/bats/etc.
            # get their family color. "eq_"/"Eye"/"Lantern"/"Light"/"Glow" stay
            # unconditional because those are equipment / light sources that
            # should always keep their own look.
            var _has_tex := false
            if _is_mesh and (n as MeshInstance3D).mesh.get_surface_count() > 0:
                var _m0: Material = (n as MeshInstance3D).get_active_material(0)
                if _m0 is StandardMaterial3D and (_m0 as StandardMaterial3D).albedo_texture != null:
                    _has_tex = true
            for _bad in ["eq_", "Eye", "Lantern", "Light", "Glow"]:
                if _nm.contains(_bad):
                    _skip = true
                    break
            if not _skip and _has_tex:
                for _bad in ["Skeleton_", "Slime", "Bat", "Sheep", "Cow", "Pig", \
                            "Chicken", "Rat", "Frog", "Snake", "Wasp", "Spider"]:
                    if _nm.contains(_bad):
                        _skip = true
                        break
        if _is_mesh and not _skip:
            var mi: MeshInstance3D = n
            var cnt := mi.mesh.get_surface_count()
            for i in range(cnt):
                var m: Material = mi.get_active_material(i)
                var mayo := false
                var _gray_hit := false
                var _body_hit := false
                var _wide_hit := false
                if m == null:
                    mayo = true
                elif m is StandardMaterial3D:
                    var sm := m as StandardMaterial3D
                    var c := sm.albedo_color
                    if sm.emission_enabled:
                        mayo = false
                    else:
                        var _is_white := sm.albedo_texture == null and c.r > 0.9 and c.g > 0.9 and c.b > 0.9
                        var _is_character_kind := kind == "bandit" or kind == "scholar" \
                                or kind == "villager" or kind == "undead" or kind == "the fallen" \
                                or kind == "fiend" or kind == "beast" or kind == "wyrm" \
                                or kind == "pantheon"
                        # FX-4-A: untextured character BODY part in a pale mid-saturation colour.
                        # Mr E's J dump of Bran Coalfoot (miner): Body albedo (0.66,0.70,0.76), tex null -
                        # sat 0.13 / val 0.76 slipped under SV-215 _pale (sat<0.08, val>0.9) and FX-2
                        # _gray_hit (|r-g|,|g-b| < 0.03). Gated on mesh name + no texture so textured
                        # KayKit characters are never touched.
                        if _is_character_kind and sm.albedo_texture == null and not _is_white:
                            var _bnm := String((n as MeshInstance3D).name)
                            if _bnm in ["Body", "Head", "Hat", "Hood", "Cape", "ArmLeft", "ArmRight", "LegLeft", "LegRight"] \
                                    or _bnm.begins_with("Body") or _bnm.begins_with("Head") or _bnm.begins_with("Leg") or _bnm.begins_with("Arm") \
                                    or _is_garment_name(_bnm):   # FX-8 H3: a cream robe/tunic over a fine body
                                var _bmx: float = maxf(maxf(c.r, c.g), c.b)
                                var _bmn: float = minf(minf(c.r, c.g), c.b)
                                var _bsat: float = 0.0 if _bmx <= 0.0 else (_bmx - _bmn) / _bmx
                                if _bsat < 0.25 and _bmx >= 0.5 and _bmx <= 0.9:
                                    _body_hit = true
                                # FX-14: UNTEXTURED body-part branch. Five confirmed civilians (Stonehand, Quarryman,
                                # Thatcher, both Coalfoots) are solid-colour Body meshes with no texture and no override
                                # at val 0.75-0.96, any saturation. Any untextured body part with value > 0.60 is a
                                # missing import. Monster kinds keep vivid colours (sat >= 0.35 stays) so a red demon is not greyed.
                                if not _body_hit and _bmx > 0.60:
                                    var _civ := kind == "villager" or kind == "bandit" or kind == "scholar"
                                    if _civ or _bsat < 0.35:
                                        _body_hit = true
                                        var _uk := "UNTEX|" + _bnm + "|" + kind + "|" + str(c)
                                        if not _mayo_logged.has(_uk) and _mayo_logged.size() < 400:
                                            _mayo_logged[_uk] = true
                                            print("[UNTEXTURED-FALLBACK] applied to ", _bnm, " (", kind, ") albedo=", c)
                        # FX-14 second branch (Skeleton-Warrior class): a TEXTURE with a pale non-neutral albedo tint on top
                        # (0.78,0.82,0.58 on skeleton_texture.png). sat > 0.10 spares neutral (1,1,1) identity albedos (Mage).
                        # Monster kinds only - townsfolk clothing variation is a deliberate tint.
                        if _is_character_kind and sm.albedo_texture != null and kind != "villager" and kind != "bandit" and kind != "scholar":
                            var _tmx2: float = maxf(maxf(c.r, c.g), c.b)
                            var _tmn2: float = minf(minf(c.r, c.g), c.b)
                            var _tsat2: float = 0.0 if _tmx2 <= 0.0 else (_tmx2 - _tmn2) / _tmx2
                            if _tmx2 > 0.60 and _tmx2 < 0.98 and _tsat2 > 0.10 and _tsat2 < 0.40:
                                var _dsm := sm.duplicate() as StandardMaterial3D
                                _dsm.albedo_color = Color(1, 1, 1, c.a)
                                (n as MeshInstance3D).set_surface_override_material(i, _dsm)
                                var _tk := "TINT|" + String((n as MeshInstance3D).name) + "|" + kind
                                if not _mayo_logged.has(_tk):
                                    _mayo_logged[_tk] = true
                                    print("[TINT-STRIP] applied to ", (n as MeshInstance3D).name, " (", kind, ") old_albedo=", c)
                        _gray_hit = _is_character_kind \
                                and sm.albedo_texture == null \
                                and c.r >= 0.30 and c.r <= 0.90 \
                                and absf(c.r - c.g) < 0.03 \
                                and absf(c.g - c.b) < 0.03  # FX-2: truly flat grey only; pale skin (r-g~0.07) no longer trips
                        # SV-214-D: BROADENED building detection. SV-211 only
                        # checked meshes whose NAME contained roof/shingle/etc,
                        # so green roofs with generic mesh names slipped past.
                        # Now EVERY building mesh (both wall + roof kinds) is
                        # eligible for the wrong_green / wrong_blue check.
                        var _is_building_mesh := kind == "building_wall" or kind == "building_roof"
                        var _is_building_part := false
                        if _is_building_mesh:
                            var _mlow := String((n as MeshInstance3D).name).to_lower()
                            if _mlow.contains("roof") or _mlow.contains("shingle") \
                                    or _mlow.contains("thatch") or _mlow.contains("tile") \
                                    or _mlow.contains("door") or _mlow.contains("shutter"):
                                _is_building_part = true
                        # SV-214-D/E: albedo-based wide detector (no texture).
                        if (_is_character_kind or _is_building_part) \
                                and sm.albedo_texture == null and not _is_white and not _gray_hit:
                            var _mx: float = maxf(maxf(c.r, c.g), c.b)
                            var _mn: float = minf(minf(c.r, c.g), c.b)
                            var _sat: float = 0.0 if _mx <= 0.0 else (_mx - _mn) / _mx
                            var _val: float = _mx
                            # SV-215-A: TIGHT mayo-only match. Old thresholds
                            # (_sat<0.3 _val>0.6 for _pale, _val>0.75 for
                            # _bright_flat) matched the ENTIRE KayKit palette
                            # and clobbered legitimate color on trees, animals,
                            # villagers, props, walls - every scene surface
                            # read "vanilla" to Mr E on cruzader retest.
                            # Narrow _pale to actual cream/mayo (near-white,
                            # near-grey) and kill _bright_flat entirely.
                            var _pale := (_sat < 0.08) and (_val > 0.9)
                            var _bright_flat := false
                            var _wrong_green := _is_building_part and c.g > 0.4 and c.g > c.r * 1.3 and c.g > c.b * 1.3
                            var _wrong_blue := _is_building_part and c.b > 0.4 and c.b > c.r * 1.3 and c.b > c.g * 1.3
                            _wide_hit = _pale or _wrong_green or _wrong_blue
                        # SV-214-D: when a material has an albedo texture we
                        # couldn't judge before. Sample the texture's centre
                        # pixel - a flat solid-fill texture that is pale, cream,
                        # or a wrong green/blue reveals the same import-fail as
                        # a null-texture albedo. Only sample once per material
                        # (cache on meta of the SM itself keyed by resource id)
                        # to avoid a GPU readback storm every frame.
                        # Mr E 16 Dec: a palette atlas is not a flat fill - its centre pixel says nothing
                        # about the body. The Quaternius monsters lost all their colours to this.
                        if not mayo and sm.albedo_texture != null \
                                and not String(sm.albedo_texture.resource_path).contains("Atlas") \
                                and (_is_character_kind or _is_building_mesh) \
                                and not sm.emission_enabled:
                            var _tex := sm.albedo_texture
                            var _sampled: Color = Color(0, 0, 0, 0)
                            var _have_sample := false
                            # Cache per-texture to avoid repeat GPU reads.
                            if _tex.has_meta("centre_sample_sv"):
                                _sampled = _tex.get_meta("centre_sample_sv")
                                _have_sample = true
                            else:
                                var _img: Image = null
                                if _tex.has_method("get_image"):
                                    _img = _tex.get_image()
                                if _img != null and _img.get_width() > 0 and _img.get_height() > 0:
                                    # SV-214-D: compressed textures (BC/DXT/ETC)
                                    # error on get_pixel() ("Can't get_pixel() on
                                    # compressed image, sorry." - image.cpp:3567).
                                    # Attempt decompress; skip on failure.
                                    if _img.is_compressed():
                                        if _img.decompress() != OK:
                                            _tex.set_meta("centre_sample_sv", Color(0, 0, 0, 0))
                                            continue
                                    _sampled = _img.get_pixel(_img.get_width() / 2, _img.get_height() / 2)
                                    _tex.set_meta("centre_sample_sv", _sampled)
                                    _have_sample = true
                            if _have_sample:
                                # Apply detector logic to the sampled centre pixel.
                                var _tmx: float = maxf(maxf(_sampled.r, _sampled.g), _sampled.b)
                                var _tmn: float = minf(minf(_sampled.r, _sampled.g), _sampled.b)
                                var _tsat: float = 0.0 if _tmx <= 0.0 else (_tmx - _tmn) / _tmx
                                var _tval: float = _tmx
                                # SV-215-A: mirror the narrowed threshold in
                                # the texture-sample path. Legitimate pastel
                                # textures (KayKit everything) pass through
                                # untouched; only actual cream-fill broken
                                # imports still trip the fallback.
                                var _tpale := (_tsat < 0.08) and (_tval > 0.9)
                                var _tbright_flat := false
                                var _twrong_green := _is_building_mesh and _sampled.g > 0.4 \
                                        and _sampled.g > _sampled.r * 1.3 \
                                        and _sampled.g > _sampled.b * 1.3
                                var _twrong_blue := _is_building_mesh and _sampled.b > 0.4 \
                                        and _sampled.b > _sampled.r * 1.3 \
                                        and _sampled.b > _sampled.g * 1.3
                                var _tex_hit := _tpale or _twrong_green or _twrong_blue
                                if _tex_hit:
                                    _wide_hit = true
                                else:
                                    # SV-214-D: miss trace - we inspected a
                                    # building/character texture but didn't
                                    # flag it. Mr E's screenshots should name
                                    # specific meshes that still look wrong.
                                    # SV-214-D: cap miss-trace output at 40
                                    # unique entries per boot or the triage
                                    # buffer fills with 3000+ lines of the
                                    # same mesh names across many instances.
                                    var _miss_key := String(mi.name) + "|miss|" + kind
                                    if not _mayo_logged.has(_miss_key) and _miss_count < 40:
                                        _mayo_logged[_miss_key] = true
                                        _miss_count += 1
                                        if _is_building_mesh:
                                            print("[WRONG-GREEN-MISS] ", mi.name, " kind=", kind,
                                                " texture-centre=", _sampled, " not-flagged (", _miss_count, "/40)")
                                        else:
                                            print("[WIDE-FALLBACK-MISS] ", mi.name, " kind=", kind,
                                                " texture-centre=", _sampled, " not-flagged (", _miss_count, "/40)")
                        mayo = _is_white or _gray_hit or _wide_hit or _body_hit
                if mayo:
                    var fb := StandardMaterial3D.new()
                    # SV-211-B: per-mesh-part tint override for buildings.
                    # If this surface belongs to a roof / shingle / thatch /
                    # tile / door / shutter sub-mesh, pick a part-appropriate
                    # tint instead of the generic building_wall stone colour.
                    # Mesh name matching is case-insensitive via String.to_lower.
                    var _fb_tint := tint
                    var _tunic_body := false
                    if kind == "building_wall" or kind == "building_roof":
                        var _nm_lo := String((n as MeshInstance3D).name).to_lower()
                        if _nm_lo.contains("thatch"):
                            _fb_tint = _thatch_tint
                        elif _nm_lo.contains("shingle") or _nm_lo.contains("roof"):
                            _fb_tint = _roof_tint
                        elif _nm_lo.contains("tile"):
                            _fb_tint = _tile_tint
                        elif _nm_lo.contains("door") or _nm_lo.contains("shutter"):
                            _fb_tint = _door_tint
                    # FX-18 D: a civilian's untextured Body is the CLOTHES, not skin. Flat skin-tan on it made the
                    # bare-mannequin townsfolk Mr E sees (Coalfoots, Stonehands...). Give it a muted tunic colour
                    # picked per person; Head/Arm/Leg keep the skin tint.
                    if _body_hit and kind == "villager" and String(mi.name).begins_with("Body"):
                        # FIX-COLORS (Dec 14 live): muted undyed-wool earth tones only; the old set had bright red/orange/purple
                        var _tunics := [Color(0.40, 0.30, 0.20), Color(0.33, 0.33, 0.25), Color(0.36, 0.30, 0.26),
                                Color(0.42, 0.37, 0.28), Color(0.30, 0.30, 0.30), Color(0.34, 0.27, 0.22),
                                Color(0.38, 0.35, 0.30), Color(0.31, 0.34, 0.28)]
                        _fb_tint = _tunics[int(root.get_instance_id()) % _tunics.size()]
                        _tunic_body = true
                    fb.albedo_color = _fb_tint
                    fb.roughness = 0.75
                    # Walls and roofs get a slight triplanar tile to break up
                    # the flat colour; characters stay flat so the family tint
                    # reads clean.
                    if kind == "building_wall" or kind == "building_roof":
                        fb.uv1_triplanar = true
                        fb.uv1_scale = Vector3(0.35, 0.35, 0.35)
                    mi.set_surface_override_material(i, fb)
                    if _tunic_body and mi.mesh != null:
                        # FX-19 B: three colour regions on one mesh (tunic / belt / trousers), banded by height
                        var _bb := mi.mesh.get_aabb()
                        var _sh := _tunic_shader()
                        var _sm := ShaderMaterial.new()
                        _sm.shader = _sh
                        var _pants := [Color(0.27, 0.20, 0.13), Color(0.24, 0.25, 0.27), Color(0.20, 0.23, 0.16), Color(0.33, 0.27, 0.20)]
                        var _belts := [Color(0.22, 0.15, 0.09), Color(0.28, 0.20, 0.12), Color(0.18, 0.13, 0.08), Color(0.30, 0.24, 0.16)]   # dark leather
                        var _hid := int(root.get_instance_id())
                        _sm.set_shader_parameter("top", _fb_tint)
                        var _pc: Color = _pants[(_hid / 7) % _pants.size()]
                        var _bc: Color = _belts[(_hid / 3) % _belts.size()]
                        _sm.set_shader_parameter("bottom", _pc)
                        _sm.set_shader_parameter("belt", _bc)
                        var _skins := [Color(0.80, 0.62, 0.48), Color(0.66, 0.48, 0.34), Color(0.88, 0.72, 0.58), Color(0.50, 0.34, 0.24)]
                        var _hats := [Color(0.20, 0.14, 0.10), Color(0.30, 0.20, 0.12), Color(0.16, 0.18, 0.20), Color(0.42, 0.30, 0.16), Color(0.45, 0.42, 0.38)]
                        _sm.set_shader_parameter("skin", _skins[(_hid / 11) % _skins.size()])
                        _sm.set_shader_parameter("hat", _hats[(_hid / 5) % _hats.size()])
                        _sm.set_shader_parameter("y0", _bb.position.y)
                        _sm.set_shader_parameter("hh", maxf(_bb.size.y, 0.01))
                        mi.set_surface_override_material(i, _sm)
                    var key := String(mi.name) + "|" + kind
                    if not _mayo_logged.has(key):
                        _mayo_logged[key] = true
                        # SV-207-F / SV-210-C / SV-211-B: distinguish detector
                        # classes in the log so Mr E can tell which flavour
                        # each mesh hit. Building parts get their own tag.
                        var _is_bldg_part_log := kind == "building_wall" or kind == "building_roof"
                        if _is_bldg_part_log and _fb_tint != tint:
                            print("[BUILDING-PART] ", mi.name, " (", kind, ") -> ", _fb_tint)
                        elif _gray_hit:
                            print("[GRAY-FALLBACK] saturated-gray albedo overridden on ", mi.name, " (", kind, ")")
                        elif _body_hit:
                            print("[WIDE-FALLBACK] untextured pale body part overridden on ", mi.name, " (", kind, ") albedo=", (m as StandardMaterial3D).albedo_color)
                        elif _wide_hit:
                            print("[WIDE-FALLBACK] low-sat/high-bright albedo overridden on ", mi.name, " (", kind, ")")
                        else:
                            print("[FALLBACK] mayo-material applied to ", mi.name, " (", kind, ")")
        for c in n.get_children():
            st.append(c)

## SV-205-F: BFS walk for a Skeleton3D inside _body. Used to skip the UAL
## graft when the imported GLB has no armature (leech.glb and similar).
static func _has_skeleton3d(root: Node) -> bool:
    if root == null:
        return false
    var st: Array = [root]
    while not st.is_empty():
        var n: Node = st.pop_back()
        if n is Skeleton3D:
            return true
        for c in n.get_children():
            st.append(c)
    return false

## SV-207-C: track-sample size to decide whether a UAL library will resolve
## on the target skeleton. We look at 3 UE5 bones that EVERY UAL clip tracks
## and check if the target Skeleton3D has them. If < 50% hit, the graft is
## skipped - the monster keeps its built-in idle (or Delve's step-and-rock
## for unrigged bodies) and we print [ANIM-FAIL] once per monster name.
## This is the cheap "Option 2" fallback: no bone-name remap table, but no
## more fake "attack" states driving combat logic without any visual.
## SV-209-B: skeleton audit found UAL1/2 actually use `Head` (capital H),
## so the SV-207 lowercase `head` missed one hit. `find_bone` in Godot 4.7
## is case-sensitive. Fixed to `Head`. Also added an alternate probe set
## for Mixamo-style rigs (`Hips`, `Spine`, `Head`), since the Bestiary pool
## can carry a few rigs from that pipeline. The final hit count is
## maxi(primary, alternate), so a rig that matches EITHER convention passes
## the gate without lowering the stricter 2-of-3 threshold.
const UAL_PROBE_BONES := ["pelvis", "spine_01", "Head"]
const UAL_PROBE_BONES_ALT := ["Hips", "Spine", "Head"]

static var _anim_fail_logged := {}

## SV-207-C: walk `root` for a Skeleton3D and return it, or null.
static func _find_skeleton(root: Node) -> Skeleton3D:
    if root == null:
        return null
    var st: Array = [root]
    while not st.is_empty():
        var n: Node = st.pop_back()
        if n is Skeleton3D:
            return n as Skeleton3D
        for c in n.get_children():
            st.append(c)
    return null

## SV-207-C / SV-209-B: how many probe bones does `sk` actually expose?
## Returns max(primary, alternate) so a rig matching either UAL convention
## (UE5: pelvis / spine_01 / Head  OR  Mixamo-style: Hips / Spine / Head)
## clears the gate at 2 of 3 without us having to widen the threshold.
static func _ual_bone_hits(sk: Skeleton3D) -> int:
    if sk == null:
        return 0
    var hits := 0
    for b in UAL_PROBE_BONES:
        if sk.find_bone(String(b)) >= 0:
            hits += 1
    var hits_alt := 0
    for b in UAL_PROBE_BONES_ALT:
        if sk.find_bone(String(b)) >= 0:
            hits_alt += 1
    return maxi(hits, hits_alt)

## Dec 15 CC0 creatures: the GLBs carry no texture, so lay each coat PNG over the mesh whose name ends with its key
func _apply_skin(n: Node, skin: Dictionary) -> void:
    if n is MeshInstance3D:
        for key in skin:
            if String(n.name).ends_with(String(key)) and ResourceLoader.exists(String(skin[key])):
                var m := StandardMaterial3D.new()
                m.albedo_texture = load(String(skin[key]))
                m.roughness = 0.9
                (n as MeshInstance3D).material_override = m
                break
    for c in n.get_children():
        _apply_skin(c, skin)

func _graft_ual() -> void:
    # SV-207-C: skip the graft entirely when the target rig cannot resolve
    # the UE5 UAL bone names. Previously, Mr E on live retest saw raiders
    # idle through contact with heroes - the UAL "attack" clip was in the
    # library but every one of its ~195 tracks pointed at a bone name the
    # target skeleton did not expose, so AnimationPlayer played a noop. Now
    # we probe pelvis/spine_01/head; < 2 of 3 found = [ANIM-FAIL], no graft,
    # and the fallback _lunge() procedural swing runs instead (see
    # _play_now when _ap is null).
    var _sk := _find_skeleton(_body)
    var _hits := _ual_bone_hits(_sk)
    var _nm := String(def.get("name", "?"))
    if _hits < 2:
        if not _anim_fail_logged.has(_nm):
            _anim_fail_logged[_nm] = true
            print("[ANIM-FAIL] ", _nm, " UAL incompatible (bone hits=", _hits, "/3) - built-in idle + _lunge fallback only")
        return
    if _ual.is_empty():
        for p in ["res://assets/monsters/UAL1.glb", "res://assets/monsters/UAL2.glb"]:
            if not ResourceLoader.exists(p):
                continue
            var n: Node = (load(p) as PackedScene).instantiate()
            var st: Array = [n]
            while not st.is_empty():
                var c: Node = st.pop_back()
                if c is AnimationPlayer:
                    for ln in (c as AnimationPlayer).get_animation_library_list():
                        var lib: AnimationLibrary = (c as AnimationPlayer).get_animation_library(ln)
                        # SV-204-1: strip A_TPose from each UAL library before caching.
                        # The clip is authored against the UAL skeleton
                        # (pelvis / clavicle_l / foot_l / index_01_l / ...); when
                        # the library is grafted onto a monster whose rig doesn't
                        # expose those bones at that exact `Armature/Skeleton3D:`
                        # path (leech.glb ships with 0 joints), AnimationMixer's
                        # cache_build logs a warning per track - 9,632 warnings
                        # in one 5-min raid on live verify. Nothing in Monster.gd
                        # or the Bestiary A_UAL map references A_TPose, so
                        # dropping it is safe and surgical.
                        if lib.has_animation("A_TPose"):
                            lib.remove_animation("A_TPose")
                        _ual.append(lib)
                for g in c.get_children():
                    st.append(g)
            n.free()
    var ap := AnimationPlayer.new()
    _body.add_child(ap)
    ap.root_node = NodePath("..")
    for i in range(_ual.size()):
        ap.add_animation_library("ual%d" % i if i > 0 else "", _ual[i])
    _ap = ap

func _tint(n: Node, col: Color, glow: Color) -> void:
    if n is MeshInstance3D and not String(n.name).begins_with("eq_"):
        var mi: MeshInstance3D = n
        if mi.mesh:
            for i in range(mi.mesh.get_surface_count()):
                var src: Material = mi.get_active_material(i)
                var d: StandardMaterial3D = (src as StandardMaterial3D).duplicate() if src is StandardMaterial3D else StandardMaterial3D.new()
                d.albedo_color = d.albedo_color * col
                if glow != Color(0, 0, 0):
                    d.emission_enabled = true
                    d.emission = glow
                    d.emission_energy_multiplier = 0.18
                mi.set_surface_override_material(i, d)
    for c in n.get_children():
        if not String(c.name).begins_with("eq_"):
            _tint(c, col, glow)

func _height() -> float:
    if _body and _is_dragon() and def.has("h"):
        return _body.position.y + float(def["h"])
    if _body:
        var lb := _local_bounds(self)
        if lb.size.y > 0.01:
            return lb.end.y
    var box := AABB()
    var first := true
    var st: Array = [_body]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is MeshInstance3D and (c as MeshInstance3D).visible:
            var ab: AABB = (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
            box = ab if first else box.merge(ab)
            first = false
        for g in c.get_children():
            if not g is HealthBar3D:
                st.append(g)
    return box.end.y - global_position.y if not first else 2.0

func _label() -> void:
    var boss := bool(def.get("boss", false))
    var lb := Label3D.new()
    # S88 (Mr. E, 21 Nov 10:17): the boss title leaves the HUD, so this plate IS the boss's title -
    # its NAME only, like any other creature. The epithet used to ride a second line at lord size,
    # sat on the health bar and ran off a 1080 frame for the written variants (measured S88); it is
    # still spoken whole in the Chronicle as the lord rises (Delve: "X rises. <note>.").
    lb.text = String(def.get("name", "?"))
    lb.font_size = 72 if boss else 40
    lb.pixel_size = 0.009 if boss else 0.005
    lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    lb.outline_size = 18
    lb.outline_modulate = Color(0, 0, 0, 0.9)
    lb.modulate = (def.get("aura", Color(1, 0.8, 0.4)) as Color).lightened(0.3) if boss else Color(1.0, 0.55, 0.45)
    lb.visibility_range_end = 90.0 if boss else 60.0
    lb.name = "name_tag"
    if boss:
        # S88: grow UP from the anchor, so the plate (which scales with camera distance) can never
        # sink onto the health bar that sits 0.25 m under it
        lb.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
    add_child(lb)
    lb.position = Vector3(0, _height() + 0.5, 0)

## a great wyrm reads as dangerous: burning eyes and a crest of spines down neck, back and tail
func _menace(col: Color) -> void:
    var eye := StandardMaterial3D.new()
    eye.albedo_color = col
    eye.emission_enabled = true
    eye.emission = col
    eye.emission_energy_multiplier = 5.0
    for mi: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
        for i in mi.mesh.get_surface_count():
            var src := mi.mesh.surface_get_material(i)
            if src != null and src.resource_name == "Eyes":
                mi.set_surface_override_material(i, eye)
    var skels := _body.find_children("*", "Skeleton3D", true, false)
    if skels.is_empty():
        return
    var sk := skels[0] as Skeleton3D
    var bone_white := StandardMaterial3D.new()
    bone_white.albedo_color = Color(0.93, 0.89, 0.76)
    bone_white.emission_enabled = true
    bone_white.emission = col
    bone_white.emission_energy_multiplier = 0.5
    var h := float(def.get("h", 9.0))
    # [bone, spine length, how far above the bone the back is, how far behind it] - all in parts of h
    for e: Array in [["Head", 0.11, 0.13, 0.03], ["Neck", 0.13, 0.085, 0.07], ["Body", 0.17, 0.12, 0.10],
            ["Tail1", 0.13, 0.06, 0.02], ["Tail2", 0.10, 0.045, 0.02], ["Tail3", 0.075, 0.035, 0.02]]:
        if sk.find_bone(String(e[0])) < 0:
            continue
        var at := BoneAttachment3D.new()
        at.bone_name = String(e[0])
        sk.add_child(at)
        var cm := CylinderMesh.new()
        cm.top_radius = 0.0
        cm.bottom_radius = h * float(e[1]) * 0.28
        cm.height = h * float(e[1])
        cm.radial_segments = 5
        var spine := MeshInstance3D.new()
        spine.name = "eq_spine"
        spine.mesh = cm
        spine.material_override = bone_white
        at.add_child(spine)
        var bone_at: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(String(e[0]))).origin
        var fwd := global_transform.basis.z.normalized()
        var up := (Vector3.UP - fwd * 0.45).normalized()                    # raked back
        var side := up.cross(fwd).normalized()
        spine.global_transform = Transform3D(Basis(side, up, side.cross(up)),
                bone_at + Vector3.UP * h * float(e[2]) - fwd * h * float(e[3]))

func _trappings() -> void:
    if _is_dragon():
        _menace(def.get("aura", Color(1, 0.8, 0.4)))
    var col: Color = def.get("aura", Color(1, 0.8, 0.4))
    var sc := float(def.get("scale", 1.0))
    var r := clampf(_height() * 0.5, 1.6, 6.0)
    _aura = MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = r
    cm.bottom_radius = r
    cm.height = 0.02
    _aura.mesh = cm
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.albedo_color = Color(col.r, col.g, col.b, 0.35)
    _aura.material_override = m
    _aura.position = Vector3(0, 0.04, 0)
    add_child(_aura)
    var ring := MeshInstance3D.new()
    var tm := TorusMesh.new()
    tm.inner_radius = r * 0.96
    tm.outer_radius = r * 1.04
    ring.mesh = tm
    var rm := StandardMaterial3D.new()
    rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    rm.albedo_color = col
    rm.emission_enabled = true
    rm.emission = col
    rm.emission_energy_multiplier = 2.5
    ring.material_override = rm
    ring.position = Vector3(0, 0.06, 0)
    add_child(ring)
    # a crown of light: points of flame circling the head
    var crown := Node3D.new()
    crown.name = "crown"
    crown.position = Vector3(0, _height() + 0.15, 0)        # _height already includes lift
    add_child(crown)
    for i in range(7):
        var a := TAU * float(i) / 7.0
        var spike := MeshInstance3D.new()
        var pm := PrismMesh.new()
        pm.size = Vector3(0.22, 0.45, 0.1)
        spike.mesh = pm
        spike.material_override = rm
        spike.position = Vector3(cos(a) * 0.55, 0, sin(a) * 0.55) * clampf(sc * 0.35, 0.8, 2.0)
        spike.rotation.y = -a
        crown.add_child(spike)
    var l := OmniLight3D.new()
    l.light_color = col
    l.light_energy = 2.5
    l.omni_range = r * 3.0
    l.position = Vector3(0, _height() * 0.6, 0)
    add_child(l)
    var motes := GPUParticles3D.new()
    motes.amount = 60
    motes.lifetime = 3.0
    var pmat := ParticleProcessMaterial.new()
    pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
    pmat.emission_ring_radius = r
    pmat.emission_ring_inner_radius = r * 0.8
    pmat.emission_ring_height = 0.1
    pmat.emission_ring_axis = Vector3(0, 1, 0)
    pmat.direction = Vector3(0, 1, 0)
    pmat.spread = 10.0
    pmat.initial_velocity_min = 0.6
    pmat.initial_velocity_max = 1.6
    pmat.gravity = Vector3.ZERO
    pmat.scale_min = 0.6
    pmat.scale_max = 1.2
    pmat.color = col
    motes.process_material = pmat
    var sm := SphereMesh.new()
    sm.radius = 0.06
    sm.height = 0.12
    sm.material = rm
    motes.draw_pass_1 = sm
    add_child(motes)

## L27b: a strained creature's particle tell - ONE small cheap emitter per
## monster. kind -> motion: ember rises, drip falls, wisp drifts sideways,
## spark flickers fast and short, spore hangs slow. Colour from the strain.
func _strain_motes(kind: String, col: Color) -> void:
    var h := float(def.get("h", 1.8))
    var p := GPUParticles3D.new()
    p.name = "strain_motes"
    p.amount = 10
    var pm := ParticleProcessMaterial.new()
    pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    pm.emission_box_extents = Vector3(h * 0.22, h * 0.35, h * 0.22)
    pm.gravity = Vector3.ZERO
    pm.color = Color(col.r, col.g, col.b, 0.85)
    var size := 0.05
    match kind:
        "ember":
            p.lifetime = 1.6
            pm.direction = Vector3(0, 1, 0); pm.spread = 15.0
            pm.initial_velocity_min = 0.5; pm.initial_velocity_max = 1.0
        "drip":
            p.lifetime = 1.2
            pm.direction = Vector3(0, -1, 0); pm.spread = 5.0
            pm.initial_velocity_min = 0.4; pm.initial_velocity_max = 0.9
            pm.gravity = Vector3(0, -2.0, 0)
        "wisp":
            p.lifetime = 2.4
            pm.direction = Vector3(1, 0.15, 0); pm.spread = 180.0
            pm.initial_velocity_min = 0.15; pm.initial_velocity_max = 0.45
            size = 0.065
        "spark":
            p.lifetime = 0.5
            pm.direction = Vector3(0, 1, 0); pm.spread = 180.0
            pm.initial_velocity_min = 1.2; pm.initial_velocity_max = 2.2
            size = 0.035
        _:  # "spore" and anything new: slow hang
            p.lifetime = 3.0
            pm.direction = Vector3(0, -0.2, 0); pm.spread = 180.0
            pm.initial_velocity_min = 0.05; pm.initial_velocity_max = 0.2
            size = 0.06
    p.process_material = pm
    var sm := SphereMesh.new()
    sm.radius = size
    sm.height = size * 2.0
    sm.radial_segments = 6
    sm.rings = 3
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = col
    mat.emission_enabled = true
    mat.emission = col
    mat.emission_energy_multiplier = 1.6
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    sm.material = mat
    p.draw_pass_1 = sm
    p.position = Vector3(0, h * 0.5, 0)
    add_child(p)

## Anything outside (Delve, raids) drives the body through _play. The body's
## own idle (state IDLE) waits until nobody has driven it for a moment - it used
## to replay "idle" every frame, so every walk and every swing a fight asked for
## was undone the next frame and creatures glided frozen across the floor.
## A one-shot (attack, cast, hit, summon, rise) owns the body until it ends; only
## death cuts it short.
const ONE_SHOTS := ["attack", "attack2", "cast", "hit", "summon", "rise"]
var _ext_t := -99.0
var _hold_until := -1.0
func _play(key: String) -> void:
    _ext_t = _t
    _play_now(key)

## mid one-shot (a swing, a rise, a hit): Delve does not walk it meanwhile
func busy() -> bool:
    return _t < _hold_until

var _step_h := -1.0
var _walking := false               # SYSTEM 10: Delve is walking it this frame (an unrigged body steps)
func _play_now(key: String) -> void:
    if _ap == null:
        _walking = key in ["walk", "run"]
        if key == "hit":
            _flinch()
        elif key in ["attack", "attack2", "cast"] and _t >= _hold_until:
            _lunge()
        return
    var an: Dictionary = def.get("anims", {})
    # L26a: a second swing where the body has one (bat, wyrm), now and then
    if key == "attack" and an.has("attack2") and _rng.randf() < 0.4:
        key = "attack2"
    var nm := clip_for(key)
    if nm == "":
        if key == "hit":
            _flinch()          # no reaction clip: the body itself recoils
        return
    if key != "die" and _t < _hold_until and not ONE_SHOTS.has(key):
        return
    if ONE_SHOTS.has(key):
        _ap.play(nm, 0.12)
        _ap.seek(0.0, true)
        var ln := _ap.get_animation(nm).length
        _hold_until = _t + clampf(ln * 0.9, 0.3, 2.0)
        if key in ["attack", "attack2", "cast"]:
            _swing_len = ln
            if String(an.get("hit", "")) == "":
                _thrust()           # the small simple rigs bite on the spot: the whole body darts at the mark with it
    elif _ap.current_animation != nm:
        _ap.play(nm, 0.2)

## a short dart forward and back on top of the attack clip (timing and damage are the clip's, as before)
var thrusts := 0
func _thrust() -> void:
    if _body == null or not is_inside_tree():
        return
    thrusts += 1
    var z0 := 0.0
    var reach := clampf(_height() * 0.35, 0.25, 0.7)
    var tw := create_tween()
    tw.tween_property(_body, "position:z", z0 - reach * 0.3, 0.12)
    tw.tween_property(_body, "position:z", z0 + reach, 0.12).set_ease(Tween.EASE_IN)
    tw.tween_property(_body, "position:z", z0, 0.25)

## ---- L26a: no creature stands frozen for want of a clip
## when the body lacks the asked-for clip, the nearest one it does have. A missing walk
## falls to run then idle (never nothing - that is the glide); a missing hit has no
## stand-in clip, Monster flinches procedurally instead.
const FALLBACK := {"run": ["walk"], "walk": ["run", "idle"], "idle": ["walk"], "cast": ["attack"],
    "summon": ["cast", "attack"], "rise": ["idle"], "attack": ["cast"], "attack2": ["attack"],
    "hit": [], "die": []}
func clip_for(key: String) -> String:
    if _ap == null:
        return ""
    var an: Dictionary = def.get("anims", {})
    var keys: Array = [key]
    keys.append_array(FALLBACK.get(key, []))
    for k in keys:
        var nm := String(an.get(k, ""))
        if nm != "" and _ap.has_animation(nm):
            return nm
    return ""

## when a swing lands: the contact point of the clip just started (about 0.42 of a
## melee swing - the blade comes down there), so Delve applies the blow then, not on the
## swing's first frame
const IMPACT_FRAC := 0.42
var _swing_len := 0.8
func impact() -> float:
    return clampf(_swing_len * IMPACT_FRAC / maxf(0.1, _ap.speed_scale if _ap else 1.0), 0.12, 0.6)

## the body recoils (no hit clip): tipped back and squashed for a beat, then home
var _flinch_tw: Tween
var _base_scale := Vector3.ZERO
var flinches := 0
func _flinch() -> void:
    if _body == null or not is_inside_tree():
        return
    flinches += 1
    # the rest size is read fresh unless a flinch is mid-way (enrage swells the body)
    if _flinch_tw and _flinch_tw.is_valid() and _flinch_tw.is_running():
        _flinch_tw.kill()
    else:
        _base_scale = _body.scale
    _body.scale = _base_scale
    _body.rotation.x = 0.0
    _flinch_tw = create_tween()
    _flinch_tw.tween_property(_body, "rotation:x", -0.22, 0.07).set_ease(Tween.EASE_OUT)
    _flinch_tw.parallel().tween_property(_body, "scale", _base_scale * Vector3(1.08, 0.86, 1.08), 0.07)
    _flinch_tw.tween_property(_body, "rotation:x", 0.0, 0.22).set_trans(Tween.TRANS_BACK)
    _flinch_tw.parallel().tween_property(_body, "scale", _base_scale, 0.22).set_trans(Tween.TRANS_BACK)

## SYSTEM 10: an unrigged body's swing - it rears back and drives forward at its mark, then home
var lunges := 0
func _lunge() -> void:
    if _body == null or not is_inside_tree():
        return
    lunges += 1
    _hold_until = _t + 0.45
    _swing_len = 0.5
    var z0 := _body.position.z
    var reach := clampf(_height() * 0.18, 0.12, 0.6)
    var tw := create_tween()
    tw.tween_property(_body, "position:z", z0 - reach * 0.4, 0.12).set_ease(Tween.EASE_OUT)
    tw.parallel().tween_property(_body, "rotation:x", -0.12, 0.12)
    tw.tween_property(_body, "position:z", z0 + reach, 0.10).set_ease(Tween.EASE_IN)
    tw.parallel().tween_property(_body, "rotation:x", 0.18, 0.10)
    tw.tween_property(_body, "position:z", z0, 0.22).set_trans(Tween.TRANS_BACK)
    tw.parallel().tween_property(_body, "rotation:x", 0.0, 0.22)

func _entering() -> bool:
    return _body.position.y < -0.05

## D83: with no ground given, a creature keeps the height it was put at. The old flat 0.0 sent
## every dungeon creature left in PATROL to world y 0 - 400 m above its floor.
func _gy(x: float, z: float) -> float:
    return float(ground_fn.call(x, z)) if ground_fn.is_valid() else global_position.y

func _process(delta: float) -> void:
    _t += delta
    _tick_flash(delta)
    Monster._voice_flush()
    if _body == null or state == S.DEAD:
        return
    _tick_wild()
    _tick_tag(delta)
    var lift := float(def.get("lift", 0.0))
    if _body.position.y < lift - 0.05 and get_tree() and _entering():
        return
    # unrigged bodies (imp, puglin) and every flyer get a bob
    var bob := 0.0
    if lift > 0.0:
        bob = sin(_t * 2.2) * 0.25
    # SYSTEM 10: an unrigged body (the art lane's static creatures, minibosses, lords) steps
    # instead of gliding - a small hop and a side-to-side rock while it walks, still at rest
    var step := 0.0
    if _ap == null and state == S.PATROL or _ap == null and _walking:
        var ph := _t * clampf(float(def.get("spd", 3.0)) * 2.2, 5.0, 14.0)
        if _step_h < 0.0:
            _step_h = clampf(_height() * 0.04, 0.02, 0.12)    # measured once, not every frame
        step = absf(sin(ph)) * _step_h
        # FX-17 (mini-boss/boss "just bouncing left and right"): heavy bodies lumber - a slow weight shift and a forward
        # lean instead of the quick side rock
        var _heavy := bool(def.get("boss", false)) or _height() > 2.4
        if _heavy:
            _body.rotation.z = sin(ph * 0.5) * 0.025
            _body.rotation.x = sin(ph) * 0.03
        else:
            _body.rotation.z = sin(ph) * 0.07
    elif _ap == null:
        _body.rotation.z = lerpf(_body.rotation.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))
        _body.rotation.x = lerpf(_body.rotation.x, 0.0, clampf(delta * 8.0, 0.0, 1.0))
        # fallback idle loop: breathe (a slow chest swell) and sway, so an unrigged body is never frozen
        if not has_meta("fx17_bs"):
            set_meta("fx17_bs", _body.scale)
        var _bs: Vector3 = get_meta("fx17_bs")
        var _br := sin(_t * 1.7 + float(get_instance_id() % 7)) * 0.018
        _body.scale = Vector3(_bs.x * (1.0 - _br * 0.5), _bs.y * (1.0 + _br), _bs.z * (1.0 - _br * 0.5))
        _body.rotation.y = sin(_t * 0.6) * 0.04
    if _ap == null and not Monster._miniboss_anim_logged.has(String(def.get("name", "?"))):
        Monster._miniboss_anim_logged[String(def.get("name", "?"))] = true
        print("[MINIBOSS-ANIM] ", def.get("name", "?"), " anim_player=false playing=procedural(breathe/lumber)")
    if not _entering():
        _body.position.y = lift + bob + step

    var crown := get_node_or_null("crown")
    if crown:
        crown.rotation.y += delta * 0.8
    if _aura:
        # L29a: the aura breathes faster and wider the deeper into its phases a lord is, so the
        # phase reads off the lord ITSELF - a viewer watching a pane should not have to find a
        # bar to see that something has changed.
        var beat := 1.6 + 0.9 * float(phase - 1)
        var k := (0.85 + 0.12 * float(phase - 1)) + sin(_t * beat) * (0.15 + 0.05 * float(phase - 1))
        _aura.scale = Vector3(k, 1, k)
    match state:
        S.IDLE:
            if _t - _ext_t > 0.3:
                _play_now("idle")
        S.PATROL:
            if _goal == Vector3.ZERO or global_position.distance_to(_goal) < 0.8:
                _goal = home + Vector3(_rng.randf_range(-roam, roam), 0, _rng.randf_range(-roam, roam))
            var to := _goal - global_position
            to.y = 0.0
            var d := to.normalized()
            var p := global_position + d * float(def.get("spd", 3.0)) * 0.35 * delta
            p.y = _gy(p.x, p.z)
            global_position = p
            rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), delta * 5.0)
            _play_now("walk")
        S.ATTACK:
            if target == null or not is_instance_valid(target):
                state = S.PATROL
                return
            var to2 := target.global_position - global_position
            to2.y = 0.0
            rotation.y = lerp_angle(rotation.y, atan2(to2.x, to2.z), delta * 6.0)
            _swing -= delta
            if _swing <= 0.0:
                _swing = 1.6
                if bool(def.get("casts", false)):
                    Spells.cast("bolt", self, target.global_position, false)
                    _play("cast")
                else:
                    _play("attack")
                    if _ap:
                        _ap.queue(String((def.get("anims", {}) as Dictionary).get("idle", "")))

## ---------------------------------------------------------------- ways (L1)
## a shot at `to`: casters throw the Spells bolt, a bowman looses a bone bolt
## that flies flat from the bow to the mark
var shots := 0
func shoot(to: Vector3) -> void:
    shots += 1
    var ways: Dictionary = def.get("ways", {})
    _play("attack" if not bool(def.get("casts", false)) else "cast")
    if _ap:
        _ap.queue(String((def.get("anims", {}) as Dictionary).get("idle", "")))
    var from := global_position + Vector3(0, _height() * 0.62, 0) + global_transform.basis.z * 0.4
    if bool(def.get("casts", false)):
        Spells.cast("bolt", self, to, false)
        return
    var root := get_tree().current_scene if get_tree().current_scene else get_parent()
    var bolt := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(0.05, 0.05, 0.75)
    bolt.mesh = bm
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(0.92, 0.88, 0.78)
    m.emission_enabled = true
    m.emission = Color(0.9, 0.85, 0.6) if String(ways.get("shot", "")) == "bolt_bone" else Color(1, 1, 1)
    m.emission_energy_multiplier = 0.6
    bolt.material_override = m
    bolt.top_level = true
    root.add_child(bolt)
    bolt.global_position = from
    if from.distance_to(to) > 0.1:
        bolt.look_at_from_position(from, to, Vector3.UP)
    var tw := bolt.create_tween()
    tw.tween_property(bolt, "global_position", to, clampf(from.distance_to(to) / 26.0, 0.08, 0.45))
    tw.tween_callback(bolt.queue_free)

## a grave-whelp's breath: a short stream of pale grave-fire at the mark
func breathe(to: Vector3) -> void:
    shots += 1
    Sfx.at("dragon_fire_breath", global_position + Vector3(0, _height() * 0.5, 0), 3.0)    # S2
    _play("attack")
    if _ap:
        _ap.queue(String((def.get("anims", {}) as Dictionary).get("idle", "")))
    var root := get_tree().current_scene if get_tree().current_scene else get_parent()
    var from := global_position + Vector3(0, _height() * 0.55, 0) + global_transform.basis.z * (_height() * 0.45)
    var col := Color(0.55, 1.0, 0.6)
    for i in range(7):
        var s := MeshInstance3D.new()
        var sm := SphereMesh.new()
        sm.radius = 0.08 + 0.05 * float(i)
        sm.height = sm.radius * 2.0
        s.mesh = sm
        var mm := StandardMaterial3D.new()
        mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mm.albedo_color = Color(col.r, col.g, col.b, 0.55)
        s.material_override = mm
        s.top_level = true
        root.add_child(s)
        s.global_position = from
        var tw := s.create_tween()
        tw.tween_interval(0.05 * float(i))
        tw.tween_property(s, "global_position", to + Vector3(randf_range(-0.6, 0.6), 0.3, randf_range(-0.6, 0.6)), 0.35)
        tw.parallel().tween_property(mm, "albedo_color:a", 0.0, 0.5)
        tw.tween_callback(s.queue_free)
    Spells._burst(root, to + Vector3(0, 0.3, 0), col)

## a raised dead: starts in the floor and climbs out (the KayKit awaken)
func rise() -> void:
    _play("rise")
    if _ap:
        _ap.queue(String((def.get("anims", {}) as Dictionary).get("idle", "")))
    var root := get_tree().current_scene if get_tree().current_scene else get_parent()
    Spells._burst(root, global_position + Vector3(0, 0.2, 0), Color(0.3, 0.9, 0.45))

## ---- L2 lord mechanics, the visible half (Delve does the numbers)
## a ring of the lord's own colour that rolls out to `r` along the floor
func nova(r: float) -> void:
    var col: Color = def.get("aura", Color(1, 0.8, 0.4))
    _play("cast" if (def.get("anims", {}) as Dictionary).has("cast") else "attack")
    if _ap:
        _ap.queue(String((def.get("anims", {}) as Dictionary).get("idle", "")))
    var root := get_tree().current_scene if get_tree().current_scene else get_parent()
    var ring := MeshInstance3D.new()
    var tm := TorusMesh.new()
    tm.inner_radius = 0.85
    tm.outer_radius = 1.0
    ring.mesh = tm
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.albedo_color = Color(col.r, col.g, col.b, 0.85)
    m.emission_enabled = true
    m.emission = col
    m.emission_energy_multiplier = 3.0
    ring.material_override = m
    ring.top_level = true
    root.add_child(ring)
    ring.global_position = global_position + Vector3(0, 0.25, 0)
    ring.scale = Vector3(0.5, 1.0, 0.5)
    var tw := ring.create_tween()
    tw.set_parallel(true)
    tw.tween_property(ring, "scale", Vector3(r, 2.5, r), 0.6).set_ease(Tween.EASE_OUT)
    tw.tween_property(m, "albedo_color:a", 0.0, 0.7)
    tw.chain().tween_callback(ring.queue_free)
    Spells._burst(root, global_position + Vector3(0, 0.5, 0), col)
    nova_count += 1
var nova_count := 0

## crosses the room in one beat onto `to` (Nightwing: too fast to see coming)
func swoop(to: Vector3, exact := false) -> void:
    var dest := to if exact else to + (global_position - to).normalized() * 1.4
    dest.y = global_position.y
    var tw := create_tween()
    tw.tween_property(self, "global_position", dest, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    _play("attack")
    var root := get_tree().current_scene if get_tree().current_scene else get_parent()
    Spells._burst(root, global_position + Vector3(0, 1.0, 0), def.get("aura", Color(0.5, 0.3, 0.9)))

## enraged: the aura and crown burn red and the body swells a little
var enraged := false
func enrage() -> void:
    if enraged:
        return
    enraged = true
    var red := Color(1.0, 0.18, 0.12)
    def["aura"] = red
    for c in get_children():
        if c is MeshInstance3D and (c as MeshInstance3D).material_override is StandardMaterial3D:
            var mm: StandardMaterial3D = (c as MeshInstance3D).material_override
            var a := mm.albedo_color.a
            mm.albedo_color = Color(red.r, red.g, red.b, a)
            if mm.emission_enabled:
                mm.emission = red
        if c is OmniLight3D:
            (c as OmniLight3D).light_color = red
    if _body:
        var tw := create_tween()
        tw.tween_property(_body, "scale", _body.scale * 1.1, 0.4)
    var root := get_tree().current_scene if get_tree().current_scene else get_parent()
    Spells._burst(root, global_position + Vector3(0, _height() * 0.5, 0), red)

## the scarborn glow never settles: it wanders the hue wheel like the scar's motes
var _wild_mats: Array = []
func _tick_wild() -> void:
    if not bool(def.get("wild", false)) or _flash_t > 0.0:
        return
    if _wild_mats.is_empty():
        var st: Array = [_body]
        while not st.is_empty():
            var c: Node = st.pop_back()
            if c is MeshInstance3D and not String(c.name).begins_with("eq_"):
                var mi: MeshInstance3D = c
                for i in range(mi.mesh.get_surface_count() if mi.mesh else 0):
                    var mat := mi.get_surface_override_material(i)
                    if mat is StandardMaterial3D:
                        _wild_mats.append(mat)
            for g in c.get_children():
                if not String(g.name).begins_with("eq_"):
                    st.append(g)
    var col := Color.from_hsv(fposmod(_t * 0.12 + float(get_instance_id() % 97) / 97.0, 1.0), 0.75, 1.0)
    for m in _wild_mats:
        (m as StandardMaterial3D).emission = col
        (m as StandardMaterial3D).emission_energy_multiplier = 0.35

## ---------------------------------------------------------------- combat polish
var hp := 10.0
var max_hp := 10.0
var _flash_t := 0.0
var _flash_mats: Array = []

## take a hit: white flash, hit animation, a number that floats up, death at 0
## ---------------------------------------------------------------- L29a: a lord has PHASES
## MEASURED BEFORE BUILDING: all eight canon lords already carry a real mechanic in
## Bestiary.LORD_WAYS (summon, nova, breath, swoop, shed, ward, venom, grudge, enrage), so the
## "each lord gets a mechanic" half of this item was already true. What did NOT exist was any
## notion of a PHASE - only three of the eight had a threshold that changed anything, and
## nothing exposed a phase for a bar to show. So that is what this adds, and nothing else: no
## new mechanics were invented on top of canon ones that already work.
## A lord stands in phase 1 at full health, 2 below PHASE_AT[0] and 3 below PHASE_AT[1]. Each
## step is announced by Delve and shows on the lord itself (the aura brightens and widens), so
## it reads on stream even for a viewer who never looks at a bar.
const PHASE_AT := [0.66, 0.33]
var phase := 1                      # 1..3; boss_bar and Delve read this
var phase_count := 1                # 1 for an ordinary creature, 3 for a lord

## L29a: the per-phase trapping. The aura brightens and the name tag follows it, so the change
## is visible on the lord rather than only in a number somewhere.
func _enter_phase() -> void:
    if _aura and _aura.material_override is StandardMaterial3D:
        var m := _aura.material_override as StandardMaterial3D
        var c: Color = m.albedo_color
        m.albedo_color = Color(c.r, c.g, c.b, minf(0.85, 0.35 + 0.18 * float(phase - 1)))
    var lb := get_node_or_null("tag")
    if lb is Label3D:
        (lb as Label3D).modulate = (def.get("aura", Color(1, 0.8, 0.4)) as Color).lightened(0.3 + 0.2 * float(phase - 1))
    phase_changed.emit(self, phase)

signal phase_changed(who: Monster, to: int)

## which phase this much health puts a lord in
static func phase_for(frac: float) -> int:
    if frac <= PHASE_AT[1]:
        return 3
    if frac <= PHASE_AT[0]:
        return 2
    return 1

## playable mode listens here for the feel of a hit (scripts/player/feel.gd)
static var on_hurt: Callable
static var number_font: Font          # playable mode's lettering for the numbers

func hurt(amount: float, crit := false, kind := "") -> void:
    if state == S.DEAD:
        return
    hp -= amount
    if on_hurt.is_valid():
        on_hurt.call(self, amount, crit)
    # L29a: a lord that crosses a threshold changes phase, visibly
    if phase_count > 1 and hp > 0.0:
        var now := phase_for(hp / maxf(1.0, max_hp))
        if now > phase:
            phase = now
            _enter_phase()
    Sfx.at("hit", global_position, HIT_DB + (3.0 if crit else 0.0))     # S3: under the weapon's own clash / impact
    show_result("crit" if crit else (kind if kind != "" else "hit"), amount)
    var fxroot := get_tree().current_scene if get_tree().current_scene else get_parent()
    if crit:
        Spells.fx(fxroot, "critical_hit", global_position + Vector3(0, _height() * 0.55, 0), 0.9)
        Spells.fx_bb(fxroot, "StylizedHitFX/effects/big_impact/vfx_big_impact_01.tscn", global_position + Vector3(0, _height() * 0.55, 0), 0.7)
    elif randf() < 0.3:
        Spells.fx(fxroot, "energy_hit", global_position + Vector3(0, _height() * 0.55, 0), 0.6)
    elif randf() < 0.35:
        Spells.fx_bb(fxroot, "StylizedHitFX/effects/hit/vfx_hit_01.tscn", global_position + Vector3(0, _height() * 0.55, 0), 0.5)
    _flash()
    if hp <= 0.0:
        die()
    else:
        _play("hit")
        if _ap:
            _ap.queue(String((def.get("anims", {}) as Dictionary).get("idle", "")))

## ---- D61.1: THE NUMBERS IN THE WORLD. A result rises off the creature and says WHAT KIND it
## was, not only how much: an ordinary hit, a critical (bigger, gold, "CRIT"), a miss that says
## so rather than showing nothing, a save made (halved), a hit resisted and a hit that landed for
## extra. Ordinary hits POOL: a second hit inside POOL_S adds onto the number still rising rather
## than stacking a new one, so a monk's flurry reads as one climbing figure, and no creature ever
## carries more than LIVE_CAP numbers at once (the oldest is dropped). Crits never pool - a crit
## must always be its own moment. Theme is the parchment + ink + teal of the HUD: parchment
## figures on an ink outline, teal for the defender's wins (miss / save / resist).
const POOL_S := 0.35
const LIVE_CAP := 3
const RESULT_LOOK := {
    "hit":    {"col": Color(0.96, 0.91, 0.80), "size": 64, "fmt": "%d"},
    "crit":   {"col": Color(1.00, 0.80, 0.22), "size": 104, "fmt": "CRIT %d!"},
    "miss":   {"col": Color(0.55, 0.84, 0.82), "size": 56, "fmt": "miss"},
    "save":   {"col": Color(0.40, 0.82, 0.78), "size": 58, "fmt": "save %d"},
    "resist": {"col": Color(0.62, 0.74, 0.76), "size": 56, "fmt": "resist %d"},
    "vuln":   {"col": Color(1.00, 0.48, 0.28), "size": 80, "fmt": "%d x2!"},
}
var _live_nums: Array = []          # [{lb, kind, amt, t}] newest last
var results_shown := {}             # kind -> count, read by tools/_d61_test.gd
var results_pooled := 0
static var results_total := {}      # kind -> count across every creature (survives a corpse being freed)

## raids.gd still calls the old name; it is the same result now
static var _near_nums: Array = []      # [label, where, whose] for every number still in the air

func _number(amount: float, crit: bool) -> void:
    show_result("crit" if crit else "hit", amount)

func show_result(kind: String, amount := 0.0) -> void:
    if not RESULT_LOOK.has(kind):
        kind = "hit"
    results_shown[kind] = int(results_shown.get(kind, 0)) + 1
    results_total[kind] = int(results_total.get(kind, 0)) + 1
    var now := Time.get_ticks_msec() / 1000.0
    _live_nums = _live_nums.filter(func(e): return is_instance_valid(e["lb"]))
    if kind == "hit" and not _live_nums.is_empty():
        var last: Dictionary = _live_nums[-1]
        if String(last["kind"]) == "hit" and now - float(last["t"]) <= POOL_S:
            last["amt"] = float(last["amt"]) + amount
            last["t"] = now
            (last["lb"] as Label3D).text = "%d" % int(round(float(last["amt"])))
            results_pooled += 1
            return
    while _live_nums.size() >= LIVE_CAP:
        var old: Dictionary = _live_nums.pop_front()
        if is_instance_valid(old["lb"]):
            (old["lb"] as Label3D).queue_free()
    var look: Dictionary = RESULT_LOOK[kind]
    var fmt := String(look["fmt"])
    var lb := Label3D.new()
    lb.text = fmt % int(round(amount)) if fmt.contains("%d") else fmt
    lb.font_size = int(look["size"])
    lb.pixel_size = 0.006 if Spotlight.mode != "off" else 0.01    # L21: smaller in a close side-by-side pane
    lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    lb.no_depth_test = true
    lb.outline_size = 26 if kind == "crit" else 20
    if number_font != null:
        lb.font = number_font
        lb.font_size = int(lb.font_size * 1.1)
    lb.outline_modulate = Color(0.06, 0.05, 0.04, 0.95)      # ink
    lb.modulate = look["col"]
    lb.top_level = true
    add_child(lb)
    # numbers alive at once step sideways and down so two in one beat never print on top of each other
    var lane := _live_nums.size()
    var side := (-1.0 if lane % 2 == 1 else 1.0) * (2.3 if lane > 0 else 0.0)
    var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
    var right := cam.global_basis.x if cam else Vector3.RIGHT      # sideways ON SCREEN, not along the floor
    var p := global_position + right * (side + randf_range(-0.15, 0.15)) + Vector3(0, _height() * 0.8 + 0.3 - 0.5 * lane, 0)
    # several creatures hit in one beat printed their numbers on top of each other: step up over neighbours'
    _near_nums = _near_nums.filter(func(e): return is_instance_valid(e[0]))
    var crowd := 0
    for e: Array in _near_nums:
        if (e[1] as Vector3).distance_to(global_position) < 3.0 and e[2] != get_instance_id():
            crowd += 1
    p.y += float(look["size"]) * lb.pixel_size * 0.95 * float(mini(crowd, 5))      # one text height each
    _near_nums.append([lb, global_position, get_instance_id()])
    lb.global_position = p
    var life := 1.3 if kind == "crit" else 0.9
    if kind == "crit":
        lb.scale = Vector3.ONE * 1.6
        lb.create_tween().tween_property(lb, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    var tw := lb.create_tween()
    tw.set_parallel(true)
    tw.tween_property(lb, "global_position", p + Vector3(0, 1.4, 0), life).set_ease(Tween.EASE_OUT)
    tw.tween_property(lb, "modulate:a", 0.0, life).set_delay(life * 0.35)
    tw.chain().tween_callback(lb.queue_free)
    _live_nums.append({"lb": lb, "kind": kind, "amt": amount, "t": now})

## SV-205-C / SV-207-D: total time the current flash has been continuously
## held up, across consecutive _flash() calls. Mr E on live verify: Jestiny
## / miniboss meshes cycled bright white because combat hits kept re-arming
## the 0.12 s timer before the previous one expired, stranding emission at
## 1.6 energy for seconds. Safety-net: no flash may hold longer than the
## FLASH_HOLD_MAX window (SV-205 was 0.4 s; SV-207 drops to 0.15 s after Mr
## E saw the cycle on retest). Bosses skip the flash entirely - they have an
## HP bar for damage feedback; the flash was the strongest "white body" read
## on live.
var _flash_held_t := 0.0
const FLASH_HOLD_MAX := 0.15

func _flash() -> void:
    # SV-207-D: bosses never flash. Jestiny / lords have an HP bar + boss
    # trappings; adding the white emission on top strands it at 1.6 energy
    # on every fast damage tick and reads as "the boss turned white".
    if bool(def.get("boss", false)):
        return
    if _flash_mats.is_empty():
        var st: Array = [_body]
        while not st.is_empty():
            var c: Node = st.pop_back()
            if c is MeshInstance3D and (c as MeshInstance3D).visible and not String(c.name).begins_with("eq_"):
                var mi: MeshInstance3D = c
                for i in range(mi.mesh.get_surface_count()):
                    var src: Material = mi.get_active_material(i)
                    if src is StandardMaterial3D:
                        var d: StandardMaterial3D = src.duplicate()
                        mi.set_surface_override_material(i, d)
                        _flash_mats.append(d)
            for g in c.get_children():
                if not String(g.name).begins_with("eq_"):
                    st.append(g)
    # SV-207-D: safety-net cap tightened from 0.4 s to 0.15 s so a fast damage
    # tick never strands the white emission visibly.
    if _flash_held_t >= FLASH_HOLD_MAX:
        return
    for d in _flash_mats:
        var mm: StandardMaterial3D = d
        mm.emission_enabled = true
        mm.emission = Color(1.0, 0.42, 0.30)      # Mr E 17 Dec: a warm wince - a solid white body read as a glitch
        mm.emission_energy_multiplier = 0.55
    _flash_t = 0.12

func _tick_flash(delta: float) -> void:
    if _flash_t <= 0.0:
        _flash_held_t = 0.0        # SV-205-C: flash down, clear the held-cap.
        return
    _flash_t -= delta
    _flash_held_t += delta         # SV-205-C: running total across re-arms.
    if _flash_t <= 0.0 or _flash_held_t >= FLASH_HOLD_MAX:
        _flash_t = 0.0             # SV-205-C: force-release path for the cap.
        _flash_held_t = 0.0
        var glow: Color = def.get("glow", Color(0, 0, 0))
        for d in _flash_mats:
            var mm: StandardMaterial3D = d
            mm.emission = glow
            mm.emission_enabled = glow != Color(0, 0, 0)
            mm.emission_energy_multiplier = 0.18

## death: the death animation, then sink into the floor and go
func die() -> void:
    state = S.DEAD
    # SV-207-G: freeze the dead body so it can't be dragged by residual AI
    # or by root-motion from a looping clip. SV-191-X ("dead bodies sliding
    # across") stayed deferred for weeks; the fix is cheap - monster already
    # extends Node3D (no RigidBody), so a hard flag stops every mover.
    # _process bails on state == S.DEAD, but the shared crowd/wagon paths
    # and tweens launched elsewhere could still shove it; _dead latches the
    # ground position so nothing slides it before the sink tween ends.
    _dead = true
    _dead_anchor = global_position
    move_dir = Vector3.ZERO
    # Mr E 16 Dec: the dead keep no name, ring or health bar
    for part: String in ["name_tag", "SelectRing", "hpbar"]:
        var p3 := get_node_or_null(NodePath(part)) as Node3D
        if p3:
            p3.visible = false
    # SV-199-D: death sfx by family / boss flag
    var _fam := String(def.get("family", ""))
    var _boss := bool(def.get("boss", false))
    Bank.play_death_for(_fam, _boss, self, global_position)
    _play("die")
    if _ap == null and _body:
        # SYSTEM 10: no death clip - the unrigged body keels over onto its side before it sinks
        var tf := create_tween()
        tf.tween_property(_body, "rotation:z", 1.45 * (1.0 if _rng.randf() < 0.5 else -1.0), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    Monster.voice(self, true)             # S2: its last sound
    if _aura:
        _aura.visible = false
    var tw := create_tween()
    tw.tween_interval(1.8)
    tw.tween_property(self, "position:y", position.y - _height() * 0.6 - 0.5, 1.4)
    tw.tween_callback(queue_free)

## SV-207-G: dead-body freeze flag + anchor. _process latches global_position
## to _dead_anchor when _dead is true so nothing slides the corpse (the sink
## tween is applied via `position:y` and still works because _process doesn't
## override y when _dead_anchor.y is reset by the tween).
var _dead := false
var _dead_anchor := Vector3.ZERO

## A LORD RISES. Out of the ground in a burst of its own colour, its title and
## canon note spelled out over it, a shock ring when it is fully up.
func entrance() -> void:
    var col: Color = def.get("aura", Color(1, 0.8, 0.4))
    var h := _height()
    _body.position.y = -h - 0.5
    var lb := get_node_or_null("title")
    var tw := create_tween()
    tw.tween_property(_body, "position:y", float(def.get("lift", 0.0)), 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    var root := get_tree().current_scene if get_tree().current_scene else get_parent()
    var dust := GPUParticles3D.new()
    dust.amount = 160
    dust.lifetime = 1.8
    dust.one_shot = true
    dust.explosiveness = 0.3
    var pm := ParticleProcessMaterial.new()
    pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
    pm.emission_ring_radius = clampf(h * 0.5, 1.5, 6.0)
    pm.emission_ring_inner_radius = 0.2
    pm.emission_ring_height = 0.1
    pm.emission_ring_axis = Vector3(0, 1, 0)
    pm.direction = Vector3(0, 1, 0)
    pm.spread = 35.0
    pm.initial_velocity_min = 2.0
    pm.initial_velocity_max = 6.0
    pm.gravity = Vector3(0, -5, 0)
    pm.scale_min = 0.8
    pm.scale_max = 2.0
    pm.color = col
    dust.process_material = pm
    var sm := SphereMesh.new()
    sm.radius = 0.1
    sm.height = 0.2
    var mm := StandardMaterial3D.new()
    mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mm.albedo_color = col
    mm.emission_enabled = true
    mm.emission = col
    mm.emission_energy_multiplier = 3.0
    sm.material = mm
    dust.draw_pass_1 = sm
    dust.emitting = true
    add_child(dust)
    tw.tween_callback(func() -> void:
        Spells._burst(root, global_position + Vector3(0, 0.3, 0), col)
        dust.queue_free())
    _play("idle")

## L15: a creature's name stays readable from the stream camera - its label
## grows with distance past 16 m (as the heroes' names do), checked 4x a second
var _tag_t := 0.0
func _tick_tag(delta: float) -> void:
    _tag_t -= delta
    if _tag_t > 0.0:
        return
    _tag_t = 0.25
    var lb := get_node_or_null("name_tag") as Label3D
    var vp := get_viewport()
    var cam := vp.get_camera_3d() if vp else null
    if lb == null or cam == null:
        return
    if not lb.has_meta("px0"):
        lb.set_meta("px0", lb.pixel_size)
    var cd := cam.global_position.distance_to(lb.global_position)
    lb.pixel_size = float(lb.get_meta("px0")) * clampf(cd / 16.0, 0.6, 3.0)

## ---- S2: creatures' voices (Bestiary.voice_of -> an Sfx kind). A floor spawns a dozen at
## once and a fight kills several in a second, so voices are QUEUED and one plays a beat:
## the frame's loudest claim wins - the biggest, the nearest the camera, a death over a
## spawn - and then nobody speaks for VOICE_GAP, nor that same kind for KIND_GAP. A lord's
## arrival roar goes straight through (and holds the rest off for a moment).
## S3 (measured: file RMS against the music as heard, ~20 m off): the voices are not one
## loudness - the dragon roars 10 dB hotter than a skeleton rattles - so each is trimmed to sit
## near the music; a lord's roar is ROAR_DB over its own trimmed level
const VOICE_TRIM := {"dragon_roar": -6.0, "demon_growl": -3.0, "wolf_growl": -3.0, "skeleton_rattle": 4.0, "spider_skitter": 4.0, "insect_buzz": 2.0}
const ROAR_DB := 4.0
const DEATH_DB := 2.0
const HIT_DB := -4.0                 # the generic thud a blow lands with, under its weapon sound
const VOICE_GAP := 900               # ms between any two creature voices
const KIND_GAP := 3500               # ms before the same kind of voice again
static var _vq: Array = []           # [score, kind, pos, db] claims this frame
static var _vq_frame := -1
static var _v_any := -100000
static var _v_kind := {}
static var voiced := {}              # kind -> times heard (tests read it)

static func voice(m: Monster, dying: bool) -> void:
    if m == null or not m.is_inside_tree():
        return
    var kind := Bestiary.voice_of(m.def)
    if kind == "":
        return
    var cam := m.get_viewport().get_camera_3d() if m.get_viewport() else null
    var far := cam.global_position.distance_to(m.global_position) if cam else 30.0
    var score := m._height() * 2.0 - far * 0.08 + (3.0 if dying else 0.0) + (10.0 if bool(m.def.get("boss", false)) else 0.0)
    _vq.append([score, kind, m.global_position + Vector3(0, m._height() * 0.6, 0), float(VOICE_TRIM.get(kind, 0.0)) + (DEATH_DB if dying else 0.0)])

static func _voice_flush() -> void:
    var fr := Engine.get_process_frames()
    if fr == _vq_frame:
        return
    _vq_frame = fr
    if _vq.is_empty():
        return
    var best: Array = _vq[0]
    for c in _vq:
        if float(c[0]) > float(best[0]):
            best = c
    _vq.clear()
    var now := Time.get_ticks_msec()
    var kind := String(best[1])
    if now - _v_any < VOICE_GAP or now - int(_v_kind.get(kind, -100000)) < KIND_GAP:
        return
    _v_any = now
    _v_kind[kind] = now
    voiced[kind] = int(voiced.get(kind, 0)) + 1
    Sfx.at(kind, best[2], float(best[3]))

## a lord's arrival: its voice, loud, and the room falls quiet under it for a beat
static func roar(m: Monster) -> void:
    var kind := Bestiary.voice_of(m.def)
    if kind == "" or not m.is_inside_tree():
        return
    var now := Time.get_ticks_msec()
    _v_any = now + 1500
    _v_kind[kind] = now
    voiced[kind] = int(voiced.get(kind, 0)) + 1
    Sfx.at(kind, m.global_position + Vector3(0, m._height() * 0.6, 0), ROAR_DB + float(VOICE_TRIM.get(kind, 0.0)))

## FX-13 A: monsters get the same yellow ground ring so the picker can find them.
func _fx13_ring() -> void:
    if get_node_or_null("SelectRing") == null:
        add_child(Townsfolk.make_ring(0.9, Color(1.0, 0.82, 0.3)))
