## scripts/qa/draw_call_attribution.gd — SV-174 scene-tree walker
##
## Walks the live scene tree every INTERVAL seconds and ranks visible
## VisualInstance3D nodes two ways:
##   (1) by the first ancestor with a non-empty scene_file_path
##       ("who instanced this?")
##   (2) by concrete subclass (MeshInstance3D vs MultiMeshInstance3D
##       vs Light3D vs Decal, etc.)
##
## Purpose: attribute the ~4000 draw calls TL-160 measured to the
## scene(s) and node types that dominate, so SV can decide whether a
## targeted MultiMesh/mesh-merge pass on townsfolk, buildings, panes,
## or something else is the next FPS lever.
##
## Headless-safe. Read-only (no node mutation, no queries that spawn
## resources). Prints every INTERVAL seconds to stdout. Low cost: one
## full tree walk per 10 sec on ~ several thousand nodes = <1 ms.
##
## Enable: add to project.godot [autoload] as
##   DrawAttr="*res://scripts/qa/draw_call_attribution.gd"
## Disable by removing the autoload line (keep the file as a reusable
## tool, same pattern as proc_timer.gd).
##
## Headless usage:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . Town.tscn
##   Capture stdout for ~40 sec. Grep for "DRAW_ATTR" lines.
extends Node

const INTERVAL := 10.0
const TOP_SCENES := 15
const INITIAL_DELAY := 6.0  # Let scene finish spawning before first report

var _t := -INITIAL_DELAY

func _process(delta: float) -> void:
	_t += delta
	if _t < INTERVAL:
		return
	_t = 0.0
	_report()

func _report() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var root := tree.get_root()
	if root == null:
		return
	var by_scene := {}
	var by_type := {}
	var hidden_by_scene := {}
	_walk(root, by_scene, by_type, hidden_by_scene)

	var visible_total := 0
	for k in by_scene:
		visible_total += int(by_scene[k])
	var hidden_total := 0
	for k in hidden_by_scene:
		hidden_total += int(hidden_by_scene[k])

	# Rank scenes by visible count desc
	var scene_items: Array = []
	for k in by_scene:
		scene_items.append([k, int(by_scene[k]), int(hidden_by_scene.get(k, 0))])
	scene_items.sort_custom(func(a, b): return int(a[1]) > int(b[1]))

	# Rank types by visible count desc
	var type_items: Array = []
	for k in by_type:
		type_items.append([k, int(by_type[k])])
	type_items.sort_custom(func(a, b): return int(a[1]) > int(b[1]))

	print("DRAW_ATTR ---- report ----")
	print("DRAW_ATTR visible=", visible_total, " hidden=", hidden_total,
		" total=", (visible_total + hidden_total))
	print("DRAW_ATTR --- by scene owner (top ", TOP_SCENES, " of ", scene_items.size(), ") ---")
	var shown: int = min(TOP_SCENES, scene_items.size())
	for i in range(shown):
		var row: Array = scene_items[i]
		var pct: float = 0.0
		if visible_total > 0:
			pct = 100.0 * float(int(row[1])) / float(visible_total)
		print("DRAW_ATTR SCENE %2d. %-40s vis=%5d hid=%5d (%.1f%%)" % [
			i + 1, String(row[0]), int(row[1]), int(row[2]), pct
		])
	if scene_items.size() > shown:
		var rest_vis: int = 0
		var rest_hid: int = 0
		for i in range(shown, scene_items.size()):
			var r2: Array = scene_items[i]
			rest_vis += int(r2[1])
			rest_hid += int(r2[2])
		print("DRAW_ATTR SCENE  . <rest %d scenes>                       vis=%5d hid=%5d" % [
			scene_items.size() - shown, rest_vis, rest_hid
		])
	print("DRAW_ATTR --- by type ---")
	for t in type_items:
		var trow: Array = t
		var pct: float = 0.0
		if visible_total > 0:
			pct = 100.0 * float(int(trow[1])) / float(visible_total)
		print("DRAW_ATTR TYPE  %-30s = %5d (%.1f%%)" % [
			String(trow[0]), int(trow[1]), pct
		])
	print("DRAW_ATTR ---- end ----")

func _walk(node: Node, by_scene: Dictionary, by_type: Dictionary,
		hidden_by_scene: Dictionary) -> void:
	if node is VisualInstance3D:
		var v := node as VisualInstance3D
		var owner_name := _scene_owner_name(node)
		# layers==0 means culled from all cameras -> treat as hidden
		var drawn := v.visible and v.layers != 0 and _ancestors_visible(v)
		if drawn:
			by_scene[owner_name] = int(by_scene.get(owner_name, 0)) + 1
			var cls := v.get_class()
			by_type[cls] = int(by_type.get(cls, 0)) + 1
		else:
			hidden_by_scene[owner_name] = int(hidden_by_scene.get(owner_name, 0)) + 1
	for child in node.get_children():
		_walk(child, by_scene, by_type, hidden_by_scene)

func _ancestors_visible(n: Node3D) -> bool:
	# A Node3D is actually drawn only if every ancestor Node3D is visible.
	var p: Node = n.get_parent()
	while p != null:
		if p is Node3D:
			if not (p as Node3D).visible:
				return false
		p = p.get_parent()
	return true

func _scene_owner_name(n: Node) -> String:
	var p: Node = n
	while p != null:
		var sfp: String = p.scene_file_path
		if sfp != "":
			return sfp.get_file()
		p = p.get_parent()
	return "<root>"
