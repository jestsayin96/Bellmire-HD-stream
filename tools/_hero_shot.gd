extends SceneTree
## Realistic heroes on a bare stage, dressed, armed and posed. -> renders/heroes/
## HERO_CLASS picks who (default knight).
var Rig: GDScript
var Gear: GDScript
var Universal: GDScript
var _t: Node3D
var _cam: Camera3D
var _pos := Vector3(0, 8, 8)
var _aim := Vector3.ONE

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://renders/heroes"))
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
    return false

func _knight(female: bool, at: Vector3) -> Node3D:
    var n: Node3D = Universal.knight(female)
    _t.add_child(n)
    n.global_position = at
    Gear.equip(n, Gear.ADV + "sword_1handed.gltf", "handslot.r", "weapon")
    Gear.equip(n, Gear.ADV + "shield_square.gltf", "handslot.l", "offhand")
    return n

## a hero of a class, armed by the calls HeroBody.refresh makes
func _armed(cls: String, female: bool, tier: int, k: int) -> Node3D:
    var roster = _t.get("roster")
    var h := {"class": cls, "weapon": tier, "armour": tier, "acc": {}, "cos": {}, "name": "T", "id": "line_" + cls}
    var n: Node3D = Universal.hero(cls, female, k)
    _t.add_child(n)
    var mesh: String = roster.weapon_mesh(h)
    if mesh != "" and not mesh.begins_with("res://"):
        mesh = Gear.ADV + mesh
    var look: Dictionary = roster.weapon_look(h)
    var held: Node3D = Gear.equip(n, mesh, "handslot.r", "weapon", float(look["scale"]), float(look["glow"]))
    Gear.tint_piece(held, look.get("piece", {}))
    Gear.deco_piece(held, look.get("piece", {}))
    var off: String = roster.offhand_mesh(h)
    if off != "" and not off.begins_with("res://"):
        off = Gear.ADV + off
    var got: Node3D = Gear.equip(n, off, roster.offhand_bone(h), "offhand", Gear.offhand_scale(off))
    if (mesh != "" and held == null) or (off != "" and got == null):
        print("[HERO] NOT EQUIPPED ", cls, " ", mesh.get_file(), "=", held != null, " ", off.get_file(), "=", got != null)
    return n

func _lineup(at: Vector3) -> void:
    var classes: Array = Universal.HEROES.keys()
    var missing: Array = []
    var roster = _t.get("roster")
    for k: String in roster.CLASSES:
        if not Universal.HEROES.has(k):
            missing.append(k)
    print("[HERO] classes=", classes.size(), " roster classes without a look=", missing)
    for part in 3:
        var names: Array = classes.slice(part * 5, part * 5 + 5)
        var made: Array = []
        for i in names.size():
            for female in 2:
                var n := _armed(names[i], female == 1, 3, i * 4 + 1)
                n.global_position = at + Vector3((i - 2) * 2.1 + female * 0.5, 0, -female * 3.2)
                made.append(n)
        var p := deg_to_rad(-48.0)
        for shot: Array in [["level", "Idle", 0.2], ["game", "Idle", 0.2], ["attack", "1H_Melee_Attack_Chop", 0.4]]:
            for n: Node3D in made:
                var ap: AnimationPlayer = Rig.find(n)
                ap.play(shot[1], 0.0)
                ap.seek(ap.current_animation_length * float(shot[2]), true)
                ap.pause()
            _cam.fov = 40.0
            var mid := at + Vector3(0.3, 1.0, -1.4)
            if shot[0] == "level":
                _pos = at + Vector3(0.3, 3.0, 9.6)
            else:
                _pos = mid + Vector3(0, -sin(p), cos(p)) * 13.0
            _aim = mid
            for i in 10:
                await process_frame
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://renders/heroes/line%d_%s.png" % [part, shot[0]]))
        print("[HERO] lineup ", part, " ", names)
        for n: Node3D in made:
            n.queue_free()
        for i in 5:
            await process_frame

