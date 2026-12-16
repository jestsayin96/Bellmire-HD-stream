extends SceneTree
## NPCs holding lanterns and mugs, dressed by Gear.dress_role, close up. -> renders/gear/grip_*.png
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
        for l: Node3D in root.find_children("*", "Label3D", true, false):
            l.visible = false
        for n: Node in _t.find_children("*", "Node3D", true, false):
            if n.get("person_name") != null:
                (n as Node3D).visible = false
    return false

func _frames(n: int) -> void:
    for i in n:
        await process_frame

func _run() -> void:
    await _frames(60)
    Rig = load("res://scripts/rig.gd")
    Gear = load("res://scripts/gear.gd")
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 34.0
    root.get_window().size = Vector2i(1920, 1080)
    var mk = _t.get("_market_pos")
    var at: Vector3 = (mk if mk is Vector3 else Vector3.ZERO) + Vector3(0, 0, 16)
    await _frames(340)
    var made: Array = []
    var i := 0
    for pair: Array in [["miner", "Rogue.glb"], ["innkeeper", "Barbarian.glb"], ["crier", "Mage.glb"], ["watch", "Knight.glb"]]:
        var n := (load("res://addons/kaykit_character_pack_adventures/Characters/gltf/" + pair[1]) as PackedScene).instantiate() as Node3D
        _t.add_child(n)
        Gear.strip_props(n)
        Gear.dress_role(n, pair[0])
        n.global_position = at + Vector3((i - 1.5) * 1.7, 0, 0)
        n.rotation.y = 0.35
        made.append(n)
        i += 1
    for clip: String in ["Idle", "Walking_A", "Use_Item", "Cheer"]:
        for n: Node3D in made:
            var ap: AnimationPlayer = Rig.find(n)
            ap.play(clip)
            ap.seek(ap.current_animation_length * 0.45, true)
            ap.speed_scale = 0.0        # held, but still "playing" as far as the game is concerned
        _pos = at + Vector3(0, 2.0, 8.6)
        _aim = at + Vector3(0, 0.95, 0)
        await _frames(10)
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://renders/gear/grip_%s.png" % clip))
        print("[GRIP] ", clip)
    quit()
