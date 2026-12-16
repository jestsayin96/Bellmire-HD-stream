extends Node
## Audit harness, inside a normal launch (town.gd adds it when JESTS_CAP names a folder). It runs each
## *.gd file dropped there (`func run(h)`), in name order, then renames it .done. h gives the town, the
## camera and screenshots into renders/audit/.
var town: Node3D
var dir := ""
var out := "res://renders/audit/"

func _ready() -> void:
	town = get_parent() as Node3D
	dir = OS.get_environment("JESTS_CAP")
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	_loop()

func rig() -> RtsCamera:
	for c in town.get_children():
		if c is RtsCamera:
			return c
	return null

func wait(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		await get_tree().process_frame

## aim the game's own camera: director off, no roof lifting
func look(pos: Vector3, dist := 16.0, yaw_deg := 35.0, pitch_deg := -35.0) -> void:
	var r := rig()
	if r.director != null:
		r.director.on = false
	r.quiet = true
	r.pull_in = false
	r.set("_following", false)
	r.focus = pos
	r.dist = dist
	r.yaw = deg_to_rad(yaw_deg)
	r.pitch = deg_to_rad(pitch_deg)

## full screen on the eye's camera: spotlight panes folded, HUD off (labels in the world stay)
func solo(on := true) -> void:
	var sp = rig().spotlight
	if sp != null:
		sp.suspend(on)
	for n in town.find_children("*", "CanvasLayer", true, false):
		if n != sp:
			(n as CanvasLayer).visible = not on

func shot(name: String, settle := 0.7) -> void:
	await wait(settle)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")
	print("[CAP] ", name)

func _loop() -> void:
	await wait(1.0)
	get_tree().root.size = Vector2i(1600, 900)
	print("[CAP] ready")
	while true:
		await wait(0.3)
		var files := Array(DirAccess.get_files_at(dir)).filter(func(f): return String(f).ends_with(".gd"))
		files.sort()
		for f in files:
			var path := dir.path_join(f)
			var s := GDScript.new()
			s.source_code = FileAccess.get_file_as_string(path)
			if s.reload() == OK:
				var o: Object = s.new()
				print("[CAP] run ", f)
				await o.call("run", self)
				print("[CAP] done ", f)
			else:
				print("[CAP] PARSE FAIL ", f)
			DirAccess.rename_absolute(path, path + ".done")
