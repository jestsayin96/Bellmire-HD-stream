extends Node
## FIX-MAP (Dec 14): the hub's Map tab is drawn from the REAL town. F7 in the game takes one top-down picture
## (map_live.png + map_live.json in the project folder); the snapshot publishes the landmark pins and live hero
## dots in the SAME square, so the hub can lay them over the picture.

var town: Node
const IMG := 2048
const MIN_HALF := 70.0

func setup(t: Node) -> void:
	town = t
	print("MAP LIVE ready: press F7 in the game to photograph the town for the hub Map tab")

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F7:
		capture()

func landmarks() -> Array:
	var out: Array = []
	if town == null:
		return out
	var add := func(label: String, key: String, p: Vector3) -> void:
		if p != Vector3.INF and p != Vector3.ZERO:
			out.append({"id": key, "label": label, "x": snappedf(p.x, 0.1), "z": snappedf(p.z, 0.1)})
	add.call("Town square", "square", town.director_pos("square"))
	add.call("The Inn", "inn", town.director_pos("inn"))
	add.call("The well", "well", town.director_pos("well"))
	add.call("The smithy", "smithy", town.director_pos("smithy"))
	add.call("Scar mouth", "scar", town.director_pos("scar"))
	if town.has_method("_gate"):
		add.call("Town gate", "gate", town.call("_gate", -1.0))
	return out

## one square that holds every landmark with room around it: {cx, cz, half}
func bounds() -> Dictionary:
	var lm := landmarks()
	if lm.is_empty():
		return {"cx": 0.0, "cz": 0.0, "half": MIN_HALF}
	var minx := 1e9; var maxx := -1e9; var minz := 1e9; var maxz := -1e9
	for p in lm:
		minx = minf(minx, float(p["x"])); maxx = maxf(maxx, float(p["x"]))
		minz = minf(minz, float(p["z"])); maxz = maxf(maxz, float(p["z"]))
	var half := maxf(MIN_HALF, maxf(maxx - minx, maxz - minz) * 0.5 * 1.4)
	return {"cx": snappedf((minx + maxx) * 0.5, 0.1), "cz": snappedf((minz + maxz) * 0.5, 0.1), "half": snappedf(half, 0.1)}

func hero_dots() -> Array:
	var out: Array = []
	if town == null:
		return out
	for uid in town.heroes:
		var b = town.heroes[uid]
		if b == null or not is_instance_valid(b) or not b.is_inside_tree():
			continue
		var p: Vector3 = b.global_position
		out.append({"n": String(b.person_name), "x": snappedf(p.x, 0.5), "z": snappedf(p.z, 0.5)})
		if out.size() >= 60:
			break
	return out

func snapshot_block() -> Dictionary:
	return {"bounds": bounds(), "pins": landmarks(), "heroes": hero_dots()}

func capture() -> void:
	if town == null:
		return
	var bd := bounds()
	var vp := SubViewport.new()
	vp.size = Vector2i(IMG, IMG)
	vp.world_3d = get_viewport().world_3d
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # cameras move in _process; bodies are interpolated
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(bd["half"]) * 2.0
	cam.near = 1.0
	cam.far = 600.0
	vp.add_child(cam)
	add_child(vp)
	cam.global_position = Vector3(float(bd["cx"]), 250.0, float(bd["cz"]))
	cam.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	cam.current = true
	# Clean photo: hide speech bubbles / name plates (Label3D) and any cloud layer, fog off.
	var hidden: Array = []
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			if c == vp:
				continue
			stack.append(c)
		if n is Label3D or (n is Node3D and String(n.name).to_lower().contains("cloud")):
			if (n as Node3D).visible:
				(n as Node3D).visible = false
				hidden.append(n)
	var env_src: Environment = null
	for w in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		env_src = (w as WorldEnvironment).environment
		break
	if env_src != null:
		var e2: Environment = env_src.duplicate()
		e2.fog_enabled = false
		e2.volumetric_fog_enabled = false
		cam.environment = e2
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var img := vp.get_texture().get_image()
	for h in hidden:
		if is_instance_valid(h):
			(h as Node3D).visible = true
	var dir := ProjectSettings.globalize_path("res://")
	var err := img.save_png(dir + "map_live.png")
	var f := FileAccess.open(dir + "map_live.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(bd))
		f.close()
	print("MAP LIVE saved %smap_live.png (err=%d) bounds=%s" % [dir, err, str(bd)])
	vp.queue_free()
