extends SceneTree
## LOOK and MEASURE for the Universal townsfolk prototype, in the real town. Windowed 1920x1080.
##   -> renders/ubc/*.png, renders/ubc/frames/*.png (motion), [UBC...] lines in the log
## Changes no game data and spawns nothing that survives the run.

const DIR := "res://addons/kaykit_character_pack_adventures/Characters/gltf/"
const PITCH := -48.0    # rts_camera.gd defaults
const DIST := 34.0
const PHASE_S := 22.0   # long enough for several 5 s [PROF] lines

## loaded at run time: naming these classes here compiles them before the autoloads exist
var Rig: GDScript
var Gear: GDScript
var Universal: GDScript

var _t: Node3D
var _cam: Camera3D
var _out := ""
var _at := Vector3.ZERO
var _cam_pos := Vector3.ZERO
var _cam_at := Vector3.ONE
var _quiet := false            # portraits: hide HUD, name labels and passing townsfolk

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    _out = ProjectSettings.globalize_path("res://renders/ubc")
    DirAccess.make_dir_recursive_absolute(_out + "/frames")
    _run()

func _process(_d: float) -> bool:
    if _cam == null:
        return false
    var eco = _t.get("economy")
    if eco:
        eco.clock = 0.5
        eco._dis_cool = 1e9
    var rd = _t.get("raids")
    if rd:
        rd.set("_raid_t", 9999.0)
    _cam.make_current()
    _cam.global_position = _cam_pos
    _cam.look_at(_cam_at, Vector3.UP)
    if _quiet:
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

func _look(pos: Vector3, at: Vector3, fov: float) -> void:
    _cam_pos = pos
    _cam_at = at
    _cam.fov = fov

## the game camera's own downward angle, seen from the +Z side (the way the models face)
func _rts(at: Vector3, dist: float, fov := 55.0) -> void:
    var p := deg_to_rad(PITCH)
    _look(at + Vector3(0, -sin(p), cos(p)) * dist, at, fov)

func _save(k: String) -> void:
    await _frames(8)
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(_out + "/%s.png" % k)
    print("SAVED ", k)

func _villager(female := false, colour := 1) -> Node3D:
    var n: Node3D
    if female:
        n = Universal.build("Female_Peasant", ["Hair_Long"], true, colour, Color(0.62, 0.30, 0.12))
    else:
        n = Universal.build("Male_Peasant", ["Hair_SimpleParted"], true, colour)
    _t.add_child(n)
    return n

func _kaykit(mesh: String) -> Node3D:
    var n := (load(DIR + mesh) as PackedScene).instantiate() as Node3D
    _t.add_child(n)
    Gear.strip_props(n)
    Rig.play(Rig.find(n), "Idle")
    return n

func _skel(n: Node3D) -> Skeleton3D:
    return n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D

func _player(n: Node3D) -> AnimationPlayer:
    return n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer

## bone position in the villager's own space
func _bone(n: Node3D, bone: String) -> Vector3:
    var sk := _skel(n)
    return n.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone))).origin

