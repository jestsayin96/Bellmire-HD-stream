extends SceneTree
## Dungeon set pieces on a bare stage (lava as floorgen builds it, portcullis down and raised, a loot
## purse), then a real party on floor 30: the teleporter pad, and the moment they step onto it.
var _t: Node3D
var _cam: Camera3D
var _pos := Vector3(0, 8, 8)
var _aim := Vector3.ONE

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://renders/events"))
    _run()

func _process(_d: float) -> bool:
    if _cam:
        var rd = _t.get("raids")
        if rd:
            rd.set("_raid_t", 9999.0)
        _cam.make_current()
        _cam.global_position = _pos
        _cam.look_at(_aim, Vector3.UP)
        for c in root.find_children("*", "CanvasLayer", true, false):
            (c as CanvasLayer).visible = false
    return false

func _wait(s: float) -> void:
    var t0 := Time.get_ticks_msec()
    while Time.get_ticks_msec() - t0 < int(s * 1000.0):
        await process_frame

func _save(k: String) -> void:
    await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    img.resize(640, 360)
    img.save_png(ProjectSettings.globalize_path("res://renders/events/%s.png" % k))
    print("[DUN] ", k)

func _run() -> void:
    for i in 60:
        await process_frame
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 45.0
    root.get_window().size = Vector2i(1920, 1080)
    await _wait(5.0)
    var at := Vector3(0, 300, 0)
    # lava: both materials floorgen chooses between
    var i := 0
    for path: String in ["res://assets/local_only/reeboo_surfaces/materials/fire/lava_basalt.tres", "res://assets/shaders/lava.gdshader"]:
        if not ResourceLoader.exists(path):
            continue
        var mi := MeshInstance3D.new()
        var pm := PlaneMesh.new()
        pm.size = Vector2(5, 5)
        mi.mesh = pm
        if path.ends_with(".tres"):
            mi.material_override = load(path)
        else:
            var sm := ShaderMaterial.new()
            sm.shader = load(path)
            mi.material_override = sm
        _t.add_child(mi)
        mi.global_position = at + Vector3(i * 6.0, 0, 0)
        i += 1
    _pos = at + Vector3(3, 9, 9)
    _aim = at + Vector3(3, 0, 0)
    await _wait(1.0)
    await _save("lava_a")
    await _wait(1.5)
    await _save("lava_b")
    var parts = load("res://scripts/dungeon_parts.gd")
    var gate: Node3D = parts.portcullis(4.0, 4.0, 0)
    _t.add_child(gate)
    gate.global_position = at + Vector3(20, 0, 0)
    _pos = at + Vector3(23, 3.5, 9)
    _aim = at + Vector3(20, 2, 0)
    await _wait(0.5)
    await _save("gate_0_start")
    if gate.has_meta("drop"):
        (gate.get_meta("drop") as Callable).call()
    await _wait(0.12)
    await _save("gate_1_falling")
    await _wait(1.0)
    await _save("gate_2_down")
    (gate.get_meta("raise") as Callable).call(2.0)
    await _wait(1.0)
    await _save("gate_3_rising")
    await _wait(1.6)
    await _save("gate_4_raised")
    var delve_script = load("res://scripts/delve.gd")
    var purse := (load(delve_script.PURSE_MODEL) as PackedScene).instantiate() as Node3D
    purse.scale = Vector3.ONE * delve_script.PURSE_SCALE
    _t.add_child(purse)
    purse.global_position = at + Vector3(40, -0.0003 * delve_script.PURSE_SCALE, 0)
    load("res://scripts/rig.gd").fix_vcol(purse)
    _pos = at + Vector3(40, 2.5, 3.5)
    _aim = at + Vector3(40, 0.2, 0)
    await _wait(0.6)
    await _save("loot_purse")
    # a real party on floor 30
    var roster = _t.get("roster")
    var ids: Array = []
    for k in 4:
        var h: Dictionary = roster.fresh("tp%d" % k, "Tess%d" % k, ["knight", "mage", "ranger", "cleric"][k], "human")
        h["weapon"] = 5
        h["armour"] = 5
        h["oil"] = 5
        ids.append("tp%d" % k)
    var d: Node = delve_script.new()
    d.set("town", _t)
    d.set("roster", roster)
    d.set("start_floor", 30)
    _t.set("delve", d)
    _t.add_child(d)
    d.start(ids)
    for m: Dictionary in d.party:
        m["max"] = 100000.0
        m["hp"] = 100000.0
    var waited := 0.0
    while waited < 40.0 and (d.dun == null or not is_instance_valid(d.dun) or not d.dun.info.has("entry")):
        await _wait(0.5)
        waited += 0.5
    await _wait(4.0)
    var entry: Vector3 = d.dun.info["entry"] + d.dun.global_position
    var pad: Vector3 = d.get("_pad_at")
    print("[DUN] pad on floor=", d.dun._on_floor(pad - d.dun.global_position))
    _pos = pad + Vector3(5, 9, 7)
    _aim = pad + Vector3(0, 0.8, 0)
    await _wait(1.0)
    await _save("tp_pad")
    print("[DUN] floor=", d.floor_no, " is_teleport=", d.is_teleport_floor(d.floor_no), " lava pools=", (d.dun as Node).find_children("*Lava*", "Node3D", true, false).size(), " gates=", (d.dun.info.get("gates", []) as Array).size())
    d._finish()
    await _wait(0.15)
    await _save("tp_flash")
    await _wait(0.6)
    await _save("tp_after")
    quit()
