extends SceneTree
## In-world labels: the town's bubbles and names from the game camera, then a knot of monsters and
## heroes hurt, casting and killed, to see what overlaps and what is left behind. -> renders/labels/
var _t: Node3D
var _cam: Camera3D
var _pos := Vector3(0, 8, 8)
var _aim := Vector3.ONE

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://renders/labels"))
    _run()

func _process(_d: float) -> bool:
    if _cam:
        var rd = _t.get("raids")
        if rd:
            rd.set("_raid_t", 9999.0)
        var eco = _t.get("economy")
        if eco:
            eco.clock = 0.5
        _cam.make_current()
        _cam.global_position = _pos
        _cam.look_at(_aim, Vector3.UP)
    return false

func _wait(s: float) -> void:
    var t0 := Time.get_ticks_msec()
    while Time.get_ticks_msec() - t0 < int(s * 1000.0):
        await process_frame

func _save(k: String) -> void:
    await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    img.resize(960, 540)
    img.save_png(ProjectSettings.globalize_path("res://renders/labels/%s.png" % k))
    var up := 0
    for n: Node in _t.find_children("*", "Node3D", true, false):
        if n.get("person_name") != null and n.get("_shout") != null and (n.get("_shout") as Label3D).visible:
            up += 1
    print("[LBL] ", k, " bubbles up=", up)

func _run() -> void:
    for i in 60:
        await process_frame
    var Monster = load("res://scripts/monster.gd")
    var Bestiary = load("res://scripts/bestiary.gd")
    var Spells = load("res://scripts/spells.gd")
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 55.0
    root.get_window().size = Vector2i(1920, 1080)
    var p := deg_to_rad(-48.0)
    _aim = Vector3(0, 0.9, 0)
    _pos = _aim + Vector3(0, -sin(p), cos(p)) * 34.0
    for k in 4:
        await _wait(9.0)
        await _save("town_%d" % k)
    _pos = _aim + Vector3(0, -sin(p), cos(p)) * 60.0
    await _wait(2.0)
    await _save("town_wide")
    var at := Vector3(10, 0, 12)
    var foes: Array = []
    for i in 5:
        var m: Node3D = Monster.new()
        m.set("def", Bestiary.make(["warrior", "orc", "minion", "fiend", "warlock"][i]))
        m.set("state", 0)
        m.position = at + Vector3((i - 2) * 1.4, 0, -0.6 if i % 2 else 0.4)
        _t.add_child(m)
        foes.append(m)
    _aim = at + Vector3(0, 1.0, 0)
    _pos = _aim + Vector3(0, -sin(p), cos(p)) * 13.0
    await _wait(2.0)
    for m: Node3D in foes:
        m.hurt(12.0)
        m.hurt(9.0, true)
    for i in 3:
        Spells.name_over(foes[i], "fire")
    await _wait(0.25)
    await _save("fight_hurt")
    for m: Node3D in foes:
        m.hurt(100000.0)
        if not bool(m.get("_dead")):
            m.die()
    await _wait(1.2)
    await _save("fight_dead")
    await _wait(2.6)
    await _save("fight_gone")
    var left := 0
    for m in foes:
        if is_instance_valid(m):
            left += 1
    print("[LBL] monsters still in tree=", left)
    quit()
