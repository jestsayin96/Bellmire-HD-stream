class_name MeshMerge
extends RefCounted

## Frame rate (19 Dec, round two): a kit building is hundreds of little meshes, and the town had 43,000 of
## them, each drawn again for every pane and every shadow split. A building's still pieces are welded into
## one mesh with a surface per material. The originals stay in the tree, hidden, for the code that reads
## them by name; identical buildings share one welded mesh.

static var _read_cache := {}   # [mesh, surface] -> arrays: kit pieces repeat, and a read comes back from the GPU
static var _cache := {}      # signature -> [[ArrayMesh, shadow setting]]
static var _queue: Array = []
static var _waiting := {}    # signature -> [[root, pieces]] that get it when it is ready
static var _task := -1
static var _busy := ""
static var _result: Array = []
## characters: clothing, skin and hair share one skeleton, so their pieces become one mesh with a surface
## per material. The pieces stay, on no camera layer, for the dressing code; a change of gear re-welds.
static var _bodies: Array = []     # [weakref of skeleton, signature last seen]
static var _at := 0
static var stats := {"roots": 0, "pieces": 0, "welded": 0, "built": 0}

## `moving` = nodes something animates or turns: they and their children are left alone
static func weld(root: Node3D, moving: Array = []) -> void:
	if root == null or root.has_meta("welded") or not root.is_visible_in_tree():
		return
	var parts: Array = []
	_collect(root, root, moving, parts)
	if parts.size() < 3:
		return
	root.set_meta("welded", true)
	var inv := root.global_transform.affine_inverse()
	var groups := {}         # [material id, shadow] -> {mat, shadow, list: [[mesh, surface, xform]]}
	var sig := PackedStringArray()
	for mi: MeshInstance3D in parts:
		var rel: Transform3D = inv * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(s)
			var key := "%d:%d" % [0 if mat == null else mat.get_instance_id(), mi.cast_shadow]
			if not groups.has(key):
				groups[key] = {"mat": mat, "shadow": mi.cast_shadow, "list": []}
			groups[key]["list"].append([mi.mesh, s, rel])
			sig.append("%s|%d|%d|%s" % [key, mi.mesh.get_instance_id(), s, str(rel.origin.snappedf(0.01)) + str(rel.basis.x.snappedf(0.01)) + str(rel.basis.z.snappedf(0.01))])
	var h := "\n".join(sig).md5_text()
	stats["roots"] += 1
	stats["pieces"] += parts.size()
	if _cache.has(h):
		_attach(root, parts, _cache[h])
	elif _waiting.has(h):
		_waiting[h].append([root, parts])
	else:
		# the arrays are read here; the welding and the LODs are done off the main thread
		var jobs: Array = []
		for key in groups:
			var g: Dictionary = groups[key]
			for e in g["list"]:
				e.append(_read(e[0], e[1]))
			jobs.append(g)
		_waiting[h] = [[root, parts]]
		_queue.append([h, jobs])

static func _read(mesh: ArrayMesh, surface: int) -> Array:
	var k := [mesh, surface]
	if not _read_cache.has(k):
		_read_cache[k] = mesh.surface_get_arrays(surface)
	return (_read_cache[k] as Array).duplicate()

## one weld at a time on a worker thread; call every frame
static func tick() -> void:
	_tick_bodies()
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		var made: Array = []
		for r in _result:
			made.append([(r[0] as ImporterMesh).get_mesh(), r[1]])
		_cache[_busy] = made
		stats["built"] += 1
		for w in _waiting.get(_busy, []):
			if not is_instance_valid(w[0]):
				continue
			if w[1] is Skin:
				_attach_body(w[0], made, w[1], w[2])
			else:
				_attach(w[0], w[1], made)
		_waiting.erase(_busy)
	if _queue.is_empty():
		if _read_cache.size() > 2000:
			_read_cache.clear()
		return
	var j: Array = _queue.pop_front()
	_busy = j[0]
	_result = []
	_task = WorkerThreadPool.add_task(_work.bind(j[1], _result))

