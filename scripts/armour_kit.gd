class_name ArmourKit
extends RefCounted

## Round two, phase B: pieces made here rather than painted on. A pleated, split skirt that is skinned to
## the legs (the old robe was a rigid cone), a short tabard the same way, and shoulder and knee plates made
## of overlapping curved lames (the old ones were balls).

static var _cache := {}

## ---- skinned cloth -------------------------------------------------------
## rings from the waist down to `hem` (metres above the ground), split up the front from `slit` of the way
static func skirt(sk: Skeleton3D, hem: float, flare: float, slit: float, col: Color, trim: Color, pleat := 0.07, bands := 2, give := 0.0) -> MeshInstance3D:
	var names := ["pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r"]
	var rest: Array = []
	var skin := Skin.new()
	for n: String in names:
		var x := sk.get_bone_global_rest(sk.find_bone(n))
		rest.append(x)
		skin.add_named_bind(n, x.affine_inverse())
	var hips: Vector3 = rest[0].origin
	var knee: float = rest[3].origin.y
	var top := hips.y + 0.10
	var segs := 32
	var rows := 24
	var key := "skirt %.3f %.3f %.2f %.2f %.3f %.2f %s %s %d" % [top, hem, flare, slit, knee, pleat, col.to_html(), trim.to_html(), bands] + " %.3f" % give
	if not _cache.has(key):
		var mesh := ArrayMesh.new()
		# two surfaces: the cloth, and the band along the hem
		for part in 2:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var first := 0 if part == 0 else rows - bands
			var last := rows - bands if part == 0 else rows
			var pts := {}
			for r in range(first, last + 1):
				var t := float(r) / rows
				var y := lerpf(top, hem, t)
				for c in segs + 1:
					# the seam (c = 0 and c = segs) is at the front, +z
					var a := TAU * c / segs
					var gap := 0.0
					if t > slit:
						gap = (t - slit) / (1.0 - slit) * 0.11 * (1.0 if c < segs / 2 else -1.0) * pow(absf(cos(a * 0.5)), 6.0)
					var wob := 1.0 + pleat * sin(a * 11.0) * t
					var rx := lerpf(0.212, flare, pow(t, 0.7)) * wob
					var rz := lerpf(0.192, flare * 0.89, pow(t, 0.7)) * wob
					var nip := maxf(0.0, 1.0 - t * 5.0)        # taken in at the waist, no shelf under the belt
					rx -= 0.038 * nip
					rz -= 0.034 * nip
					rx += give
					rz += give
					var p := Vector3(sin(a + gap) * rx, y, hips.z + 0.01 + cos(a + gap) * rz)
					pts[Vector2i(c, r)] = p
			for r in range(first, last):
				for c in segs:
					var quad := [Vector2i(c, r), Vector2i(c + 1, r), Vector2i(c, r + 1), Vector2i(c + 1, r), Vector2i(c + 1, r + 1), Vector2i(c, r + 1)]
					for q: Vector2i in quad:
						var p: Vector3 = pts[q]
						var t := float(q.y) / rows
						var leg := clampf((t - 0.06) * 1.5, 0.0, 0.92)
						var left := smoothstep(-0.06, 0.06, p.x)      # left is +x
						var low := clampf((knee + 0.08 - p.y) / 0.14, 0.0, 0.97)
						var side := 1 if p.x >= 0.0 else 2
						var other := 3 - side
						var main := left if side == 1 else 1.0 - left
						st.set_bones(PackedInt32Array([0, side, other, side + 2]))
						st.set_weights(PackedFloat32Array([1.0 - leg, leg * main * (1.0 - low), leg * (1.0 - main), leg * main * low]))
						st.set_uv(Vector2(float(q.x) / segs * 4.0, t * 3.0))
						var out := Vector3(p.x, 0.12, p.z - hips.z).normalized()
						st.set_normal(out)
						st.add_vertex(p if part == 0 else p + Vector3(out.x, 0, out.z) * 0.004)
			st.generate_tangents()
			st.commit(mesh)
			mesh.surface_set_material(part, _fabric(col if part == 0 else trim, part == 1))
		_cache[key] = [mesh, skin]
	var mi := MeshInstance3D.new()
	mi.mesh = _cache[key][0]
	mi.skin = _cache[key][1]
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.custom_aabb = AABB(Vector3(-0.8, -0.1, -0.8), Vector3(1.6, 1.6, 1.6))
	return mi

