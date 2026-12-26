extends SceneTree
## close-up of each building's door, on a plain stage: SHOT_DIR/<model>.png
var _list := []
var _i := 0
var _w := 0
var _n: Node3D
var _cam: Camera3D
var _town
func _initialize() -> void:
	_town = load("res://scripts/town.gd").new()
	for f in DirAccess.get_files_at("res://assets/buildings"):
		if f.ends_with(".glb") and f.begins_with(OS.get_environment("DOOR_PREFIX")):
			_list.append(f)
	_cam = Camera3D.new()
	_cam.fov = 40
	root.add_child(_cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	root.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.65, 0.8)
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	root.add_child(env)

func _process(_d: float) -> bool:
	_w += 1
	if _n == null:
		if _i >= _list.size():
			_town.free()
			quit()
			return true
		_n = load("res://assets/buildings/" + _list[_i]).instantiate()
		root.add_child(_n)
		_town._align_doors(_n)
		var best: Node3D = null
		for d in _n.find_children("Door_*", "Node3D", true, false):
			var b: AABB = _town._mesh_box(d)
			if b.size != Vector3.ZERO and (best == null or b.get_center().z > _town._mesh_box(best).get_center().z):
				best = d
		var c: Vector3 = _town._mesh_box(best).get_center() if best else Vector3(0, 1.5, 4)
		_cam.global_position = c + Vector3(0.0, 0.3, 4.2)
		_cam.look_at(c)
		_w = 0
	elif _w >= 4:
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOT_DIR"), _list[_i].get_basename()])
		_n.free()
		_n = null
		_i += 1
	return false
