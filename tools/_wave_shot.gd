extends SceneTree
## the raid shockwave, caught mid-ring and after it has gone
var _t: Node3D

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    _run()

func _wait(s: float) -> void:
    var t0 := Time.get_ticks_msec()
    while Time.get_ticks_msec() - t0 < int(s * 1000.0):
        await process_frame

func _run() -> void:
    for i in 60:
        await process_frame
    root.get_window().size = Vector2i(1920, 1080)
    var cam := Camera3D.new()
    _t.add_child(cam)
    cam.global_position = Vector3(0, 16, 30)
    cam.look_at(Vector3(0, 2, 0), Vector3.UP)
    cam.make_current()
    await _wait(6.0)
    cam.make_current()
    _t.call("_screen_shockwave")
    var k := 0
    for t: float in [0.05, 0.3, 1.6]:
        await _wait(t)
        await RenderingServer.frame_post_draw
        var img := root.get_texture().get_image()
        img.resize(640, 360)
        img.save_png(ProjectSettings.globalize_path("res://renders/events/wave_%d.png" % k))
        k += 1
    quit()
