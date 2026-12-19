extends RefCounted
## a plain stage in its own world: lay bodies out on it, photograph it
var vp: SubViewport
var cam: Camera3D
var stuff: Node3D

func open(host: Node, size := Vector2i(1600, 900)) -> void:
	vp = SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	host.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.40, 0.46)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.85)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, 140, 0)
	fill.light_energy = 0.45
	vp.add_child(fill)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	floor_m.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.46, 0.48)
	floor_m.material_override = m
	vp.add_child(floor_m)
	cam = Camera3D.new()
	cam.current = true
	vp.add_child(cam)
	stuff = Node3D.new()
	vp.add_child(stuff)

func clear() -> void:
	for c in stuff.get_children():
		c.queue_free()

func add(n: Node3D, at: Vector3, yaw := 0.0) -> void:
	stuff.add_child(n)
	n.position = at
	n.rotation.y = yaw

func label(n: Node3D, text: String, h := 2.6) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.006
	l.no_depth_test = true
	n.add_child(l)
	l.position = Vector3(0, h, 0)

## straight-on view of a w x h metre area centred at `at`
func frame(at: Vector3, width: float, tilt := 8.0) -> void:
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = width * float(vp.size.y) / float(vp.size.x)
	var back := Vector3(0, sin(deg_to_rad(tilt)), cos(deg_to_rad(tilt))) * 30.0
	cam.position = at + back
	cam.look_at(at)

func shot(h, path: String) -> void:
	await h.wait(0.5)
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)
