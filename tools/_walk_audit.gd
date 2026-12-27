extends RefCounted
## Walkability audit. Run: JESTS_PLAY=1 CAP_T=400 sh tools/_cap.sh tools/_walk_audit.gd walk
## Landmarks are aimed at their front, service spots within a step.
## Widths are of clear gap: the player is 0.6 across (player.BODY_R 0.3), so a gap under 0.6 is shut;
## 1.2 is the least for one person with room, 2.0 for two to pass.
## 1) flood fill from the square at both widths, over the same footprints feet are stopped by
## 2) clear width of every road, metre by metre
## 3) the player body walks the game's own route to every place
const C := 0.25
const EXT := 330.0
var t: Node3D
var n := 0

func run(h):
	await h.wait(25.0)
	t = h.town
	var pl = t.get_node_or_null("Player")
	n = int(EXT * 2.0 / C)
	var rects: Array = t._solid_footprints()
	var tight := _grid(rects, 0.3)
	var roomy := _grid(rects, 0.6)
	var start: Vector3 = t._market_pos
	var seen_t := _flood(tight, start)
	var seen_r := _flood(roomy, start)
	var places := _places(pl)
	var blocked := 0
	var narrow := 0
	for p: Array in places:
		var at: Vector3 = p[1]
		var reach := 3.5 if String(p[0]).begins_with("service") else 1.6      # a counter is used from a step off
		var a := _near(seen_t, at, reach)
		var b := _near(seen_r, at, reach + 0.2)
		if not a:
			blocked += 1
			print("[WALK] BLOCKED ", p[0], " ", Vector2(at.x, at.z).snapped(Vector2(0.1, 0.1)))
		elif not b:
			narrow += 1
			print("[WALK] NARROW ", p[0], " ", Vector2(at.x, at.z).snapped(Vector2(0.1, 0.1)))
	print("[WALK] places=", places.size(), " blocked=", blocked, " under_1.2m=", narrow)
	# roads
	var shut := 0
	var one := 0
	var metres := 0
	var bad: Array = []
	for s in t._road_segs:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var d := Vector2(b.x - a.x, b.z - a.z)
		var L := d.length()
		if L < 1.0:
			continue
		var side := Vector2(-d.y, d.x) / L
		var half := float(s[2]) + 0.5
		for i in int(L):
			var p := Vector2(a.x, a.z) + d * ((i + 0.5) / L)
			if t.in_river(Vector3(p.x, 0, p.y)):
				continue
			metres += 1
			var best := 0.0
			var run_w := 0.0
			var k := -half
			while k <= half:
				var q := p + side * k
				run_w = run_w + 0.2 if t.solid_at(Vector3(q.x, 0, q.y), 0.0).is_empty() else 0.0
				best = maxf(best, run_w)
				k += 0.2
			if best < 2.0:
				one += 1
				if best < 1.2:
					shut += 1
				bad.append([snappedf(best, 0.1), p.snapped(Vector2(0.1, 0.1))])
	bad.sort_custom(func(x, y): return x[0] < y[0])
	print("[WALK] road metres=", metres, " under_2m=", one, " under_1.2m=", shut)
	var last := Vector2(1e9, 1e9)
	var shown := 0
	for b in bad:
		if (b[1] as Vector2).distance_to(last) > 4.0 and shown < 40:
			var q := Vector3((b[1] as Vector2).x, 0, (b[1] as Vector2).y)
			var r: Array = []
			for dx in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				for dz in [-1.0, -0.5, 0.0, 0.5, 1.0]:
					var hit: Array = t.solid_at(q + Vector3(dx, 0, dz), 0.0)
					if not hit.is_empty() and r.is_empty():
						r = hit
			print("[WALK] road width ", b[0], " at ", b[1], " by ", "?" if r.is_empty() else "rect %s half %s" % [(r[0] as Vector2).snapped(Vector2(0.1, 0.1)), (r[3] as Vector2).snapped(Vector2(0.1, 0.1))])
			shown += 1
			last = b[1]
	# the body walks it
	var fail := 0
	var walked := 0
	var home: Vector3 = start
	home = t._post_clear(home, 0.6)
	for p: Array in places:
		var to: Vector3 = p[1]
		var route: Array = t.route(home, to)
		var at := home
		at.y = t.height_at(at.x, at.z)
		for w: Vector3 in route:
			var steps := 0
			while Vector2(w.x - at.x, w.z - at.z).length() > 0.25 and steps < 2500:
				var dir := Vector3(w.x - at.x, 0, w.z - at.z).normalized()
				var was := at
				at = pl.move_from(at, dir * 0.12)
				steps += 1
				if Vector2(at.x - was.x, at.z - was.z).length() < 0.02:
					break
		walked += 1
		var left := Vector2(to.x - at.x, to.z - at.z).length()
		if left > 2.5:
			fail += 1
			print("[WALK] ROUTE FAIL ", p[0], " stopped ", snappedf(left, 0.1), " m short at ", Vector2(at.x, at.z).snapped(Vector2(0.1, 0.1)), " to ", Vector2(to.x, to.z).snapped(Vector2(0.1, 0.1)))
	print("[WALK] routes=", walked, " failed=", fail)
	# people going about their day: anyone standing inside something, or wanting to go and not moving
	var was_at := {}
	var inside := {}
	var stuck := {}
	var still := {}
	var long := {}
	for tick in 45:
		await h.wait(2.0)
		var folk: Array = t.get_tree().get_nodes_in_group("viewer_heroes")
		folk.append_array(t.people)
		for b in folk:
			if not (b is Node3D) or not b.is_visible_in_tree() or b == pl.body:
				continue
			var p: Vector3 = b.global_position
			var id: int = b.get_instance_id()
			if not t.solid_at(p, -0.05).is_empty():
				inside[id] = Vector2(p.x, p.z).snapped(Vector2(0.1, 0.1))
			var r = b.get("_route")
			if r is Array and not (r as Array).is_empty() and was_at.has(id) and was_at[id].distance_to(p) < 0.15:
				stuck[id] = Vector2(p.x, p.z).snapped(Vector2(0.1, 0.1))
				still[id] = int(still.get(id, 0)) + 1
				if still[id] >= 3:
					long[id] = stuck[id]
			else:
				still[id] = 0
			was_at[id] = p
	print("[WALK] people watched=", was_at.size(), " stood_inside_solid=", inside.size(), " stuck=", stuck.size())
	for k in inside:
		print("[WALK] inside at ", inside[k])
	print("[WALK] stuck six seconds or more=", long.size(), " at ", long.values())
	for k in stuck:
		print("[WALK] stuck at ", stuck[k])
	t.get_tree().quit()

