extends RefCounted
## Mr E 19 Dec: the pack stall's "roof" is a cloth that sags in a U, and every one read as upside down. The sag is
## cut out of the model and a peaked, striped awning with a scalloped edge is put on the same four posts.

static var _trimmed := {}     # model mesh -> the same without its sagging canopy
static var _roofs := {}       # colour -> the awning mesh
const CREAM := Color(0.93, 0.86, 0.68)
const COLOURS := [Color(0.72, 0.16, 0.10), Color(0.86, 0.45, 0.10), Color(0.22, 0.42, 0.20), Color(0.55, 0.20, 0.35)]
const EXCHANGE := Color(0.12, 0.25, 0.62)

static func fit(stall: Node3D, colour: Color) -> void:
	for mi: MeshInstance3D in stall.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is ArrayMesh and not mi.has_meta("roofed"):
			mi.set_meta("roofed", true)
			mi.mesh = _cut(mi.mesh as ArrayMesh)
	var roof := MeshInstance3D.new()
	roof.name = "Awning"
	roof.mesh = _awning(colour)
	stall.add_child(roof)

## the awning's colour can be changed afterwards (the Exchange reads blue)
static func recolour(stall: Node3D, colour: Color) -> void:
	var roof := stall.get_node_or_null("Awning") as MeshInstance3D
	if roof != null:
		roof.mesh = _awning(colour)

## the canopy is the cloth over the middle, above head height; the flags on the side posts stay
static func _cut(mesh: ArrayMesh) -> ArrayMesh:
	if _trimmed.has(mesh):
		return _trimmed[mesh]
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s)
		var arr := mesh.surface_get_arrays(s)
		if mat != null and mat.resource_name == "MI_Banner":
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				var c := (v[idx[i]] + v[idx[i + 1]] + v[idx[i + 2]]) / 3.0
				if c.y < 1.75 or absf(c.x) > 0.80:
					keep.append_array(PackedInt32Array([idx[i], idx[i + 1], idx[i + 2]]))
			if keep.is_empty():
				continue
			arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	_trimmed[mesh] = out
	return out

static func _awning(colour: Color) -> ArrayMesh:
	if _roofs.has(colour):
		return _roofs[colour]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := 1.06
	var half_d := 0.70
	var eave := 2.50
	var ridge := 3.02
	var stripes := 9
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		var n := (c - a).cross(b - a).normalized()
		for p in [a, b, c]:
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(p)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		tri.call(a, b, c, col)
		tri.call(a, c, d, col)
	for i in stripes:
		var x0 := -half_w + 2.0 * half_w * i / stripes
		var x1 := -half_w + 2.0 * half_w * (i + 1) / stripes
		var col: Color = colour if i % 2 == 0 else CREAM
		for side: float in [1.0, -1.0]:
			var top0 := Vector3(x0, ridge, 0.0)
			var top1 := Vector3(x1, ridge, 0.0)
			var low0 := Vector3(x0, eave, side * half_d)
			var low1 := Vector3(x1, eave, side * half_d)
			if side > 0.0:
				quad.call(top0, top1, low1, low0, col)
			else:
				quad.call(top1, top0, low0, low1, col)
			# the scalloped edge hanging from the eave
			var mid := (low0 + low1) * 0.5 + Vector3(0, -0.20, 0)
			var a := low0 + Vector3(0, -0.09, 0)
			var b := low1 + Vector3(0, -0.09, 0)
			if side > 0.0:
				quad.call(low0, low1, b, a, col)
				tri.call(a, b, mid, col)
			else:
				quad.call(low1, low0, a, b, col)
				tri.call(b, a, mid, col)
	# the two gable ends
	for end: float in [-half_w, half_w]:
		var a := Vector3(end, ridge, 0.0)
		var b := Vector3(end, eave, half_d)
		var c := Vector3(end, eave, -half_d)
		if end > 0.0:
			tri.call(a, b, c, colour.darkened(0.15))
		else:
			tri.call(a, c, b, colour.darkened(0.15))
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.92
	mesh.surface_set_material(0, m)
	_roofs[colour] = mesh
	return mesh
