extends SceneTree
## the armourer's and smith's racks with a full store of gear. -> renders/gear/rack_*.png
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
            eco.stock["gear"] = 8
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
    await _frames(400)
    _cam = Camera3D.new()
    _t.add_child(_cam)
    _cam.fov = 45.0
    root.get_window().size = Vector2i(1920, 1080)
    var frames: Dictionary = _t.get("_shop_frame")
    _t.call("_stock_piles")
    var fr: Array = frames["armorer"]
    var spot: Vector2 = _t.get("ARMOR_RACK") if _t.get("ARMOR_RACK") != null else Vector2(-2.8, 2.5)
    var rack: Vector3 = fr[0] + fr[1] * spot.x + fr[2] * spot.y
    rack.y = _t.call("height_at", rack.x, rack.z)
    # front (from the street), three-quarter, behind
    for view: Array in [["front", fr[2] * 3.6 + Vector3(0, 1.8, 0)], ["quarter", fr[2] * 4.5 + fr[1] * -3.5 + Vector3(0, 3.2, 0)], ["back", fr[2] * -4.5 + Vector3(0, 2.6, 0)]]:
        _pos = rack + view[1]
        _aim = rack + Vector3(0, 0.9, 0)
        await _frames(20)
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://renders/gear/rack_%s.png" % view[0]))
        print("[RACK] ", view[0], " at ", rack)
    quit()
