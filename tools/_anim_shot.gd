extends SceneTree
## Every hero calling through every clip the game asks for: a five-moment strip each, plus numbers
## for foot slide and for snapping at transitions. -> renders/anim/
const CLASSES := {"knight": "Knight", "barbarian": "Barbarian", "rogue": "Rogue", "ranger": "Ranger", "mage": "Mage"}
var Rig: GDScript
var Gear: GDScript
var _t: Node3D
var _cam: Camera3D
var _pos := Vector3(0, 8, 8)
var _aim := Vector3.ONE
var _out := ""

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    _out = ProjectSettings.globalize_path("res://renders/anim")
    DirAccess.make_dir_recursive_absolute(_out)
    _run()

func _process(_d: float) -> bool:
    if _cam:
        var eco = _t.get("economy")
        if eco:
            eco.clock = 0.5
        _cam.make_current()
        _cam.global_position = _pos
        _cam.look_at(_aim, Vector3.UP)
        for c in root.find_children("*", "CanvasLayer", true, false):
            (c as CanvasLayer).visible = false
        for l: Node3D in root.find_children("*", "Label3D", true, false):
            l.visible = false
        for n: Node in _t.find_children("*", "Node3D", true, false):
            if n.get("person_name") != null:
                (n as Node3D).visible = false
    return false

func _frames(n: int) -> void:
    for i in n:
        await process_frame

func _hero(cls: String) -> Node3D:
    var roster = _t.get("roster")
    var h := {"class": cls, "weapon": 2, "armour": 2, "acc": {}, "cos": {}, "name": "T", "id": "anim_" + cls}
    var n := (load("res://assets/characters/kaykit_adv2/hero_%s.tscn" % CLASSES[cls]) as PackedScene).instantiate() as Node3D
    _t.add_child(n)
    Gear.strip_props(n)
    var mesh: String = roster.weapon_mesh(h)
    if mesh != "" and not mesh.begins_with("res://"):
        mesh = Gear.ADV + mesh
    var held: Node3D = Gear.equip(n, mesh, "handslot.r", "weapon", float(roster.weapon_look(h)["scale"]))
    print("[KIT] ", cls, " weapon=", mesh, " equipped=", held != null)
    var off: String = roster.offhand_mesh(h)
    if off != "" and not off.begins_with("res://"):
        off = Gear.ADV + off
    Gear.equip(n, off, roster.offhand_bone(h), "offhand", Gear.offhand_scale(off))
    Gear.rank_trim(n, 0)
    var ap: AnimationPlayer = Rig.find(n)
    Rig.prep(ap)
    return n

func _bone(n: Node3D, sk: Skeleton3D, b: int) -> Vector3:
    return n.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(b)).origin

func _find_bone(sk: Skeleton3D, names: Array) -> int:
    for nm: String in names:
        var b := sk.find_bone(nm)
        if b >= 0:
            return b
    return -1

