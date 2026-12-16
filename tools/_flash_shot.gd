extends SceneTree
## A ward and a hit cast 9 m from the middle of town, both in view: the old order (add, then move)
## against Spells.fx as it is now. -> renders/fx/origin_*.png
var _t: Node3D
var _cam: Camera3D

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    _run()

func _process(_d: float) -> bool:
    if _cam:
        _cam.make_current()
        for c in root.find_children("*", "CanvasLayer", true, false):
            (c as CanvasLayer).visible = false
    return false

func _wait(s: float) -> void:
    var t0 := Time.get_ticks_msec()
    while Time.get_ticks_msec() - t0 < int(s * 1000.0):
        await process_frame

func _run() -> void:
    for i in 400:
        await process_frame
    var Spells = load("res://scripts/spells.gd")
    _cam = Camera3D.new()
    _t.add_child(_cam)
    root.get_window().size = Vector2i(1920, 1080)
    # high above the town's middle, looking straight down the origin with nothing in the way
    _cam.global_position = Vector3(0, 16, 9)
    _cam.look_at(Vector3(0, 0, 0), Vector3.UP)
    for n: Node in _t.find_children("*", "Node3D", true, false):
        if n.get("person_name") != null:
            (n as Node3D).visible = false
    var far := Vector3(9, 0, -3)
    for nm: String in ["critical_hit", "energy_shield", "ground_slam"]:
        Spells.fx(_t, nm, Vector3(0, 30, -200), 1.0, 1.0)      # warm up shaders off screen
    for mode: String in ["old", "new"]:
        await _wait(5.0)
        if mode == "old":
            for nm: String in ["critical_hit", "ground_slam", "energy_shield"]:
                var n := (load("res://fx/%s/%s.tscn" % [nm, nm]) as PackedScene).instantiate() as Node3D
                _t.add_child(n)
                n.global_position = far
        else:
            for nm: String in ["critical_hit", "ground_slam", "energy_shield"]:
                Spells.fx(_t, nm, far, 1.0, 1.0)
        for k in 6:
            await _wait(0.03)
            await RenderingServer.frame_post_draw
            var img := root.get_texture().get_image()
            img.resize(640, 360)
            img.save_png(ProjectSettings.globalize_path("res://renders/fx/origin_%s_%d.png" % [mode, k]))
        print("[ORIGIN] ", mode)
    quit()
