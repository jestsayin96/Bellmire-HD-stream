extends SceneTree
## Heroes of each calling at weapon/armour tiers 1, 3 and 5, dressed by the same calls
## HeroBody.refresh makes, held in the poses that show clipping. -> renders/gear/
var Rig: GDScript
var Gear: GDScript
var _t: Node3D
var _cam: Camera3D
var _at := Vector3.ZERO
var _pos := Vector3(0, 8, 8)
var _look_at := Vector3.ONE
var _out := ""

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    _out = ProjectSettings.globalize_path("res://renders/gear")
    DirAccess.make_dir_recursive_absolute(_out)
    _run()

func _process(_d: float) -> bool:
    if _cam:
        var eco = _t.get("economy")
        if eco:
            eco.clock = 0.5
            eco._dis_cool = 1e9
        var rd = _t.get("raids")
        if rd:
            rd.set("_raid_t", 9999.0)
        _cam.make_current()
        _cam.global_position = _pos
        _cam.look_at(_look_at, Vector3.UP)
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

func _hero(cls: String, tier: int) -> Node3D:
    var roster = _t.get("roster")
    var info: Dictionary = roster.CLASSES[cls]
    var h := {"class": cls, "weapon": tier, "armour": tier, "acc": {}, "cos": {}, "name": "T", "id": "gear_%s_%d" % [cls, tier]}
    var n := (load("res://addons/kaykit_character_pack_adventures/Characters/gltf/" + String(info["model"])) as PackedScene).instantiate() as Node3D
    _t.add_child(n)
    Gear.strip_props(n)
    var look: Dictionary = roster.weapon_look(h)
    var mesh: String = roster.weapon_mesh(h)
    var held: Node3D = Gear.equip(n, mesh if mesh.begins_with("res://") or mesh == "" else Gear.ADV + mesh, "handslot.r", "weapon", float(look["scale"]), float(look["glow"]))
    Gear.tint_piece(held, look.get("piece", {}))
    Gear.deco_piece(held, look.get("piece", {}))
    var off: String = roster.offhand_mesh(h)
    if off != "" and not off.begins_with("res://"):
        off = Gear.ADV + off
    Gear.equip(n, off, roster.offhand_bone(h), "offhand", Gear.offhand_scale(off))
    Gear.rank_trim(n, 4)
    print("[GEAR-KIT] ", cls, " t", tier, " weapon=", mesh.get_file(), " off=", off.get_file(), " scale=", look["scale"], " piece=", look.get("piece", {}).get("wrap", ""), " ", look.get("piece", {}).keys())
    return n

func _run() -> void:
    await _frames(60)
    Rig = load("res://scripts/rig.gd")
    Gear = load("res://scripts/gear.gd")
    _cam = Camera3D.new()
    _t.add_child(_cam)
    root.get_window().size = Vector2i(1920, 1080)
    var mk = _t.get("_market_pos")
    _at = (mk if mk is Vector3 else Vector3.ZERO) + Vector3(0, 0, 16)
    await _frames(340)
    var classes := OS.get_environment("GEAR_CLASSES")
    for cls: String in (classes.split(" ") if classes != "" else PackedStringArray(["knight", "barbarian", "rogue", "ranger", "mage"])):
        var made: Array = []
        for i in 3:
            var n := _hero(cls, [1, 3, 5][i])
            n.global_position = _at + Vector3((i - 1) * 2.4, 0, 0)
            made.append(n)
        var ap0: AnimationPlayer = Rig.find(made[0])
        var wanted := ["Idle", "Walking_A", "Cheer"]
        for c: String in ["2H_Melee_Attack_Chop" if cls == "barbarian" else "1H_Melee_Attack_Chop",
                "2H_Ranged_Shoot" if cls == "ranger" else ("Spellcast_Shoot" if cls == "mage" else "Sit_Chair_Idle")]:
            wanted.append(c)
        for clip: String in wanted:
            if not ap0.has_animation(clip):
                print("[GEAR] ", cls, " has no clip ", clip)
                continue
            for n: Node3D in made:
                var ap: AnimationPlayer = Rig.find(n)
                ap.play(clip)
                ap.seek(ap.current_animation_length * (0.45 if clip != "Idle" else 0.2), true)
                ap.pause()
            for view: Array in [["front", 0.45], ["back", PI - 0.45]]:
                for n: Node3D in made:
                    n.rotation.y = view[1]
                _pos = _at + Vector3(0, 2.9, 9.6)
                _look_at = _at + Vector3(0, 1.1, 0)
                _cam.fov = 40.0
                await _frames(8)
                await RenderingServer.frame_post_draw
                root.get_texture().get_image().save_png(_out + "/%s_%s_%s.png" % [cls, clip, view[0]])
        print("[GEAR] shot ", cls)
        for n: Node3D in made:
            n.queue_free()
        await _frames(5)
    quit()