static func pending() -> int:
	return _queue.size() + (1 if _task >= 0 else 0)

static func _work(jobs: Array, out: Array) -> void:
	for shadow in [GeometryInstance3D.SHADOW_CASTING_SETTING_ON, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY]:
		var im := ImporterMesh.new()
		for g: Dictionary in jobs:
			if g["shadow"] != shadow:
				continue
			var arr := _join(g["list"])
			if arr.is_empty() or not _sound(arr):
				out.clear()
				push_warning("[WELD] a surface would not join; left as it was")
				return
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, g["mat"])
		if im.get_surface_count() == 0:
			continue
		im.generate_lods(60.0, 25.0, [])
		out.append([im, shadow])

static func watch(skel: Skeleton3D) -> void:
	if OS.get_environment("JESTS_NO_WELD") == "":
		_bodies.append([weakref(skel), "", 0])

static func _tick_bodies() -> void:
	for n in mini(3, _bodies.size()):
		_at = (_at + 1) % _bodies.size()
		var e: Array = _bodies[_at]
		var sk = (e[0] as WeakRef).get_ref()
		if sk == null:
			_bodies.remove_at(_at)
			return
		if not (sk as Skeleton3D).is_inside_tree() or not (sk as Skeleton3D).is_visible_in_tree():
			continue
		e[2] += 1
		if e[2] < 2:
			continue          # let whoever built it finish dressing it
		weld_body(sk, e)

static func _pieces(sk: Skeleton3D) -> Array:
	var out: Array = []
	for c in sk.get_children():
		if not (c is MeshInstance3D) or c.has_meta("welded_out"):
			continue
		var mi := c as MeshInstance3D
		if not mi.visible or mi.skin == null or not (mi.mesh is ArrayMesh) or mi.transparency != 0.0 \
				or not mi.transform.is_equal_approx(Transform3D.IDENTITY) or (mi.mesh as ArrayMesh).get_blend_shape_count() > 0:
			continue
		var ok := true
		for i in mi.mesh.get_surface_count():
			var fmt := (mi.mesh as ArrayMesh).surface_get_format(i)
			var m := mi.get_active_material(i) as BaseMaterial3D
			if (mi.mesh as ArrayMesh).surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES or not (fmt & Mesh.ARRAY_FORMAT_BONES) \
					or (fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) or (m != null and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
				ok = false
		if ok:
			out.append(mi)
	return out

static func weld_body(sk: Skeleton3D, e: Array) -> void:
	var parts := _pieces(sk)
	var sig := PackedStringArray()
	for mi: MeshInstance3D in parts:
		sig.append("%d|%d" % [mi.mesh.get_instance_id(), mi.skin.get_instance_id()])
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			sig.append(str(0 if m == null else m.get_instance_id()))
	var h := "b" + ",".join(sig).md5_text()
	if h == String(e[1]):
		return
	e[1] = h
	if parts.size() < 2:
		_clear_body(sk)
		return
	# one skin over all the pieces: a bind for each (bone, pose) any of them uses
	var skin := Skin.new()
	var binds := {}
	var groups := {}
	for mi: MeshInstance3D in parts:
		var remap := PackedInt32Array()
		for i in mi.skin.get_bind_count():
			var bone := String(mi.skin.get_bind_name(i))
			if bone == "":
				bone = sk.get_bone_name(mi.skin.get_bind_bone(i))
			var pose := mi.skin.get_bind_pose(i)
			var k := bone + str(pose.origin.snappedf(0.0005)) + str(pose.basis.x.snappedf(0.001)) + str(pose.basis.y.snappedf(0.001))
			if not binds.has(k):
				binds[k] = skin.get_bind_count()
				skin.add_named_bind(bone, pose)
			remap.append(binds[k])
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			var key := "%d:%d" % [0 if mat == null else mat.get_instance_id(), mi.cast_shadow]
			if not groups.has(key):
				groups[key] = {"mat": mat, "shadow": mi.cast_shadow, "list": []}
			groups[key]["list"].append([mi.mesh, i, Transform3D.IDENTITY, _read(mi.mesh, i), remap])
	h += "|" + str(skin.get_bind_count())
	if _cache.has(h):
		_attach_body(sk, _cache[h], skin, parts)
		return
	if not _waiting.has(h):
		_waiting[h] = []
		_queue.append([h, groups.values()])
	_waiting[h].append([sk, skin, parts])

static func _clear_body(sk: Skeleton3D) -> void:
	for c in sk.get_children():
		if c.has_meta("welded_out"):
			sk.remove_child(c)
			c.queue_free()
		elif c is MeshInstance3D and c.has_meta("weld_hidden"):
			(c as MeshInstance3D).layers = int(c.get_meta("weld_hidden"))
			c.remove_meta("weld_hidden")

static func _sound(arr: Array) -> bool:
	var n: int = arr[Mesh.ARRAY_VERTEX].size()
	for pair in [[Mesh.ARRAY_NORMAL, 1], [Mesh.ARRAY_TANGENT, 4], [Mesh.ARRAY_TEX_UV, 1], [Mesh.ARRAY_TEX_UV2, 1], [Mesh.ARRAY_COLOR, 1]]:
		if arr[pair[0]] != null and arr[pair[0]].size() != n * pair[1]:
			return false
	return arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_BONES].size() == arr[Mesh.ARRAY_WEIGHTS].size()

