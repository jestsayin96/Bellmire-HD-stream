extends SceneTree
## Watch the realistic heroes MOVE: frame strips (8 frames, 0.12 s apart) of walking and running,
## attacks, casting and capes, then a short dungeon fight filmed the same way. Run with --script
## (no Twitch) and the flags on.
var _t: Node3D
var _cam: Camera3D
var _aim := Vector3.ZERO
var _off := Vector3(0, 6, 8)
var _follow: Node3D = null
var _roster

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    _run()

func _process(_d: float) -> bool:
    if _cam:
        var rd = _t.get("raids")
        if rd:
            rd.set("_raid_t", 9999.0)
        var eco = _t.get("economy")
        if eco:
            eco.clock = 0.5
        var at := _follow.global_position + Vector3(0, 1.1, 0) if _follow and is_instance_valid(_follow) else _aim
        _cam.make_current()
        _cam.global_position = at + _off
        _cam.look_at(at, Vector3.UP)
        for c in root.find_children("*", "CanvasLayer", true, false):
            (c as CanvasLayer).visible = false
    return false

func _wait(s: float) -> void:
    var t0 := Time.get_ticks_msec()
    while Time.get_ticks_msec() - t0 < int(s * 1000.0):
        await process_frame

## 8 frames, cropped round the middle, side by side as one row (saved as res://renders/heroes/mo_<name>.png)
func _strip(name: String, every := 0.12, crop := Vector2i(480, 620)) -> void:
    var sheet := Image.create(crop.x * 4, crop.y * 2, false, Image.FORMAT_RGB8)
    for i in 8:
        await RenderingServer.frame_post_draw
        var img := root.get_texture().get_image()
        img.convert(Image.FORMAT_RGB8)
        sheet.blit_rect(img, Rect2i((img.get_width() - crop.x) / 2, (img.get_height() - crop.y) / 2, crop.x, crop.y), Vector2i((i % 4) * crop.x, (i / 4) * crop.y))
        await _wait(every)
    sheet.resize(sheet.get_width() / 2, sheet.get_height() / 2)
    sheet.save_png(ProjectSettings.globalize_path("res://renders/heroes/mo_%s.png" % name))

func _run() -> void:
    for i in 60:
        await process_frame
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 45.0
    root.size = Vector2i(1280, 720)
    await _wait(5.0)
    _roster = _t.get("roster")
    var classes := ["knight", "rogue", "mage", "monk", "cleric", "necromancer", "barbarian", "ranger"]
    var Body = load("res://scripts/hero_body.gd")
    var made: Array = []
    for k in classes.size():
        var id := "motion%d" % k
        var h: Dictionary = _roster.fresh(id, "Hero%d" % k, classes[k], "human")
        h["weapon"] = 3
        h["armour"] = 2 if k % 2 == 0 else 0
        if k == 1:
            h["cos"] = {"banner": "banner_blue"}
        if k == 6:
            h["acc"] = {"cloak": "guild_cloak"}
        var b: Node3D = Body.new()
        b.setup(_roster, id)
        b.town = _t
        b.stay = true
        _t.add_child(b)
        b.global_position = Vector3(k * 3.0 - 10.0, 0, 9)
        made.append(b)
    await _wait(2.0)
    _off = Vector3(3.5, 2.6, 4.5)
    # ---- walking and running (capes)
    for k in [0, 7, 2]:
        var b: Node3D = made[k]
        _follow = b
        b.call("go", b.global_position + Vector3(0, 0, 40), "motion", Callable())
        await _wait(1.2)
        await _strip("walk_%s" % classes[k])
        b.set("_route", [])
    # ---- every clip a fight or a spell asks for, on each hero in turn
    var clips := {0: "1H_Melee_Attack_Chop", 1: "Dualwield_Melee_Attack_Chop", 2: "Spellcast_Shoot", 3: "2H_Melee_Attack_Spin",
            4: "Spellcast_Raise", 5: "Spellcast_Long", 6: "2H_Melee_Attack_Chop", 7: "2H_Ranged_Shoot"}
    var Rig = load("res://scripts/rig.gd")
    for k in clips:
        var b: Node3D = made[k]
        _follow = b
        b.set("stay", true)
        b.rotation.y = 0.0
        var ap: AnimationPlayer = b.get("_anim")
        print("[MOTION] ", classes[k], " clip ", clips[k], " -> ", ap.has_animation(clips[k]))
        await _wait(0.4)
        Rig.play(ap, clips[k])
        await _strip("act_%s" % classes[k], 0.09)
    _follow = null
    for b: Node3D in made:
        b.queue_free()
    # ---- a short dungeon fight
    var ids := ["motion0", "motion1", "motion2", "motion4", "motion7"]
    var d: Node = load("res://scripts/delve.gd").new()
    d.set("town", _t)
    d.set("roster", _roster)
    d.set("start_floor", 3)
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
    _off = Vector3(0, 8.0, 7.0)
    for k in 6:
        await _wait(5.0)
        var mid := Vector3.ZERO
        var n := 0
        for m: Dictionary in d.party:
            if is_instance_valid(m["body"]):
                mid += (m["body"] as Node3D).global_position
                n += 1
        _aim = mid / maxf(1, n) + Vector3(0, 0.8, 0)
        await _strip("delve_%d" % k, 0.12, Vector2i(960, 620))
    print("[MOTION] delve floor=", d.floor_no, " state=", d.state, " kills=", d._kills)
    quit()
