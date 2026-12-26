extends RefCounted
## the whole town and its roads from straight above, in tiles
func run(h):
	var t = h.town
	await h.wait(20.0)
	await h.solo()
	var cam := Camera3D.new()
	t.add_child(cam)
	cam.current = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 120.0
	cam.far = 2000.0
	for c in [["mid", 0, 0, 90], ["west", -110, 0, 120], ["east", 110, 0, 120], ["north", 0, -100, 120], ["south", 0, 100, 120], ["all", 0, 0, 420]]:
		cam.size = float(c[3])
		cam.global_position = Vector3(c[1], 400.0, c[2])
		cam.rotation = Vector3(-PI / 2.0, 0, 0)
		await h.wait(0.8)
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOT_DIR"), c[0]])
	h.get_tree().quit()
