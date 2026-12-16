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
const CLIPS := {"Idle": "Idle_Loop", "Walking_A": "Walk_Loop",
        "Idle_Talk": "Idle_Talking_Loop", "Idle_Arms": "Idle_FoldArms_Loop"}
const HAIR_TINT := Color(0.34, 0.22, 0.13)
## base-body skin that stays: head, neck, forearms and hands. The outfit replaces the rest.
const KEEP_BONES := ["Head", "neck_01", "lowerarm_", "hand_", "index_", "middle_", "ring_", "pinky_", "thumb_"]

const COLLAR_R := 0.11

static func available() -> bool:
    return ResourceLoader.exists(BASE) and ResourceLoader.exists(ANIM)

## colour 1 is the outfit as shipped; 2 and 3 are the pack's other Peasant colourways
static func build(outfit := "Male_Peasant", hair := ["Hair_SimpleParted"], light_skin := true,
        colour := 1, hair_tint := HAIR_TINT) -> Node3D:
    if not available():
        return null
    var female := outfit.begins_with("Female")
    var skin := SKIN_LIGHT_F if female else SKIN_LIGHT
    # The OUTFIT's skeleton drives everything. The outfits are cut for slimmer hips and longer
    # shins than the Superhero base, so clothes forced onto the base skeleton stand bow-legged.
    var body := (load(ROOT + "outfits/%s.gltf" % outfit) as PackedScene).instantiate() as Node3D
    var skel := _first(body, "Skeleton3D") as Skeleton3D
    var dye := ROOT + "outfits/T_Peasant_%d_BaseColor.png" % colour
    if colour > 1 and outfit.ends_with("Peasant") and ResourceLoader.exists(dye):
        for mi: MeshInstance3D in _meshes(body):
            _reskin(mi, load(dye))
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
    return body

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

static func _tint(mi: MeshInstance3D, col: Color) -> void:
    for s in mi.mesh.get_surface_count():
        var m := mi.get_active_material(s) as BaseMaterial3D
        if m:
            var d := m.duplicate() as BaseMaterial3D
            d.albedo_color = col
            mi.set_surface_override_material(s, d)

static func _reskin(mi: MeshInstance3D, tex: Texture2D) -> void:
    for s in mi.mesh.get_surface_count():
        var m := mi.get_active_material(s) as BaseMaterial3D
        if m:
            var d := m.duplicate() as BaseMaterial3D
            d.albedo_texture = tex
            mi.set_surface_override_material(s, d)

## drop the base body's triangles below the neck so muscles cannot poke through the clothes
static var _head_cache := {}
static func _keep_head(mi: MeshInstance3D) -> void:
    var src := mi.mesh
    if not _head_cache.has(src):
        var keep := {}
        var neck := Vector3.INF      # base of the neck in mesh space: open collars show skin around it
        for i in mi.skin.get_bind_count():
            var nm := String(mi.skin.get_bind_name(i))
            if nm == "":
                nm = (mi.get_parent() as Skeleton3D).get_bone_name(mi.skin.get_bind_bone(i))
            if nm == "neck_01":
                neck = mi.skin.get_bind_pose(i).affine_inverse().origin
            for k: String in KEEP_BONES:
                if nm.begins_with(k):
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
        _head_cache[src] = out
    mi.mesh = _head_cache[src]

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
                _level_feet(an, skel, sskel)
                an.loop_mode = Animation.LOOP_LINEAR
                lib.add_animation(ours, an)
            src.free()
        for ours: String in CLIPS:
            if not lib.has_animation(ours):
                push_warning("[UBC] no clip " + String(CLIPS[ours]))
        _lib_cache[outfit] = lib
    ap.add_animation_library("", _lib_cache[outfit])
    if ap.has_animation("Idle"):
        ap.play("Idle")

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