static func _attach_body(sk: Skeleton3D, made: Array, skin: Skin, parts: Array) -> void:
	_clear_body(sk)
	if made.is_empty():
		return
	var layers := 1
	for mi in parts:
		if is_instance_valid(mi):
			layers = (mi as MeshInstance3D).layers
	for m in made:
		var out := MeshInstance3D.new()
		out.name = "Welded"
		out.mesh = m[0]
		out.cast_shadow = m[1]
		out.skin = skin
		out.layers = layers
		out.set_meta("welded_out", true)
		sk.add_child(out)
		out.skeleton = NodePath("..")
	for mi in parts:
		if is_instance_valid(mi):
			mi.set_meta("weld_hidden", (mi as MeshInstance3D).layers)
			(mi as MeshInstance3D).layers = 0

static var _grime_mat: ShaderMaterial
static func _grime() -> ShaderMaterial:
	if _grime_mat == null:
		_grime_mat = ShaderMaterial.new()
		_grime_mat.shader = load("res://assets/shaders/grime.gdshader")
	return _grime_mat

static var _leaf_mats := {}     # leaf material -> the same leaves in the wind
static func _in_wind(m: Material) -> Material:
	var b := m as BaseMaterial3D
	if b == null or not b.resource_name.begins_with("Leaves") or b.albedo_texture == null:
		return m
	if not _leaf_mats.has(m):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/foliage.gdshader")
		sm.set_shader_parameter("tex", b.albedo_texture)
		sm.set_shader_parameter("tint", b.albedo_color)
		sm.set_shader_parameter("cut", b.alpha_scissor_threshold if b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.4)
		_leaf_mats[m] = sm
	return _leaf_mats[m]

static func _attach(root: Node3D, parts: Array, made: Array) -> void:
	if made.is_empty():
		return
	for m in made:
		var out := MeshInstance3D.new()
		out.name = "Welded"
		out.mesh = m[0]
		out.cast_shadow = m[1]
		root.add_child(out)
		out.set_meta("welded_out", true)
		out.material_overlay = _grime()
		stats["welded"] += 1
	for mi in parts:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).visible = false