func _tris(n: Node3D) -> int:
    var total := 0
    for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
        if mi.visible and mi.mesh:
            for s in mi.mesh.get_surface_count():
                total += (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
    return total

func _run() -> void:
    await _frames(60)
    Rig = load("res://scripts/rig.gd")
    Gear = load("res://scripts/gear.gd")
    Universal = load("res://scripts/universal_body.gd")
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.near = 0.05
    root.get_window().size = Vector2i(1920, 1080)
    var mk = _t.get("_market_pos")
    _at = (mk if mk is Vector3 else Vector3.ZERO) + Vector3(0, 0, 9)
    _look(_at + Vector3(0, 10, 14), _at, 55.0)
    await _frames(340)
    var only := OS.get_environment("UBC_ONLY")      # "" = everything
    if only == "" or only.contains("look"):
        await _portraits()
    if only.contains("mannequin"):
        await _mannequin()
    if only.contains("roles"):
        await _roles()
    if only.contains("game"):
        await _game()
    if only.contains("count"):
        var switched := 0
        for n: Node in _t.find_children("*", "Node3D", true, false):
            if n.get("_stride_k") != null and float(n.get("_stride_k")) > 1.0:
                switched += 1
        print("[UBC-COUNT] townsfolk with realistic bodies=", switched, " UBC_ON=", OS.get_environment("UBC_ON"))
    if only.contains("townfps"):
        await _town_fps()
    if only.contains("idles"):
        await _idles()
    if only == "" or only.contains("motion"):
        await _motion()
    if only == "" or only.split(" ").has("fps"):
        await _frame_rate()
    quit()

func _portraits() -> void:
    _quiet = true
    var m := _villager()
    m.global_position = _at
    var mid := _at + Vector3(0, 0.95, 0)
    _rts(mid, 4.2, 30.0)
    await _save("1_front_game_angle")
    m.rotation.y = -PI * 0.5
    await _save("2_side_game_angle")
    m.rotation.y = 0.0
    _look(_at + Vector3(0.1, 1.66, 1.25), _at + Vector3(0, 1.66, 0), 28.0)
    await _save("3_front_face")
    m.rotation.y = -PI * 0.5
    await _save("4_side_face")
    m.rotation.y = 0.0

    var f := _villager(true, 2)
    m.global_position = _at + Vector3(-0.6, 0, 0)
    f.global_position = _at + Vector3(0.6, 0, 0)
    _look(_at + Vector3(0, 1.45, 4.4), mid, 30.0)
    await _save("5_male_female")
    f.queue_free()
    var third := _villager(false, 3)
    third.global_position = _at + Vector3(0.6, 0, 0)
    await _save("5b_third_colour")
    third.queue_free()

    var hero := _kaykit("Knight.glb")
    m.global_position = _at + Vector3(-0.8, 0, 0)
    hero.global_position = _at + Vector3(0.8, 0, 0)
    _rts(mid, DIST)
    await _save("6_hero_game_camera")
    _rts(mid, 11.0)
    await _save("7_hero_zoomed")
    m.scale = Vector3.ONE * 1.25
    await _save("7b_hero_zoomed_villager_x125")
    m.scale = Vector3.ONE
    print("[UBC] head height: villager=", snappedf(_bone(m, "Head").y, 0.01),
            " hero=", snappedf(_bone(hero, "head").y, 0.01),
            " tris: villager=", _tris(m), " female=", _tris(f) if is_instance_valid(f) else -1, " hero=", _tris(hero))
    hero.queue_free()
    m.queue_free()
    await _frames(5)

## the clip library's own mannequin beside our villager, same clip and moment
func _mannequin() -> void:
    _quiet = true
    var src := (load("res://assets/local_only/ubc/anim/UAL1_Standard.glb") as PackedScene).instantiate() as Node3D
    _t.add_child(src)
    src.global_position = _at + Vector3(-0.6, 0, 0)
    var v := _villager()
    v.global_position = _at + Vector3(0.6, 0, 0)
    var sap := src.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
    for pair: Array in [["Idle_Loop", "Idle"], ["Walk_Loop", "Walking_A"]]:
        var theirs: String = pair[0] if sap.has_animation(pair[0]) else String(pair[0]).trim_suffix("_Loop")
        sap.play(theirs)
        sap.seek(0.3, true)
        sap.pause()
        _player(v).play(pair[1])
        _player(v).seek(0.3, true)
        _player(v).pause()
        _look(_at + Vector3(0, 1.2, 4.6), _at + Vector3(0, 0.95, 0), 32.0)
        await _save("10_mannequin_%s_front" % pair[1])
        src.rotation.y = PI * 0.5
        v.rotation.y = PI * 0.5
        await _save("10_mannequin_%s_side" % pair[1])
        src.rotation.y = 0.0
        v.rotation.y = 0.0
    src.queue_free()
    v.queue_free()
    await _frames(5)

## every trade, man and woman, standing with their tools
func _roles() -> void:
    _quiet = true
    var names: Array = Universal.TRADES.keys()
    for female: bool in [false, true]:
        var made: Array = []
        for i in names.size():
            var v: Node3D = Universal.person(names[i], i * 4 + 1, female)
            _t.add_child(v)
            v.global_position = _at + Vector3((i % 4 - 1.5) * 1.5, 0, -2.6 * (i / 4))
            made.append(v)
        var who := "f" if female else "m"
        _look(_at + Vector3(0, 3.4, 6.2), _at + Vector3(0, 0.7, -1.2), 40.0)
        await _save("12_roles_%s" % who)
        for i in names.size():
            var v: Node3D = made[i]
            _look(v.global_position + Vector3(0.9, 1.5, 2.4), v.global_position + Vector3(0, 0.9, 0), 40.0)
            for n: Node3D in made:
                n.visible = n == v
            await _save("12_role_%s_%s" % [who, names[i]])
        for n: Node3D in made:
            n.queue_free()
        await _frames(5)

## the town's own people with the flag forced on (run with UBC_ON=1): who got a new body, how
## they are animated, and one close look per trade
func _game() -> void:
    _quiet = false
    var people: Array = []
    for n: Node in _t.find_children("*", "Node3D", true, false):
        if n.get("person_name") != null and n.get("_mdl") != null and Universal.TRADES.has(n.get("role")) and n.get("_anim") != null:
            people.append(n)
    var by := {}
    for n: Node3D in people:
        by[n.get("role")] = int(by.get(n.get("role"), 0)) + 1
    print("[UBC-GAME] universal townsfolk=", people.size(), " ", by)
    for c in root.find_children("*", "CanvasLayer", true, false):
        (c as CanvasLayer).visible = false
    var seen := {}
    var clips := {}
    var glide := 0
    var samples := 0
    var glide_clips := {}
    var last := {}
    for tick in 40:
        var t0 := Time.get_ticks_msec()
        while Time.get_ticks_msec() - t0 < 500:
            await process_frame
        for n: Node3D in people:
            if not is_instance_valid(n):
                continue
            var ap: AnimationPlayer = n.get("_anim")
            var c := String(ap.current_animation)
            clips[c] = int(clips.get(c, 0)) + 1
            # catch a trade at its work, once each
            var job := "%s/%s" % [n.get("role"), c]
            if n.visible and not c.begins_with("Walking") and c != "Idle" and c != "Cheer" and not clips.has(job):
                clips[job] = 1
                var at := n.global_position + Vector3(0, 0.9, 0)
                _look(at + n.global_transform.basis.z.normalized() * 3.2 + Vector3(1.4, 1.6, 0), at, 45.0)
                await _save("15_work_%s_%s" % [n.get("role"), c])
            if last.has(n):
                var moved: float = Vector2(n.global_position.x - last[n].x, n.global_position.z - last[n].z).length()
                if moved > 0.3 and moved < 2.0 and n.visible:
                    samples += 1
                    if not (c.begins_with("Walking") or c.begins_with("Running")):
                        glide += 1
                        glide_clips[c] = int(glide_clips.get(c, 0)) + 1
            last[n] = n.global_position
    print("[UBC-GAME] clips seen ", clips)
    print("[UBC-GAME] moving samples=", samples, " moving without a walk or run clip=", glide, " ", glide_clips)
    for n: Node3D in people:
        var role: String = n.get("role")
        if seen.has(role) or not is_instance_valid(n) or not n.visible:
            continue
        seen[role] = true
        var fwd := n.global_transform.basis.z.normalized()
        for k in 2:
            var at := n.global_position + Vector3(0, 0.9, 0)
            _look(at + fwd * 3.6 + Vector3(0, 2.2, 0), at, 45.0)
            await _frames(1)
        await _save("13_game_%s" % role)
    _rts(_at, 26.0)
    await _save("14_game_square")

## the real town at the game camera over the square, as it stands (UBC_ON picks the bodies)
func _town_fps() -> void:
    _rts(_at + Vector3(0, 0.5, -10.0), 42.0)
    await _frames(300)
    var on := OS.get_environment("UBC_ON") == "1"
    print("[UBC-PHASE] town ", "new" if on else "kaykit")
    var t0 := Time.get_ticks_usec()
    var f0 := Engine.get_process_frames()
    while Time.get_ticks_usec() - t0 < 60000000:
        await process_frame
    print("[UBC-FPS] town ", "new" if on else "kaykit", " fps=",
            snappedf((Engine.get_process_frames() - f0) / ((Time.get_ticks_usec() - t0) / 1e6), 0.1),
            " drawcalls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            " prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

## the standing clips side by side, each at two moments
func _idles() -> void:
    _quiet = true
    var made: Array = []
    var clips := ["Idle", "Idle_Talk", "Idle_Arms"]
    for i in 3:
        var v := _villager(i == 2)
        v.global_position = _at + Vector3((i - 1) * 1.1, 0, 0)
        var ap := _player(v)
        ap.play(clips[i])
        made.append(ap)
    _look(_at + Vector3(0, 1.45, 4.6), _at + Vector3(0, 0.95, 0), 36.0)
    for moment in 2:
        for ap: AnimationPlayer in made:
            ap.seek(ap.current_animation_length * (0.15 + 0.45 * moment), true)
            ap.pause()
        await _save("9_idles_%d" % moment)
    for ap: AnimationPlayer in made:
        ap.get_parent().queue_free()
    await _frames(5)

func _motion() -> void:
    for female: bool in [false, true]:
        var who := "female" if female else "male"
        var v := _villager(female)
        v.global_position = _at
        var ap := _player(v)
        # plays on its own clock?
        for clip: String in ["Idle", "Walking_A"]:
            ap.play(clip)
            await _frames(2)
            var p0 := ap.current_animation_position
            var h0 := _bone(v, "hand_r")
            var t0 := Time.get_ticks_msec()
            while Time.get_ticks_msec() - t0 < 700:
                await process_frame
            print("[UBC-ANIM] ", who, " ", clip, " playing=", ap.is_playing(), " len=", snappedf(ap.current_animation_length, 0.01),
                    " pos ", snappedf(p0, 0.01), " -> ", snappedf(ap.current_animation_position, 0.01),
                    " hand_r moved ", snappedf(_bone(v, "hand_r").distance_to(h0), 0.001), " m")
        # measured from the clip itself
        for clip: String in ["Idle", "Walking_A"]:
            ap.play(clip)
            var len := ap.get_animation(clip).length
            var spread := 0.0
            var drop := 9.0
            var travel := {"foot_l": [], "foot_r": []}
            var steps := 120
            for i in steps:
                ap.seek(len * i / steps, true)
                for side: String in ["_l", "_r"]:
                    var sh := _bone(v, "upperarm" + side)
                    var hand := _bone(v, "hand" + side)
                    spread = maxf(spread, absf(hand.x - sh.x))
                    drop = minf(drop, sh.y - hand.y)
                    travel["foot" + side].append(_bone(v, "foot" + side))
            print("[UBC-POSE] ", who, " ", clip, " hands below shoulder at least ", snappedf(drop, 0.01),
                    " m, out to the side at most ", snappedf(spread, 0.01), " m (a T-pose is 0 m below, ~0.55 m out)")
            if clip != "Walking_A":
                continue
            # ground speed = how fast a planted foot moves backwards under the body
            var dt := len / steps
            var speeds: Array = []
            for key: String in travel:
                var pts: Array = travel[key]
                var low := 9.0
                for q: Vector3 in pts:
                    low = minf(low, q.y)
                for i in steps:
                    var a: Vector3 = pts[i]
                    var b: Vector3 = pts[(i + 1) % steps]
                    if a.y < low + 0.025 and b.y < low + 0.025:
                        speeds.append((a.z - b.z) / dt)
            speeds.sort()
            var v0: float = speeds[speeds.size() / 2]
            var slip := 0.0
            for s: float in speeds:
                slip += absf(s - v0)
            print("[UBC-SLIDE] ", who, " walk ground speed=", snappedf(v0, 0.01), " m/s; planted-foot slip at that speed, mean=",
                    snappedf(slip / speeds.size(), 0.01), " m/s over ", speeds.size(), " samples")
            _capture_speed = v0
        # frame sequences, body carried forward at the measured speed, side on
        v.rotation.y = PI * 0.5
        for clip: String in ["Walking_A", "Idle"]:
            var len := ap.get_animation(clip).length
            var walking := clip == "Walking_A"
            var span: float = _capture_speed * len if walking else 0.0
            var from := _at - Vector3(span * 0.5, 0, 0)
            _look(_at + Vector3(0, 1.15, 4.6), _at + Vector3(0, 0.95, 0), 32.0)
            ap.play(clip)
            var count := 16 if walking else 20
            for i in count:
                ap.seek(len * i / count, true)
                ap.pause()
                v.global_position = from + Vector3(span * i / count, 0, 0)
                await _frames(3)
                await RenderingServer.frame_post_draw
                var img := root.get_texture().get_image()
                img.resize(960, 540)
                img.save_png(_out + "/frames/%s_%s_%02d.png" % [who, "walk" if walking else "idle", i])
            print("[UBC] clip ", who, " ", clip, " seconds=", snappedf(len, 0.01))
        v.queue_free()
        await _frames(5)

var _capture_speed := 1.0

func _frame_rate() -> void:
    _quiet = false
    for c in root.find_children("*", "CanvasLayer", true, false):
        (c as CanvasLayer).visible = true
    for n: Node in _t.find_children("*", "Node3D", true, false):
        if n.get("person_name") != null:
            (n as Node3D).visible = true
    _rts(_at + Vector3(0, 0.5, -10.0), 32.0)
    # out and back, so town drift over the run can be seen
    var plan := [["none", 0], ["universal", 10], ["kaykit", 10], ["universal", 130], ["kaykit", 130],
            ["kaykit", 130], ["universal", 130], ["kaykit", 10], ["universal", 10], ["none", 0]]
    var trades: Array = Universal.TRADES.keys()
    var made: Array = []
    for ph: Array in plan:
        for n: Node in made:
            n.queue_free()
        made.clear()
        for i in int(ph[1]):
            var n: Node3D
            if ph[0] == "universal":
                n = Universal.person(trades[i % trades.size()], i, i % 2 == 1)
                _t.add_child(n)
            else:
                n = _kaykit("Rogue.glb")
                Gear.dress_role(n, trades[i % trades.size()], i)
            n.global_position = _at + Vector3((i % 10 - 4.5) * 1.3, 0, -2.0 - (i / 10) * 1.6)
            var ap := _player(n)
            Rig.play(ap, "Walking_A")
            ap.seek(randf(), true)
            made.append(n)
        await _frames(30)
        print("[UBC-PHASE] ", ph[0], " ", ph[1])
        var t0 := Time.get_ticks_usec()
        var f0 := Engine.get_process_frames()
        while Time.get_ticks_usec() - t0 < int(PHASE_S * 1e6):
            await process_frame
        var secs := (Time.get_ticks_usec() - t0) / 1e6
        print("[UBC-FPS] ", ph[0], " ", ph[1], " fps=", snappedf((Engine.get_process_frames() - f0) / secs, 0.1),
                " drawcalls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
                " prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
        if int(ph[1]) > 0:
            await _save("8_crowd_%s_%d" % [ph[0], ph[1]])
    print("[UBC] DONE")