## a standing collar round the back and sides of the neck, open at the front
static func collar(at: Node3D, height: float, cloth: Material, edge: Material) -> void:
	for part in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y0 := 0.0 if part == 0 else height - 0.016
		var y1 := height - 0.016 if part == 0 else height
		for i in 20:
			var p: Array = []
			for k in [i, i + 1]:
				var a := lerpf(0.75, TAU - 0.75, k / 20.0)      # 0 is the front
				var back := 0.55 + 0.45 * (1.0 - cos(a)) * 0.5      # taller behind the head
				for y: float in [y0, y1]:
					var r := 0.092 + y * 0.42
					p.append(Vector3(sin(a) * r, y * back, cos(a) * r - 0.012))
			for j in [0, 1, 3, 0, 3, 2]:
				st.add_vertex(p[j])
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = cloth if part == 0 else edge
		at.add_child(mi)

static func _fabric(col: Color, metal: bool) -> StandardMaterial3D:
	var k := "fab %s %s" % [col.to_html(), metal]
	if not _cache.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.45 if metal else 0.92
		m.metallic = 0.55 if metal else 0.0
		_cache[k] = m
	return _cache[k]

## ---- plates --------------------------------------------------------------
## a curved band of an ellipsoid, latitude from the top pole, longitude either side of +x; a rolled rim
## along its lower edge is the second surface
static func lame(r: Vector3, lat0: float, lat1: float, span: float, metal: Material, rim: Material) -> ArrayMesh:
	var key := "lame %s %.2f %.2f %.2f %d %d" % [str(r), lat0, lat1, span, metal.get_instance_id(), rim.get_instance_id()]
	if _cache.has(key):
		return _cache[key]
	var mesh := ArrayMesh.new()
	var at := func(lat: float, lon: float, grow: float) -> Vector3:
		return Vector3(sin(lat) * cos(lon) * r.x, cos(lat) * r.y, sin(lat) * sin(lon) * r.z) * grow
	var cols := 14
	for part in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := 5 if part == 0 else 1
		var from := lat0 if part == 0 else lat1 - 0.10
		var to := lat1
		var grow := 1.0 if part == 0 else 1.05
		for i in rows:
			for c in cols:
				var la := lerpf(from, to, float(i) / rows)
				var lb := lerpf(from, to, float(i + 1) / rows)
				var oa := lerpf(-span, span, float(c) / cols)
				var ob := lerpf(-span, span, float(c + 1) / cols)
				for q in [[la, oa], [lb, oa], [la, ob], [la, ob], [lb, oa], [lb, ob]]:
					var p: Vector3 = at.call(q[0], q[1], grow)
					st.set_normal(Vector3(p.x / (r.x * r.x), p.y / (r.y * r.y), p.z / (r.z * r.z)).normalized())
					st.set_uv(Vector2((q[1] as float) / TAU * 4.0, (q[0] as float) / PI * 3.0))
					st.add_vertex(p)
		st.generate_tangents()
		st.commit(mesh)
		mesh.surface_set_material(part, metal if part == 0 else rim)
	_cache[key] = mesh
	return mesh

