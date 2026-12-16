# Toon Grass by Francisco Cidade | fcidade.itch.io. CC0, see LICENSE.txt.
class_name GrassMath
extends RefCounted
## Pure helpers behind ToonGrass: the blade mesh and the grid of blade roots. No nodes, so they are
## easy to test.

## Floats per instance in a MultiMesh buffer with TRANSFORM_3D (a 3x4 matrix, row by row).
const FLOATS_PER_BLADE := 12


## The whole-cell position closest to `v`: where the grid sits when its centre is at `v`.
static func snap_cell(v: float, cell: float) -> float:
	return roundf(v / cell) * cell


## Roots of every cell of a square grid of `spacing` that falls inside a disc of `radius` metres,
## centred on the
## origin. Only x and z are set.
static func disc_roots(radius: float, spacing: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if spacing <= 0.0 or radius <= 0.0:
		return out
	var n := int(ceil(radius / spacing))
	var out2 := radius * radius
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var p := Vector2(i * spacing, j * spacing)
			var d2 := p.length_squared()
			if d2 <= out2:
				out.append(p)
	return out


## A MultiMesh TRANSFORM_3D buffer with one identity transform per root, placed at the root on the
## ground.
static func roots_buffer(roots: PackedVector2Array) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(roots.size() * FLOATS_PER_BLADE)
	for k in roots.size():
		var o := k * FLOATS_PER_BLADE
		buf[o] = 1.0
		buf[o + 3] = roots[k].x
		buf[o + 5] = 1.0
		buf[o + 10] = 1.0
		buf[o + 11] = roots[k].y
	return buf


## Width of a blade at height `t` (0 foot, 1 tip) as a share of its full width. `taper` 1 is a
## straight
## triangle, lower keeps the blade wide for longer and closes it near the tip.
static func blade_width_at(t: float, taper: float) -> float:
	return pow(clampf(1.0 - t, 0.0, 1.0), maxf(taper, 0.01))


## Vertices, UVs and indices of one blade: a strip of `segments` rows standing on its foot at the
## origin,
## 1 wide and 1 tall, ending in a point. UV.x is 0 on the left edge and 1 on the right, UV.y is the
## height share.
static func blade_arrays(segments: int, taper: float) -> Array:
	segments = maxi(segments, 1)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in segments:
		var t := float(i) / segments
		var w := blade_width_at(t, taper) * 0.5
		verts.append(Vector3(-w, t, 0.0))
		verts.append(Vector3(w, t, 0.0))
		uvs.append(Vector2(0.0, t))
		uvs.append(Vector2(1.0, t))
		normals.append(Vector3.BACK)
		normals.append(Vector3.BACK)
	verts.append(Vector3(0.0, 1.0, 0.0))
	uvs.append(Vector2(0.5, 1.0))
	normals.append(Vector3.BACK)
	for i in segments - 1:
		var a := i * 2
		idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var last := (segments - 1) * 2
	idx.append_array([last, last + 2, last + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	return arrays
