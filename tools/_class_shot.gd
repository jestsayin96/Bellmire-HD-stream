extends SceneTree
## the dark classes, the monk, and the tier-3 sceptre candidates, at the game camera's height
func _initialize() -> void:
    _run()
func _run() -> void:
    await process_frame
    var Body = load("res://scripts/universal_body.gd")
    var G = load("res://scripts/gear.gd")
    root.size = Vector2i(1920, 1080)
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color(0.23, 0.23, 0.24)
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.7, 0.72, 0.8)
    e.ambient_light_energy = 0.5
    env.environment = e
    root.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-50, 28, 0)
    root.add_child(sun)
    var cam := Camera3D.new()
    root.add_child(cam)
    cam.fov = 30.0
    cam.make_current()
    var classes := ["cleric", "mage", "sage", "necromancer", "druid", "warlock"]
    var weapons := ["res://assets/gear/hammer_A.gltf", "res://assets/gear/hammer_B.gltf", "res://assets/gear/custom/WarhammerModel.glb",
            "res://assets/gear/artifact/sceptre_golden.glb", "res://assets/gear/artifact/staff_golden.glb", "res://assets/gear/custom/MoonStaff.glb"]
    for k in classes.size():
        var b: Node3D = Body.hero(classes[k], k % 2 == 1, 1)
        root.add_child(b)
        b.position = Vector3((k - 2.5) * 2.1, 0, 0)
        (b.get_node("AnimationPlayer") as AnimationPlayer).play("Idle")
        G.equip(b, weapons[k], "handslot.r", "weapon", G.hand_scale(weapons[k]))
    for s in [["near", Vector3(0, 5.5, 13.0)], ["far", Vector3(0, 19, 24)]]:
        cam.position = s[1]
        cam.look_at(Vector3(0, 1.2, 0), Vector3.UP)
        for i in 40:
            await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().get_region(Rect2i(0, 240, 1920, 600)).save_png(ProjectSettings.globalize_path("res://renders/heroes/sceptre_%s.png" % s[0]))
    quit()
