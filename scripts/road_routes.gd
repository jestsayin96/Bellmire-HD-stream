extends RefCounted
## Walkers keep to the streets. The navmesh knows what is solid but costs grass and cobble the
## same, so people cut across everything. This holds a graph of the road centre lines (and a
## lattice over the paved square); a trip goes by road when that costs less than the straight
## walk with grass weighted OFF_COST times dearer. Every leg is still checked against the
## navmesh, so a stall or wagon on the road is walked round.

const STEP := 5.0          # spacing of points along a road
const OFF_COST := 2.6      # a metre of grass costs this many metres of road
const SHORT := 14.0        # nearer than this, just walk there

var town: Node3D
var _as := AStar3D.new()
var _hw := {}              # point id -> half width of its road
var built := false

func setup(t: Node3D) -> void:
	town = t

func _free(p: Vector3) -> bool:
	return (town.call("solid_at", p, 0.35) as Array).is_empty() and not bool(town.call("in_river", p))

func _add(p: Vector3, hw: float) -> int:
	var id := _as.get_available_point_id()
	_as.add_point(id, p)
	_hw[id] = hw
	return id

func _build() -> void:
	built = true
	var seg_of := {}
	var segs: Array = town.get("_road_segs")
	for s in segs.size():
		var a: Vector3 = segs[s][0]
		var b: Vector3 = segs[s][1]
		a.y = 0.0
		b.y = 0.0
		var n := maxi(1, int(ceil(a.distance_to(b) / STEP)))
		var prev := -1
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			if not _free(p):
				# a stall or a post on the centre line: try either side of it
				var t := (b - a).normalized()
				var side := Vector3(-t.z, 0.0, t.x) * 2.0
				if _free(p + side):
					p += side
				elif _free(p - side):
					p -= side
				else:
					continue
			var id := _add(p, float(segs[s][2]))
			seg_of[id] = s
			if prev >= 0 and bool(town.call("_clear_line", _as.get_point_position(prev), p)):
				_as.connect_points(prev, id)
			prev = id
	var sq: Rect2 = town.get("_square_rect")
	if sq.size.x > 0.0:
		var x := sq.position.x + 3.0
		while x < sq.end.x - 2.0:
			var z := sq.position.y + 3.0
			while z < sq.end.y - 2.0:
				var p := Vector3(x, 0.0, z)
				if _free(p):
					seg_of[_add(p, 3.0)] = -1
				z += 6.0
			x += 6.0
	# joins: points of different streets (or the square) that are close and in clear sight
	var cells := {}
	for id in _as.get_point_ids():
		var p := _as.get_point_position(id)
		var k := Vector2i(floori(p.x / 9.0), floori(p.z / 9.0))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for other in cells.get(k + Vector2i(dx, dz), []):
					var q := _as.get_point_position(other)
					var lim := 9.0 if int(seg_of[id]) != -1 or int(seg_of[other]) != -1 else 8.6
					if p.distance_to(q) <= lim and (seg_of[id] != seg_of[other] or int(seg_of[id]) == -1) \
							and bool(town.call("_clear_line", p, q)):
						_as.connect_points(id, other)
		if not cells.has(k):
			cells[k] = []
		(cells[k] as Array).append(id)
	_draw_streets()
	print("[ROADS] walking graph: ", _as.get_point_count(), " points")

func _length(from: Vector3, pts: PackedVector3Array) -> float:
	var d := 0.0
	var last := from
	for p in pts:
		d += Vector2(p.x - last.x, p.z - last.z).length()
		last = p
	return d

## Is this spot street? Asked every 3 m of every route, and it walked every road segment each time: 15 of a
## route's 19 ms (the long frames when a crowd set off at once). So the streets are drawn once on a metre grid.
var _street := {}
func _on_road(p: Vector3) -> bool:
	return _street.has(Vector2i(floori(p.x), floori(p.z)))

func _draw_streets() -> void:
	_street.clear()
	for sg in town.get("_road_segs"):
		var a := Vector2(sg[0].x, sg[0].z)
		var b := Vector2(sg[1].x, sg[1].z)
		var reach := float(sg[2]) + 0.4
		for x in range(floori(minf(a.x, b.x) - reach), floori(maxf(a.x, b.x) + reach) + 1):
			for z in range(floori(minf(a.y, b.y) - reach), floori(maxf(a.y, b.y) + reach) + 1):
				var c := Vector2(x + 0.5, z + 0.5)
				if c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b)) < reach:
					_street[Vector2i(x, z)] = true
	var sq: Rect2 = town.get("_square_rect")
	for x in range(floori(sq.position.x), floori(sq.end.x) + 1):
		for z in range(floori(sq.position.y), floori(sq.end.y) + 1):
			if sq.has_point(Vector2(x + 0.5, z + 0.5)):
				_street[Vector2i(x, z)] = true

## share of the walk that is already on a street
func _road_share(from: Vector3, pts: PackedVector3Array) -> float:
	var on := 0
	var n := 0
	var last := from
	for p in pts:
		var k := maxi(1, int(Vector2(p.x - last.x, p.z - last.z).length() / 3.0))
		for i in k:
			n += 1
			if _on_road(last.lerp(p, (i + 0.5) / float(k))):
				on += 1
		last = p
	return float(on) / maxf(1.0, n)

## the path to walk instead of `direct` (the navmesh path from `from` to `to`)
func better(from: Vector3, to: Vector3, direct: PackedVector3Array) -> PackedVector3Array:
	var dlen := _length(from, direct)
	if dlen < SHORT:
		return direct
	if not built:
		_build()
	if _as.get_point_count() == 0:
		return direct
	var share := _road_share(from, direct)
	if share > 0.85:
		return direct
	var a := _as.get_closest_point(Vector3(from.x, 0.0, from.z))
	var b := _as.get_closest_point(Vector3(to.x, 0.0, to.z))
	var ids := _as.get_id_path(a, b)
	if ids.size() < 2:
		return direct
	var nav = town.get("nav")
	var head: PackedVector3Array = nav.path(from, _as.get_point_position(ids[0]))
	var tail: PackedVector3Array = nav.path(_as.get_point_position(ids[-1]), to)
	if head.is_empty() or tail.is_empty():
		return direct
	var road_len := 0.0
	for i in range(1, ids.size()):
		road_len += _as.get_point_position(ids[i - 1]).distance_to(_as.get_point_position(ids[i]))
	var by_road := _length(from, head) * OFF_COST + road_len + _length(_as.get_point_position(ids[-1]), tail) * OFF_COST
	var straight := dlen * (share + (1.0 - share) * OFF_COST)
	if by_road >= straight:
		return direct
	var out := head
	var last: Vector3 = out[out.size() - 1]
	for i in range(1, ids.size()):
		var p := _as.get_point_position(ids[i])
		var t := p - _as.get_point_position(ids[i - 1])
		t.y = 0.0
		t = t.normalized()
		# keep to the right of the centre line, so two streams of walkers pass
		var q := p + Vector3(-t.z, 0.0, t.x) * minf(float(_hw[ids[i]]) * 0.4, 1.6)
		if not _free(q):
			q = p
		if bool(town.call("_clear_line", last, q)):
			out.append(q)
		else:
			var leg: PackedVector3Array = nav.path(last, q)
			for j in range(1, leg.size()):
				out.append(leg[j])
		last = out[out.size() - 1]
	for j in range(1, tail.size()):
		out.append(tail[j])
	return out
