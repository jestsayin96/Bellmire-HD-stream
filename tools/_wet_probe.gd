extends SceneTree
## any town animal standing in the river, and whether the swamp pools reached the grass shader
func _initialize() -> void:
    _run()
func _run() -> void:
    var t: Node3D = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(t)
    for i in 900:
        await process_frame
    var wet: Array = []
    for a: Node3D in t.get("animals"):
        if is_instance_valid(a) and float(a.get("float_y")) == INF and a.global_position.y < -0.95:
            wet.append("%s y=%.1f river=%.1f" % [a.get("kind"), a.global_position.y, t.river_dist(a.global_position.x, a.global_position.z)])
    print("[WET] animals below the waterline: ", wet)
    var g = t.get_node_or_null("ToonGrass")
    print("[WET] grass pool_count=", g.material.get_shader_parameter("pool_count") if g else null)
    quit()
