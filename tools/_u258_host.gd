extends Node
## U258: windowed tier-row visual confirm. Instantiates Town.tscn at runtime so autoloads (Lore etc.) exist.
func _ready() -> void:
	var inst: Node = (load("res://Town.tscn") as PackedScene).instantiate()
	add_child(inst)
	print("U258: Town loaded")
	for i in range(240):
		await get_tree().process_frame
	await get_tree().create_timer(4.0).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://renders/u258_tier_row.png")
	print("U258: SAVED %dx%d" % [img.get_width(), img.get_height()])
	get_tree().quit()