func _run() -> void:
    await _frames(60)
    Rig = load("res://scripts/rig.gd")
    Gear = load("res://scripts/gear.gd")
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 30.0
    root.get_window().size = Vector2i(1920, 1080)
    var mk = _t.get("_market_pos")
    var at: Vector3 = (mk if mk is Vector3 else Vector3.ZERO) + Vector3(0, 0, 16)
    await _frames(340)
    var only := OS.get_environment("ANIM_CLASS")
    for cls: String in ([only] if only != "" else CLASSES.keys()):
        var made: Array = []
        for i in 5:
            var n := _hero(cls)
            n.global_position = at + Vector3((i - 2) * 1.75 - 3.0, 0, 0)
            n.rotation.y = 0.55
            made.append(n)
        var ap0: AnimationPlayer = Rig.find(made[0])
        var sk: Skeleton3D = made[0].find_children("*", "Skeleton3D", true, false)[0]
        var attack := "1H_Ranged_Shoot" if cls == "ranger" else ("Spellcast_Shoot" if cls == "mage" else "1H_Melee_Attack_Chop")
        var clips := ["Idle", "Walking_A", "Running_A", "Running_B", attack, "Spellcast_Raise", "Spellcast_Long", "Hit_A", "Hit_B",
                "Death_A", "Death_B", "Use_Item", "Cheer", "Block"]
        if cls == "ranger":
            clips.append_array(["2H_Ranged_Shoot", "1H_Melee_Attack_Chop"])
        for m: Node3D in made:
            Rig.find(m).playback_default_blend_time = 0.0      # a paused frame mid-blend is the old pose
        _pos = at + Vector3(-3.0, 3.0, 17.0)
        _aim = at + Vector3(-3.0, 0.9, 0)
        for clip: String in clips:
            if not ap0.has_animation(clip):
                print("[ANIM] MISSING ", cls, " ", clip)
                continue
            for i in 5:
                var ap: AnimationPlayer = Rig.find(made[i])
                ap.play(clip)
                ap.seek(ap.current_animation_length * [0.0, 0.25, 0.5, 0.75, 0.98][i], true)
                ap.pause()
            await _frames(4)
            await RenderingServer.frame_post_draw
            var img := root.get_texture().get_image().get_region(Rect2i(160, 200, 1600, 680))
            img.resize(960, 408)
            img.save_png(_out + "/%s_%s.png" % [cls, clip])
        # foot slide: how fast a planted foot moves back under the body, against what Rig.drive assumes
        var feet := [_find_bone(sk, ["foot.l", "foot_l", "toes.l"]), _find_bone(sk, ["foot.r", "foot_r", "toes.r"])]
        for clip: String in ["Walking_A", "Running_A", "Running_B"]:
            var ap: AnimationPlayer = Rig.find(made[0])
            ap.play(clip)
            var len := ap.get_animation(clip).length
            var steps := 120
            var speeds: Array = []
            for f: int in feet:
                var pts: Array = []
                for i in steps:
                    ap.seek(len * i / steps, true)
                    pts.append(_bone(made[0], sk, f))
                var low := 9.0
                for q: Vector3 in pts:
                    low = minf(low, q.y)
                for i in steps:
                    var a: Vector3 = pts[i]
                    var b: Vector3 = pts[(i + 1) % steps]
                    if a.y < low + 0.03 and b.y < low + 0.03:
                        speeds.append((a.z - b.z) / (len / steps))
            speeds.sort()
            print("[ANIM] ", cls, " ", clip, " ground speed=", snappedf(speeds[speeds.size() / 2], 0.01) if speeds.size() else -1.0,
                    " assumed=", Rig.GAIT_MPS.get(clip))
        # transitions, through the same calls the game makes
        var n: Node3D = made[0]
        var ap: AnimationPlayer = Rig.find(n)
        ap.playback_default_blend_time = 0.2
        ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        var watch := [_find_bone(sk, ["hand.r", "hand_r"]), _find_bone(sk, ["head"]), _find_bone(sk, ["hips"]), feet[0]]
        ap.stop()
        Rig.play(ap, "Idle")
        ap.advance(0.5)
        var prev: Array = []
        for b: int in watch:
            prev.append(_bone(n, sk, b))
        for step: Array in [["Walking_A", 1.0], ["Running_A", 1.0], ["Idle", 0.6], [attack, 1.6], ["Spellcast_Raise", 2.2],
                ["Hit_A", 1.2], ["Walking_A", 0.6], ["Death_A", 3.0]]:
            Rig.play(ap, step[0])
            var worst := 0.0
            for k in int(float(step[1]) * 60.0):
                ap.advance(1.0 / 60.0)
                for w in watch.size():
                    var p := _bone(n, sk, watch[w])
                    if k < 15:
                        worst = maxf(worst, p.distance_to(prev[w]))
                    prev[w] = p
            print("[ANIM] ", cls, " into ", step[0], ": biggest jump in a frame=", snappedf(worst, 0.001),
                    " ends in ", ap.assigned_animation, " playing=", ap.is_playing(), " head y=", snappedf(_bone(n, sk, watch[1]).y, 0.01))
        for m: Node3D in made:
            m.queue_free()
        await _frames(5)
    quit()