func _places(pl) -> Array:
	var out: Array = []
	var i := 0
	for plot in t.plots:
		if plot.has("door") and not plot.get("unbuilt", false):
			out.append(["door %d %s" % [i, plot.get("shop", plot.get("landmark", ""))], plot["door"]])
		i += 1
	var sv = pl.arena.services
	for p in sv.places:
		out.append(["service " + String(p[0]), p[1]])
	for k in t.landmarks:
		var e: Array = t.landmarks[k]
		var at: Vector3 = e[0]
		if String(k).begins_with("lm_") and String(k) != "lm_sawmill":      # these store the building's middle: its front is half its depth out
			at += (e[1] as Vector3) * (float(t.HOUSES[k]["depth"]) * 0.5 + 2.0)
		out.append(["landmark " + String(k), at])
	for g in t._wall_info.get("gates", []):
		out.append(["gate", g])
	for s in pl.arena.SPOTS:
		out.append(["training " + String(s[0]), Vector3(s[1].x, 0, s[1].y)])
	if t._scar_info.has("mouth"):
		out.append(["dungeon post", t._scar_info["post"]])
		out.append(["dungeon muster", (t._scar_info["mouth"] as Vector3) + (t._scar_info["fwd"] as Vector3) * 7.0])
	out.append(["south bridge far side", Vector3(0, 0, 165)])
	return out

func _cell(x: float, z: float) -> int:
	return clampi(int((z + EXT) / C), 0, n - 1) * n + clampi(int((x + EXT) / C), 0, n - 1)

func _grid(rects: Array, grow: float) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(n * n)
	for r in rects:
		var c: Vector2 = r[0]
		var ax: Vector2 = r[1]
		var az: Vector2 = r[2]
		var he: Vector2 = r[3] + Vector2(grow, grow)
		var ex := absf(ax.x) * he.x + absf(az.x) * he.y
		var ez := absf(ax.y) * he.x + absf(az.y) * he.y
		var z := c.y - ez
		while z <= c.y + ez:
			var x := c.x - ex
			while x <= c.x + ex:
				var d := Vector2(x, z) - c
				if absf(d.dot(ax)) < he.x and absf(d.dot(az)) < he.y:
					g[_cell(x, z)] = 1
				x += C
			z += C
	var z2 := -EXT
	while z2 < EXT:
		var x2 := -EXT
		while x2 < EXT:
			if t.in_river(Vector3(x2, 0, z2)):
				g[_cell(x2, z2)] = 1
			x2 += C
		z2 += C
	return g

func _flood(g: PackedByteArray, from: Vector3) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(n * n)
	var s := _cell(from.x, from.z)
	var r := 0
	while g[s] == 1 and r < 40:
		r += 1
		s = _cell(from.x + r * C, from.z)
	var q := PackedInt32Array([s])
	seen[s] = 1
	var head := 0
	while head < q.size():
		var i := q[head]
		head += 1
		var x := i % n
		for j in [i - 1 if x > 0 else -1, i + 1 if x < n - 1 else -1, i - n, i + n]:
			if j >= 0 and j < n * n and seen[j] == 0 and g[j] == 0:
				seen[j] = 1
				q.append(j)
	return seen

## was any ground within r of the spot reached
func _near(seen: PackedByteArray, at: Vector3, r: float) -> bool:
	var z := at.z - r
	while z <= at.z + r:
		var x := at.x - r
		while x <= at.x + r:
			if seen[_cell(x, z)] == 1 and Vector2(x - at.x, z - at.z).length() <= r:
				return true
			x += C
		z += C
	return false