static func _collect(n: Node, root: Node, moving: Array, out: Array) -> void:
	if n != root:
		if moving.has(n) or n.get_script() != null or n is Skeleton3D or n is AnimationPlayer or (n is Node3D and not (n as Node3D).visible):
			return
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var ok := mi.mesh != null and mi.skin == null and mi.material_overlay == null and mi.transparency == 0.0 \
				and mi.visibility_range_end == 0.0 and mi.visibility_range_begin == 0.0 and not mi.has_meta("welded_out") \
				and mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() == 0
		if ok:
			for s in mi.mesh.get_surface_count():
				if (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
					ok = false
		# a piece with something hung on it stays itself: hiding it would hide the rest too
		for c in mi.get_children():
			if c is VisualInstance3D:
				ok = false
		if ok:
			out.append(mi)
	for c in n.get_children():
		_collect(c, root, moving, out)

static func _uv_or_zero(src, n: int) -> PackedVector2Array:
	if src != null and src.size() == n:
		return src
	var out := PackedVector2Array()
	out.resize(n)
	return out

## the surfaces of one material, end to end
static func _join(list: Array) -> Array:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tans := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var use := {}
	for e in list:
		var a: Array = e[3]
		for slot in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
			if a[slot] != null and a[slot].size() > 0:
				use[slot] = true
	for e in list:
		var a: Array = e[3]
		var x: Transform3D = e[2]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n := v.size()
		var base := verts.size()
		verts.append_array(x * v)
		var turn := x.basis.inverse().transposed()
		if use.has(Mesh.ARRAY_NORMAL):
			var src = a[Mesh.ARRAY_NORMAL]
			if src == null or src.size() != n:
				src = PackedVector3Array()
				src.resize(n)
				src.fill(Vector3.UP)
			var tn: PackedVector3Array = Transform3D(turn, Vector3.ZERO) * (src as PackedVector3Array)
			if not x.basis.get_scale().abs().is_equal_approx(Vector3.ONE):
				for i in tn.size():
					tn[i] = tn[i].normalized()
			norms.append_array(tn)
		if use.has(Mesh.ARRAY_TANGENT):
			var src = a[Mesh.ARRAY_TANGENT]
			var flip := -1.0 if x.basis.determinant() < 0.0 else 1.0
			for i in n:
				var t := Vector3(1, 0, 0)
				var w := 1.0
				if src != null and src.size() == n * 4:
					t = Vector3(src[i * 4], src[i * 4 + 1], src[i * 4 + 2])
					w = src[i * 4 + 3]
				t = (x.basis * t).normalized()
				tans.append(t.x)
				tans.append(t.y)
				tans.append(t.z)
				tans.append(w * flip)
		# (not through a list of the two arrays: packed arrays are copied, and the joined UVs were lost)
		if use.has(Mesh.ARRAY_TEX_UV):
			uvs.append_array(_uv_or_zero(a[Mesh.ARRAY_TEX_UV], n))
		if use.has(Mesh.ARRAY_TEX_UV2):
			uv2s.append_array(_uv_or_zero(a[Mesh.ARRAY_TEX_UV2], n))
		if use.has(Mesh.ARRAY_COLOR):
			var src = a[Mesh.ARRAY_COLOR]
			if src == null or src.size() != n:
				src = PackedColorArray()
				src.resize(n)
				src.fill(Color.WHITE)
			cols.append_array(src)
		if e.size() > 4:      # a skinned piece: its bone numbers become the joined skin's
			var remap: PackedInt32Array = e[4]
			var src: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var at_b := bones.size()
			bones.resize(at_b + src.size())
			for i in src.size():
				bones[at_b + i] = remap[src[i]] if src[i] < remap.size() else 0
			weights.append_array(a[Mesh.ARRAY_WEIGHTS])
		var ind = a[Mesh.ARRAY_INDEX]
		if ind == null or ind.size() == 0:
			ind = PackedInt32Array(range(n))
		var mirrored := x.basis.determinant() < 0.0
		var at := idx.size()
		idx.resize(at + ind.size())
		for i in range(0, ind.size() - 2, 3):
			idx[at + i] = base + ind[i]
			idx[at + i + 1] = base + ind[i + 2 if mirrored else i + 1]
			idx[at + i + 2] = base + ind[i + 1 if mirrored else i + 2]
	if verts.is_empty():
		return []
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	if use.has(Mesh.ARRAY_NORMAL):
		out[Mesh.ARRAY_NORMAL] = norms
	if use.has(Mesh.ARRAY_TANGENT):
		out[Mesh.ARRAY_TANGENT] = tans
	if use.has(Mesh.ARRAY_TEX_UV):
		out[Mesh.ARRAY_TEX_UV] = uvs
	if use.has(Mesh.ARRAY_TEX_UV2):
		out[Mesh.ARRAY_TEX_UV2] = uv2s
	if use.has(Mesh.ARRAY_COLOR):
		out[Mesh.ARRAY_COLOR] = cols
	out[Mesh.ARRAY_INDEX] = idx
	if not bones.is_empty():
		out[Mesh.ARRAY_BONES] = bones
		out[Mesh.ARRAY_WEIGHTS] = weights
	return out

## ---- repeated props (trees, bushes, fences, barrels): one MultiMesh per mesh per 40 m square. The
## originals stay, on no camera layer; unbatch() gives them back before the town changes what stands.
const CELL := 40.0
static var _batches: Array = []        # [[MultiMeshInstance3D, [originals]]]
static var _mesh_with := {}            # [mesh, materials] -> a copy wearing those materials

static func unbatch() -> void:
	for b in _batches:
		if is_instance_valid(b[0]):
			(b[0] as Node).queue_free()
		for mi in b[1]:
			if is_instance_valid(mi) and mi.has_meta("batched"):
				(mi as MeshInstance3D).layers = int(mi.get_meta("batched"))
				mi.remove_meta("batched")
	_batches.clear()

static func batch(town: Node3D, moving: Array = []) -> int:
	unbatch()
	var groups := {}
	for n: Node in town.find_children("*", "Node3D", true, false):
		var path := n.scene_file_path
		if not (path.ends_with(".gltf") or path.ends_with(".glb")) or path.begins_with("res://assets/buildings/") \
				or path.begins_with("res://assets/characters/") or path.begins_with("res://assets/local_only/"):
			continue
		var root := n as Node3D
		if not root.is_visible_in_tree() or root.get_script() != null or moving.has(root) or moving.has(root.get_parent()):
			continue
		var parts: Array = []
		_collect(root, root, moving, parts)
		var all := root.find_children("*", "MeshInstance3D", true, false)
		if root is MeshInstance3D:
			all.append(root)
		if parts.size() != all.size():
			continue        # something in it moves, fades or is skinned: the whole prop stays as it is
		var at := root.global_position
		var parent: Node = root.get_parent()
		for mi: MeshInstance3D in parts:
			var mats: Array = []
			for i in mi.mesh.get_surface_count():
				mats.append(_in_wind(mi.get_active_material(i)))
			var k := [parent, mi.mesh, mats, mi.cast_shadow, floori(at.x / CELL), floori(at.z / CELL)]
			if not groups.has(k):
				groups[k] = []
			groups[k].append(mi)
	var made := 0
	for k in groups:
		var list: Array = groups[k]
		if list.is_empty():
			continue
		var mesh: Mesh = k[1]
		var mats: Array = k[2]
		var own := false
		for i in mats.size():
			if mats[i] != mesh.surface_get_material(i):
				own = true
		if own:
			var mk := [mesh, mats]
			if not _mesh_with.has(mk):
				var copy := mesh.duplicate() as Mesh
				for i in mats.size():
					copy.surface_set_material(i, mats[i])
				_mesh_with[mk] = copy
			mesh = _mesh_with[mk]
		var parent: Node = k[0]
		var base: Transform3D = (parent as Node3D).global_transform if parent is Node3D else Transform3D.IDENTITY
		var inv := base.affine_inverse()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, inv * (list[i] as MeshInstance3D).global_transform)
		var out := MultiMeshInstance3D.new()
		out.name = "Batched"
		out.multimesh = mm
		out.cast_shadow = k[3]
		out.layers = (list[0] as MeshInstance3D).layers
		out.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		parent.add_child(out)
		for mi: MeshInstance3D in list:
			mi.set_meta("batched", mi.layers)
			mi.layers = 0
		_batches.append([out, list])
		made += 1
	return made
