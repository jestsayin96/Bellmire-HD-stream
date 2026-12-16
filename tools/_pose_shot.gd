extends SceneTree
## KayKit townsfolk at their trades, seated and idle; a killed reindeer in the real valley.
var Rig: GDScript
var Gear: GDScript
var _t: Node3D
var _cam: Camera3D
var _pos := Vector3(0, 8, 8)
var _aim := Vector3.ONE

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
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

func _save(k: String) -> void:
    await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    img.resize(960, 540)
    img.save_png(ProjectSettings.globalize_path("res://renders/anim/%s.png" % k))
    print("[POSE] saved ", k)

func _run() -> void:
    await _frames(60)
    Rig = load("res://scripts/rig.gd")
    Gear = load("res://scripts/gear.gd")
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 34.0
    root.get_window().size = Vector2i(1920, 1080)
    var mk = _t.get("_market_pos")
    var at: Vector3 = (mk if mk is Vector3 else Vector3.ZERO) + Vector3(-3, 0, 16)
    await _frames(340)
    var made: Array = []
    var rows := [["smith", "Barbarian.glb", "Hammering"], ["farmer", "Rogue.glb", "Digging"], ["lumberjack", "Barbarian.glb", "Chopping"],
            ["miner", "Rogue.glb", "Pickaxing"], ["merchant", "Mage.glb", "Holding_A"], ["peasant", "Rogue.glb", "Sit_Chair_Idle"], ["peasant", "Knight.glb", "Idle"]]
    for i in rows.size():
        var n := (load("res://addons/kaykit_character_pack_adventures/Characters/gltf/" + rows[i][1]) as PackedScene).instantiate() as Node3D
        _t.add_child(n)
        Gear.strip_props(n)
        Gear.dress_role(n, rows[i][0])
        n.global_position = at + Vector3((i - 3) * 1.6, 0, 0)
        n.rotation.y = 0.4
        var ap: AnimationPlayer = Rig.find(n)
        Rig.alias_jobs(ap)
        Rig.prep(ap)
        ap.playback_default_blend_time = 0.0
        made.append(ap)
    _pos = at + Vector3(0, 2.6, 12.5)
    _aim = at + Vector3(0, 0.9, 0)
    for moment: float in [0.25, 0.55]:
        for i in rows.size():
            var ap: AnimationPlayer = made[i]
            ap.play(rows[i][2], 0.0)
            ap.seek(ap.current_animation_length * moment, true)
            ap.pause()
        await _frames(8)
        await _save("jobs_%d" % int(moment * 100))
    var wl = _t.get("wildlife_node")
    for a: Dictionary in wl.animals:
        if a["kind"] == "reindeer" and a["state"] != "dead":
            var n: Node3D = a["node"]
            var p := n.global_position
            n.visible = true
            a["state"] = "dead"
            a["wait"] = 60.0
            a["pace"] = ""
            _pos = p + Vector3(1.5, 8.0, 7.0)
            _aim = p + Vector3(0, 0.6, 0)
            await _frames(20)
            await _save("reindeer_alive")
            wl._play(a, "death")
            await _frames(120)
            await _save("reindeer_dead")
            break
    quit()