## a shoulder: a cap and `lames` overlapping plates below it, as one mesh. `out` = +1 for the left arm, -1 for the right
static func pauldron(at: Node3D, out: float, size: float, lames: int, metal: Material, rim: Material) -> void:
	var key := "pauldron %d %.2f %d %d %d" % [int(out), size, lames, metal.get_instance_id(), rim.get_instance_id()]
	if not _cache.has(key):
		var turn := Basis(Vector3.BACK, -out * 0.45) * (Basis.IDENTITY if out > 0.0 else Basis(Vector3.UP, PI))
		var r := Vector3(0.105, 0.085, 0.108) * size
		var lists := [[], []]
		for i in lames:
			var lo := 0.0 if i == 0 else 0.55 + 0.34 * i
			var one := lame(r * (1.0 + 0.045 * i), lo if i == 0 else lo - 0.14, 1.05 + 0.34 * i, 1.9, metal, rim)
			var x := Transform3D(turn, Vector3(out * 0.006 * i, -0.006 * i, 0.0))
			for s in 2:
				lists[s].append([one, s, x, one.surface_get_arrays(s)])
		var mesh := ArrayMesh.new()
		for s in 2:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, MeshMerge._join(lists[s]))
			mesh.surface_set_material(s, metal if s == 0 else rim)
		_cache[key] = mesh
	var mi := MeshInstance3D.new()
	mi.mesh = _cache[key]
	at.add_child(mi)

