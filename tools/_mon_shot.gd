extends SceneTree
## Every bestiary type, built by Monster itself, eight to a row beside a knight for scale, posed in
## idle / walk / attack / death. -> renders/mon/
var Bestiary: GDScript
var Monster: GDScript
var _t: Node3D
var _cam: Camera3D
var _pos := Vector3(0, 8, 8)
var _aim := Vector3.ONE
var _out := ""

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    _out = ProjectSettings.globalize_path("res://renders/mon")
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
        for n: Node in _t.find_children("*", "Node3D", true, false):
            if n.get("person_name") != null:
                (n as Node3D).visible = false
    return false

func _frames(n: int) -> void:
    for i in n:
        await process_frame

func _run() -> void:
    await _frames(60)
    Bestiary = load("res://scripts/bestiary.gd")
    Monster = load("res://scripts/monster.gd")
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 34.0
    root.get_window().size = Vector2i(1920, 1080)
    var mk = _t.get("_market_pos")
    var at: Vector3 = (mk if mk is Vector3 else Vector3.ZERO) + Vector3(-2, 0, 20)
    await _frames(340)
    # a bare stage high over the map: nothing to hide behind
    at = Vector3(0, 300, 0)
    var floor_mi := MeshInstance3D.new()
    var pm := PlaneMesh.new()
    pm.size = Vector2(200, 200)
    floor_mi.mesh = pm
    var fm := StandardMaterial3D.new()
    fm.albedo_color = Color(0.34, 0.36, 0.40)
    floor_mi.material_override = fm
    _t.add_child(floor_mi)
    floor_mi.global_position = at
    var keys: Array = Bestiary.all_keys()
    print("[MON] types=", keys.size())
    var ref := (load("res://assets/characters/kaykit_adv2/hero_Knight.tscn") as PackedScene).instantiate() as Node3D
    _t.add_child(ref)
    (ref.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).play("Idle")
    var only := OS.get_environment("MON_KEYS")
    if only != "":
        keys = Array(only.split(" "))
    for g in range(0, keys.size(), 8):
        var row: Array = []
        for i in range(g, mini(g + 8, keys.size())):
            var d: Dictionary = Bestiary.make(keys[i])
            var m: Node3D = Monster.new()
            m.set("def", d)
            m.set("state", 0)
            var col := (i - g) % 4
            var back := (i - g) / 4
            m.position = at + Vector3((col - 1.5) * 3.0 + back * 1.5, float(d.get("lift", 0.0)), -back * 4.0)
            _t.add_child(m)
            row.append([keys[i], m, d])
        ref.global_position = at + Vector3(-6.4, 0, 0)
        var tall := 2.4
        for e: Array in row:
            tall = maxf(tall, float(e[2].get("h", 1.5)) + float(e[2].get("lift", 0.0)))
        await _frames(20)
        for e: Array in row:
            var m: Node3D = e[1]
            m.set_process(false)      # its own brain would put it back to idle over the pose
            var ap: AnimationPlayer = m.get("_ap")
            var line := "[MON] %d %s '%s' h=%s rigged=%s" % [g / 8, e[0], e[2].get("name"), e[2].get("h", "-"), ap != null]
            if ap:
                for k: String in ["idle", "walk", "attack", "die", "hit"]:
                    var nm: String = m.call("clip_for", k)
                    line += " %s=%s" % [k, nm if nm != "" else "NONE"]
            print(line)
        var k := maxf(1.0, tall / 3.2)
        _pos = at + Vector3(-0.8, 5.0 * k, 17.0 * k)
        _aim = at + Vector3(-0.8, 0.9 * k, -1.5)
        for pose: Array in [["idle", 0.3], ["walk", 0.3], ["attack", 0.45], ["die", 0.99]]:
            for e: Array in row:
                var m: Node3D = e[1]
                var ap: AnimationPlayer = m.get("_ap")
                if ap:
                    var nm: String = m.call("clip_for", pose[0])
                    if nm != "":
                        ap.playback_default_blend_time = 0.0
                        ap.clear_queue()
                        ap.play(nm, 0.0)
                        ap.seek(ap.get_animation(nm).length * float(pose[1]), true)
                        ap.pause()
                elif pose[0] == "die":
                    m.call("die")        # no skeleton: the procedural keel-over is the death
            await _frames(50 if pose[0] == "die" else 6)
            await RenderingServer.frame_post_draw
            var img := root.get_texture().get_image()
            img.resize(960, 540)
            img.save_png(_out + "/g%02d_%s.png" % [g / 8, pose[0]])
        for e: Array in row:
            (e[1] as Node).queue_free()
        await _frames(5)
    quit()
