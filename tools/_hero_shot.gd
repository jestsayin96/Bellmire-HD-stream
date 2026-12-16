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