static func kneecop(at: Node3D, size: float, metal: Material, rim: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = lame(Vector3(0.062, 0.070, 0.070) * size, 0.0, 1.45, PI, metal, rim)
	mi.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	at.add_child(mi)

## ---- torso pieces: rings lofted round the body, so they are smooth whatever is under them ------
## `rings` = [[height, half width, front depth, back depth, arm share]], waist upward
static func loft(sk: Skeleton3D, key: String, rings: Array, ridge: float, mat: Material, trim: Material, rim_top: bool, open_front := 0) -> MeshInstance3D:
	var names := ["spine_01", "spine_02", "spine_03", "upperarm_l", "upperarm_r"]
	var rest: Array = []
	var skin := Skin.new()
	for n: String in names:
		var x := sk.get_bone_global_rest(sk.find_bone(n))
		rest.append(x)
		skin.add_named_bind(n, x.affine_inverse())
	var z0: float = rest[2].origin.z
	var k := "loft %s %d %d" % [key, mat.get_instance_id(), trim.get_instance_id()]
	if not _cache.has(k):
		var mesh := ArrayMesh.new()
		var segs := 28
		var point := func(ring: Array, c: int, grow: float) -> Vector3:
			var a := TAU * c / segs                      # 0 = front
			var cz := cos(a)
			var depth: float = ring[2] if cz >= 0.0 else ring[3]
			var x: float = sin(a) * ring[1] * grow
			var z: float = signf(cz) * pow(absf(cz), 0.8) * depth * grow
			if cz > 0.0:
				z += ridge * pow(cz, 14.0)               # the raised middle of a breastplate
			return Vector3(x, ring[0], z0 + z)
		for part in 2:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var bands: Array = []
			if part == 0:
				for i in rings.size() - 1:
					bands.append([rings[i], rings[i + 1], 1.0])
			else:
				var ends: Array = [rings.size() - 1 if rim_top else 0]
				if rim_top:
					ends.append(0)
				for i: int in ends:
					var a: Array = rings[i]
					var b: Array = a.duplicate()
					b[0] = float(a[0]) + (0.022 if i == 0 else -0.022)
					bands.append([a, b, 1.035] if i == 0 else [b, a, 1.035])
			for bi in bands.size():
				var band: Array = bands[bi]
				for c in segs:
					# a cape parts down the front, wider toward its hem
					if open_front > 0 and (part == 1 or bi < rings.size() - 2) and (c < open_front - (bi if part == 0 else 0) or c >= segs - open_front + (bi if part == 0 else 0)):
						continue
					for q in [[0, c], [0, c + 1], [1, c], [0, c + 1], [1, c + 1], [1, c]]:
						var ring: Array = band[q[0]]
						var p: Vector3 = point.call(ring, q[1], band[2])
						var y := p.y
						var mid: float = rest[1].origin.y
						var up: float = rest[2].origin.y
						var w3 := smoothstep(mid, up, y)
						var w1 := 1.0 - smoothstep(float(rest[0].origin.y), mid, y)
						var w2 := maxf(0.0, 1.0 - w1 - w3)
						var arm: float = float(ring[4]) * smoothstep(0.10, 0.22, absf(p.x))
						var side := 3 if p.x >= 0.0 else 4
						st.set_bones(PackedInt32Array([0, 1, 2, side]))
						st.set_weights(PackedFloat32Array([w1 * (1.0 - arm), w2 * (1.0 - arm), w3 * (1.0 - arm), arm]))
						st.set_uv(Vector2(float(q[1]) / segs * 4.0, y * 4.0))
						st.set_normal(Vector3(p.x / maxf(0.01, ring[1] * ring[1]), 0.6 * float(ring[4]), (p.z - z0) / maxf(0.01, ring[2] * ring[2])).normalized())
						st.add_vertex(p)
			st.generate_tangents()
			st.commit(mesh)
			mesh.surface_set_material(part, mat if part == 0 else trim)
		_cache[k] = [mesh, skin]
	var mi := MeshInstance3D.new()
	mi.mesh = _cache[k][0]
	mi.skin = _cache[k][1]
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.custom_aabb = AABB(Vector3(-0.8, -0.1, -0.8), Vector3(1.6, 2.2, 1.6))
	return mi

## how far the clothed torso reaches at each height: [half width, front, back], from the meshes at rest
static var _girth := {}
static func girth(sk: Skeleton3D, meshes: Array, y: float, female: bool) -> Array:
	var key := "%s %.3f" % [female, y]
	if not _girth.has(key):
		var z0 := sk.get_bone_global_rest(sk.find_bone("spine_03")).origin.z
		var w := 0.10
		var f := 0.08
		var b := 0.08
		for mi: MeshInstance3D in meshes:
			if not String(mi.name).contains("Ranger_Body") or mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					if absf(v.y - y) > 0.04 or absf(v.x) > 0.22:
						continue
					w = maxf(w, absf(v.x))
					f = maxf(f, v.z - z0)
					b = maxf(b, z0 - v.z)
		_girth[key] = [w, f, b]
	return _girth[key]

## a smooth breast- and backplate
static func cuirass(sk: Skeleton3D, meshes: Array, female: bool, metal: Material, trim: Material) -> MeshInstance3D:
	var hips := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin.y
	var neck := sk.get_bone_global_rest(sk.find_bone("neck_01")).origin.y
	var rings: Array = []
	for i in 6:
		var t := i / 5.0
		var y := lerpf(hips + 0.13, neck - 0.07, t)
		var g := girth(sk, meshes, y, female)
		var narrow := 1.0 if i < 5 else 0.82
		rings.append([y, minf(float(g[0]), 0.19) * narrow + 0.014, float(g[1]) + 0.014, float(g[2]) + 0.012, 0.0])
	rings.append([neck - 0.01, 0.10, rings[5][2] * 0.66, rings[5][3] * 0.82, 0.0])
	return loft(sk, "cuirass %s" % female, rings, 0.016, metal, trim, true)

## a short shoulder cape for the robed callings
static func mantle(sk: Skeleton3D, cloth: Material, trim: Material, drop: float) -> MeshInstance3D:
	var neck := sk.get_bone_global_rest(sk.find_bone("neck_01")).origin.y
	var shoulder := sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin
	var rings := [
		[shoulder.y - drop - 0.05, shoulder.x + 0.17, 0.22, 0.28, 0.9],
		[shoulder.y + 0.015, shoulder.x + 0.12, 0.19, 0.26, 0.7],
		[shoulder.y + 0.09, 0.19, 0.14, 0.215, 0.2],
		[neck + 0.012, 0.09, 0.09, 0.125, 0.0]]
	return loft(sk, "mantle %.2f %.3f" % [drop, shoulder.y], rings, 0.0, cloth, trim, false, 4)