## every weapon, shield and hand prop the game can put on a hero, on a realistic hand
func _weapons(at: Vector3) -> void:
    var paths := {}
    for f: String in Gear.FAMILIES:
        for p: String in Gear.FAMILIES[f]:
            paths[p if p.begins_with("res://") else Gear.ADV + p] = true
    for k: String in Gear.KINDS:
        for p: String in Gear.KINDS[k]["kit"]:
            paths[p] = true
    for role: String in Gear.ROLE_GEAR:
        for i in 2:
            if String(Gear.ROLE_GEAR[role][i]) != "":
                paths[String(Gear.ROLE_GEAR[role][i])] = true
    var roster = _t.get("roster")
    for cls: String in roster.CLASSES:
        for tier in [0, 1, 4, 5]:
            var off: String = roster.offhand_mesh({"class": cls, "armour": tier})
            if off != "":
                paths[off if off.begins_with("res://") else Gear.ADV + off] = true
    var list: Array = paths.keys()
    var bad: Array = []
    print("[HERO] held items=", list.size())
    var page := 0
    var made: Array = []
    for i in list.size():
        var p: String = list[i]
        var n: Node3D = Universal.hero("monk", false, 1)
        _t.add_child(n)
        var slot := i % 24
        n.global_position = at + Vector3((slot % 8 - 3.5) * 1.55, 0, -(slot / 8) * 2.6)
        n.rotation.y = 0.45
        var left := p.get_file().begins_with("shield") or p.get_file().begins_with("spellbook") or p.get_file().begins_with("lantern")
        var got: Node3D = Gear.equip(n, p, "handslot.l" if left else "handslot.r", "offhand" if left else "weapon", float(Gear.hand_scale(p)))
        if got == null and not p.get_file().begins_with("quiver"):
            bad.append(p.get_file())
        var ap: AnimationPlayer = Rig.find(n)
        ap.play("Idle", 0.0)
        ap.seek(0.3, true)
        ap.pause()
        made.append(n)
        if slot == 23 or i == list.size() - 1:
            _cam.fov = 45.0
            _pos = at + Vector3(0, 5.4, 9.5)
            _aim = at + Vector3(0, 0.7, -2.4)
            for k in 12:
                await process_frame
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://renders/heroes/weapons_%d.png" % page))
            for m: Node3D in made:
                m.queue_free()
            made.clear()
            page += 1
            for k in 4:
                await process_frame
    print("[HERO] failed to equip: ", bad, " pages=", page)

func _run() -> void:
    for i in 60:
        await process_frame
    Rig = load("res://scripts/rig.gd")
    Gear = load("res://scripts/gear.gd")
    Universal = load("res://scripts/universal_body.gd")
    _cam = Camera3D.new()
    _t.add_child(_cam)
    root.get_window().size = Vector2i(1920, 1080)
    for i in 300:
        await process_frame
    var at := Vector3(0, 300, 0)
    var floor_mi := MeshInstance3D.new()
    var pm := PlaneMesh.new()
    pm.size = Vector2(200, 200)
    floor_mi.mesh = pm
    var fm := StandardMaterial3D.new()
    fm.albedo_color = Color(0.30, 0.34, 0.30)
    floor_mi.material_override = fm
    _t.add_child(floor_mi)
    floor_mi.global_position = at
    if OS.get_environment("HERO_MODE") == "weapons":
        await _weapons(at)
        quit()
        return
    if OS.get_environment("HERO_MODE") == "lineup":
        await _lineup(at)
        quit()
        return
    var made := [_knight(false, at + Vector3(-1.1, 0, 0)), _knight(true, at + Vector3(1.1, 0, 0))]
    var clips := {"Idle": 0.2, "Walking_A": 0.25, "1H_Melee_Attack_Chop": 0.4, "2H_Melee_Idle": 0.3, "Hit_A": 0.35, "Death_A": 0.97}
    var mid := at + Vector3(0, 1.1, 0)
    var p := deg_to_rad(-48.0)
    for clip: String in clips:
        for view: Array in [["game_front", 0.0], ["game_side", -PI * 0.5], ["level", 0.45]]:
            for n: Node3D in made:
                n.rotation.y = view[1]
                var ap: AnimationPlayer = Rig.find(n)
                if not ap.has_animation(clip):
                    print("[HERO] missing clip ", clip)
                    continue
                ap.play(clip, 0.0)
                ap.seek(ap.current_animation_length * float(clips[clip]), true)
                ap.pause()
            if view[0] == "level":
                _cam.fov = 32.0
                _pos = at + Vector3(0, 1.5, 7.0)
            else:
                _cam.fov = 32.0
                _pos = mid + Vector3(0, -sin(p), cos(p)) * 7.5
            _aim = mid
            for i in 10:
                await process_frame
            await RenderingServer.frame_post_draw
            var img := root.get_texture().get_image()
            img = img.get_region(Rect2i(360, 0, 1200, 1080))
            img.resize(600, 540)
            img.save_png(ProjectSettings.globalize_path("res://renders/heroes/knight_%s_%s.png" % [clip, view[0]]))
        print("[HERO] ", clip)
    quit()
