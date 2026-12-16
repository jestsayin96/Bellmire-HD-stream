extends SceneTree
## Every spell and effect, between a hero and a skeleton on a bare stage: three snapshots, frame
## time against the quiet baseline, and whatever is still there 9 s later. -> renders/fx/
var Spells: GDScript
var Monster: GDScript
var Bestiary: GDScript
var _t: Node3D
var _stage: Node3D
var _cam: Camera3D
var _pos := Vector3(0, 8, 8)
var _aim := Vector3.ONE
var _out := ""
var _dts: Array = []

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    _out = ProjectSettings.globalize_path("res://renders/fx")
    DirAccess.make_dir_recursive_absolute(_out)
    _run()

func _process(d: float) -> bool:
    _dts.append(d)
    if _cam:
        var eco = _t.get("economy")
        if eco:
            eco.clock = 0.5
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

func _avg() -> float:
    var t := 0.0
    for d: float in _dts:
        t += d
    return t / maxf(1, _dts.size()) * 1000.0

func _run() -> void:
    for i in 60:
        await process_frame
    Spells = load("res://scripts/spells.gd")
    Monster = load("res://scripts/monster.gd")
    Bestiary = load("res://scripts/bestiary.gd")
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 40.0
    root.get_window().size = Vector2i(1920, 1080)
    for i in 340:
        await process_frame
    var at := Vector3(0, 300, 0)
    _stage = Node3D.new()
    _t.add_child(_stage)
    var floor_mi := MeshInstance3D.new()
    var pm := PlaneMesh.new()
    pm.size = Vector2(200, 200)
    floor_mi.mesh = pm
    var fm := StandardMaterial3D.new()
    fm.albedo_color = Color(0.30, 0.33, 0.30)
    floor_mi.material_override = fm
    _t.add_child(floor_mi)
    floor_mi.global_position = at
    var hero := (load("res://assets/characters/kaykit_adv2/hero_Mage.tscn") as PackedScene).instantiate() as Node3D
    _stage.add_child(hero)
    hero.global_position = at + Vector3(-3, 0, 0)
    hero.rotation.y = PI * 0.5
    (hero.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).play("Idle")
    var foe: Node3D = Monster.new()
    foe.set("def", Bestiary.make("warrior"))
    foe.set("state", 0)
    foe.position = at + Vector3(3, 0, 0)
    _stage.add_child(foe)
    foe.rotation.y = -PI * 0.5
    _pos = at + Vector3(0, 6.0, 13.0)
    _aim = at + Vector3(0, 1.0, 0)
    await _wait(1.5)
    foe.set_process(false)
    var jobs: Array = []
    for k: String in Spells.ORDER:
        jobs.append(["spell_" + k, k])
    var dirs := Array(DirAccess.get_directories_at("res://fx"))
    for d: String in dirs:
        if d != "shared":
            jobs.append(["fx_" + d, d])
    var only := OS.get_environment("FX_ONLY")
    for j: Array in jobs:
        var label: String = j[0]
        if only != "" and not only.split(" ").has(label):
            continue
        _dts.clear()
        await _wait(0.6)
        var base := _avg()
        var before := _stage.get_child_count()
        var hb := hero.get_child_count()
        var fb := foe.get_child_count()
        var early := OS.get_environment("FX_EARLY") != ""
        if early:        # once to load and compile, then the one that is filmed
            Spells.fx(_stage, j[1], at + Vector3(0, 0.9, 0), 1.0, 2.0) if not label.begins_with("spell_") else Spells.cast(j[1], hero, foe)
            await _wait(4.0)
        _dts.clear()
        var ok := true
        if label.begins_with("spell_"):
            var tgt: Variant = hero if Spells.ON_BODY.has(j[1]) else foe
            Spells.cast(j[1], hero, tgt)
        else:
            ok = Spells.fx(_stage, j[1], at + Vector3(0, 0.9, 0), 1.0, 2.0) != null
        var strip := Image.create(1920, 360, false, Image.FORMAT_RGB8)
        var i := 0
        for t: float in ([0.01, 0.05, 0.08] if early else [0.15, 0.35, 0.6]):
            await _wait(t)
            await RenderingServer.frame_post_draw
            var img := root.get_texture().get_image()
            img = img.get_region(Rect2i(320, 100, 1280, 720))
            img.resize(640, 360)
            img.convert(Image.FORMAT_RGB8)
            strip.blit_rect(img, Rect2i(0, 0, 640, 360), Vector2i(i * 640, 0))
            i += 1
        var worst := 0.0
        for d: float in _dts:
            worst = maxf(worst, d)
        var during := _avg()
        strip.save_png(_out + "/%s%s.png" % ["early_" if early else "", label])
        await _wait(8.0)
        var left: Array = []
        for n: Node in _stage.get_children().slice(before):
            left.append(n.name)
        print("[FXT] ", label, " made=", ok, " ms base=", snappedf(base, 0.1), " during=", snappedf(during, 0.1), " worst=", snappedf(worst * 1000.0, 1.0),
                " left=", left.size(), " ", left.slice(0, 4), " on_hero=", hero.get_child_count() - hb, " on_foe=", foe.get_child_count() - fb)
    quit()
