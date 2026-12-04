extends Node
## U260: windowed tier-row sweep at 100/125/150%. Hosts Town.tscn at runtime (autoloads present).
func _ready() -> void:
	var inst: Node = (load("res://Town.tscn") as PackedScene).instantiate()
	add_child(inst)
	print("U260: Town loaded")
	for i in range(240):
		await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout
	for s in [1.0, 1.25, 1.5]:
		UiTheme.set_scale(s)
		for i in range(30):
			await get_tree().process_frame
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var p := "res://renders/u260_tier_row_%d.png" % int(s * 100)
		img.save_png(p)
		print("U260: SAVED ", p, " ", img.get_width(), "x", img.get_height())
	get_tree().quit()
