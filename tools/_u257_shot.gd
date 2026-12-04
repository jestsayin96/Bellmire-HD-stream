@tool
extends SceneTree

func _init() -> void:
	var win := root.get_window()
	if win:
		win.size = Vector2i(1920, 1080)
	
	var scene: PackedScene = load("res://Town.tscn") as PackedScene
	if scene == null:
		print("U257: FAILED to load Town.tscn")
		quit()
		return
	
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	print("U257: Town.tscn loaded, waiting for render...")
	
	for i in range(30):
		await process_frame
	
	var timer := create_timer(3.0)
	await timer.timeout
	
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img:
		img.save_png("res://renders/u257_tier_row.png")
		print("U257: SCREENSHOT SAVED (%dx%d)" % [img.get_width(), img.get_height()])
	else:
		print("U257: SCREENSHOT FAILED - no image")
	
	quit()
