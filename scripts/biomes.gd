extends Node3D
## The country round the town as a ring of places to see (19 Dec): a cold pine edge in the west,
## a flower meadow with a standing-stone circle in the east, rocky hills round the ore in the
## north, a ruined watchtower, a shrine stone, a lone cabin and a climbers' camp. Ground colour
## changes softly (assets/shaders/ground.gdshader zones). Positions are searched for clear ground
## (valley._find), so nothing moves what the game already uses. All CC0 nature-kit meshes.

const NATURE := "res://assets/nature/"

var town: Node3D
var valley: Node3D
var rng := RandomNumberGenerator.new()
var zones := {}            # "snow" / "meadow" / "rock" -> Vector4(x, z, radius, fade)
var sites := {}            # name -> position (hub and wildlife read it)
var made := 0
var _batch := {}           # [mesh name, tint] -> Array[Transform3D]

func build(t: Node3D, v: Node3D) -> void:
	town = t
	valley = v
	rng.seed = 1219
	name = "Biomes"
	var e: float = valley.edge
	_snow(Vector3(-e + 55.0, 0, -95.0), 85.0)
	_meadow_land(Vector3(e - 50.0, 0, -75.0), 70.0)
	_rocks(Vector3(100.0, 0, -200.0), 62.0)
	_tower(valley._find(Vector3(185.0, 0, -175.0), 9.0))
	_shrine(valley._find(Vector3(-205.0, 0, 55.0), 5.0))
	_flush()
	var grass := town.get_node_or_null("ToonGrass")          # already laid: keep its blades off the snow and stone
	if grass != null and grass.get("material") is ShaderMaterial:
		for z in ["snow", "rock"]:
			(grass.get("material") as ShaderMaterial).set_shader_parameter(z + "_zone", zones[z])
	# wildlife.gd reads these
	for row in [["snowfield", "the Frostpines", 60.0], ["highmeadow", "the Highmeadow", 45.0], ["stonefell", "the Stonefell", 45.0]]:
		valley.biomes[row[0]] = [sites[row[1]], row[2]]
	print("[BIOMES] ", made, " pieces; sites ", sites)

## a spot for a thing of radius r inside a zone, or INF
func _spot(c: Vector3, rad: float, r: float, keep_from := 0.0) -> Vector3:
	for k in 12:
		var a := rng.randf() * TAU
		var d := lerpf(keep_from, rad, sqrt(rng.randf()))
		var p := c + Vector3(cos(a) * d, 0, sin(a) * d)
		if absf(p.x) > valley.edge - 6.0 or absf(p.z) > valley.edge - 6.0:
			continue
		if bool(town.is_clear(p, r)) and not bool(town._in_field(p, r)):
			p.y = town.height_at(p.x, p.z)
			return p
	return Vector3.INF

func _put(nm: String, p: Vector3, sc: Vector3, tint := Color.WHITE, solid := 0.0, yaw := INF) -> void:
	var key := [nm, tint]
	if not _batch.has(key):
		_batch[key] = []
	var b := Basis(Vector3.UP, rng.randf() * TAU if yaw == INF else yaw).scaled_local(sc)
	(_batch[key] as Array).append(Transform3D(b, p))
	if solid > 0.0:
		town._objs.append([p, solid])
		valley._solid(p, 0.0, Vector2(solid, solid) * 0.6)
	made += 1

func _flush() -> void:
	for key in _batch:
		var path := NATURE + String(key[0]) + ".gltf"
		var mesh: Mesh = town._mesh_of(path)
		if mesh == null:
			continue
		var tint: Color = key[1]
		if tint != Color.WHITE:
			mesh = mesh.duplicate()
			for s in mesh.get_surface_count():
				var m := mesh.surface_get_material(s)
				if m is BaseMaterial3D:
					var d: BaseMaterial3D = m.duplicate()
					d.albedo_color = d.albedo_color * tint
					if tint.b > 1.3:                        # frost: a pale lift so it reads as snow from far off
						d.emission_enabled = true
						d.emission = Color(0.14, 0.17, 0.22)
					mesh.surface_set_material(s, d)
		# one batch per 90 m square, so the camera culls what it cannot see
		var tiles := {}
		for x: Transform3D in _batch[key]:
			var k := Vector2i(floori(x.origin.x / 90.0), floori(x.origin.z / 90.0))
			if not tiles.has(k):
				tiles[k] = []
			(tiles[k] as Array).append(x)
		for k in tiles:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = tiles[k].size()
			var mid := Vector3((k.x + 0.5) * 90.0, 0, (k.y + 0.5) * 90.0)
			for i in tiles[k].size():
				var x: Transform3D = tiles[k][i]
				x.origin -= mid
				mm.set_instance_transform(i, x)
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.position = mid
			mmi.visibility_range_end = 330.0
			add_child(mmi)
	_batch.clear()

## clumps and clearings: centres first, then trees round each, heights well varied
func _clumps(c: Vector3, rad: float, n_clumps: int, per: int, names: Array, tint: Color) -> void:
	for i in n_clumps:
		var cc := _spot(c, rad, 3.0)
		if cc == Vector3.INF:
			continue
		for j in rng.randi_range(2, per):
			var p := _spot(cc, 9.0, 1.3)
			if p == Vector3.INF:
				continue
			var s := rng.randf_range(1.1, 2.1) if rng.randf() > 0.1 else rng.randf_range(2.3, 2.9)
			_put(String(names[rng.randi() % names.size()]), p - Vector3(0, 0.08, 0),
				Vector3(s, s * rng.randf_range(0.9, 1.25), s), tint, 1.1)

func _snow(c: Vector3, rad: float) -> void:
	zones["snow"] = Vector4(c.x, c.z, rad, 30.0)
	sites["the Frostpines"] = c
	var frost := Color(1.7, 1.95, 2.3)
	_clumps(c, rad, 30, 7, ["Pine_1", "Pine_2", "Pine_3", "Pine_4", "Pine_5"], frost)
	for i in 70:
		var p := _spot(c, rad, 0.8)
		if p != Vector3.INF:
			var s := rng.randf_range(0.6, 2.2)
			_put("Rock_Medium_%d" % rng.randi_range(1, 3), p - Vector3(0, 0.25 * s, 0), Vector3(s, s * 0.8, s), Color(1.5, 1.65, 1.9), 0.7 * s if s > 1.2 else 0.0)
	# the lone cabin in the snow
	var h: Vector3 = valley._find(c + Vector3(30, 0, 40), 7.0)
	valley._cottage("a", h, Vector3(1, 0, 0), "green")
	sites["the Lone Cabin"] = h
	_fire(h + Vector3(6.0, 0, 2.5))

func _meadow_land(c: Vector3, rad: float) -> void:
	zones["meadow"] = Vector4(c.x, c.z, rad, 28.0)
	sites["the Highmeadow"] = c
	for i in 900:
		var p := _spot(c, rad, 0.4)
		if p != Vector3.INF:
			var nm: String = ["Flower_3_Group", "Flower_4_Group", "Flower_3_Group", "Flower_4_Group", "Grass_Common_Tall", "Plant_1"][rng.randi() % 6]
			_put(nm, p, Vector3.ONE * rng.randf_range(0.8, 1.6))
	for i in 28:
		var p := _spot(c, rad, 1.0, 16.0)
		if p != Vector3.INF:
			var s := rng.randf_range(0.5, 1.6)
			_put("Rock_Medium_%d" % rng.randi_range(1, 3), p - Vector3(0, 0.2 * s, 0), Vector3.ONE * s, Color.WHITE, 0.7 * s if s > 1.1 else 0.0)
	_clumps(c, rad, 7, 3, ["CommonTree_1", "CommonTree_2", "CommonTree_3"], Color.WHITE)
	# the standing stones
	var sc: Vector3 = valley._find(c, 11.0)
	sites["the Standing Stones"] = sc
	for k in 9:
		var a := TAU * k / 9.0
		var p := sc + Vector3(cos(a), 0, sin(a)) * 8.0
		p.y = town.height_at(p.x, p.z) - 0.3
		_put("Rock_Medium_%d" % (1 + k % 3), p, Vector3(0.75, rng.randf_range(2.6, 3.4), 0.55), Color(0.8, 0.82, 0.9), 0.9, -a + PI * 0.5)
	var altar := sc
	altar.y = town.height_at(sc.x, sc.z) - 0.2
	_put("Rock_Medium_2", altar, Vector3(1.5, 0.55, 1.1), Color(0.75, 0.78, 0.9), 1.4)
	_light(altar + Vector3(0, 1.6, 0), Color(0.45, 0.8, 1.0), 1.4, 9.0)

func _rocks(c: Vector3, rad: float) -> void:
	zones["rock"] = Vector4(c.x, c.z, rad, 24.0)
	sites["the Stonefell"] = c
	for i in 130:
		var p := _spot(c, rad, 1.2, 20.0)
		if p == Vector3.INF:
			continue
		var s := rng.randf_range(0.6, 1.8) if rng.randf() > 0.18 else rng.randf_range(2.8, 5.0)
		_put("Rock_Medium_%d" % rng.randi_range(1, 3), p - Vector3(0, 0.3 * s, 0),
			Vector3(s, s * rng.randf_range(0.7, 1.4), s), Color(0.9, 0.88, 0.85), 0.75 * s if s > 1.2 else 0.0)
	_clumps(c, rad, 8, 3, ["DeadTree_1", "DeadTree_2", "Pine_4"], Color.WHITE)
	var camp: Vector3 = valley._find(c + Vector3(-40, 0, 22), 8.0)
	sites["the Climbers' Camp"] = camp
	for k in 2:
		var t: Node3D = valley._tent(valley._plank, k + 1)
		var p := camp + Vector3(-3.5 + 7.0 * k, 0, -2.0)
		p.y = town.height_at(p.x, p.z)
		t.position = p
		t.rotation.y = 0.4 - 0.8 * k
		add_child(t)
		valley._solid(p, t.rotation.y, Vector2(2.2, 2.5))
	_fire(camp + Vector3(0, 0, 2.5))

## a broken round watchtower: a ring of blocks in courses, higher on one side
func _tower(c: Vector3) -> void:
	sites["the Broken Watch"] = c
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.46, 0.44, 0.42)
	stone.roughness = 0.95
	var block := BoxMesh.new()
	block.size = Vector3(1.45, 0.62, 0.8)
	var xf: Array = []
	var g: float = town.height_at(c.x, c.z)
	for k in 16:
		var a := TAU * k / 16.0
		if k == 4:
			continue                       # the doorway
		var high := int(lerpf(4.0, 17.0, pow(0.5 + 0.5 * cos(a - 4.2), 1.6))) + rng.randi_range(-1, 1)
		for j in high:
			var p := c + Vector3(cos(a), 0, sin(a)) * 3.5
			p.y = g + 0.31 + 0.62 * j
			xf.append(Transform3D(Basis(Vector3.UP, -a + PI * 0.5 + (0.0 if j % 2 == 0 else 0.1)), p))
		valley._solid(c + Vector3(cos(a), 0, sin(a)) * 3.5, -a + PI * 0.5, Vector2(0.75, 0.45))
	for i in 18:                           # what has fallen off it
		var a := rng.randf() * TAU
		var p := c + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.8, 8.5)
		p.y = town.height_at(p.x, p.z) + 0.2
		xf.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf() * 0.6)), p))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = block
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = stone
	add_child(mmi)
	made += xf.size()

func _shrine(c: Vector3) -> void:
	sites["the Wayshrine"] = c
	var g: float = town.height_at(c.x, c.z)
	_put("Rock_Medium_1", Vector3(c.x, g - 0.2, c.z), Vector3(0.9, 2.3, 0.6), Color(0.85, 0.85, 0.95), 1.0, 0.0)
	for i in 14:
		var a := TAU * i / 14.0
		_put("Flower_3_Group", c + Vector3(cos(a) * 1.8, town.height_at(c.x + cos(a) * 1.8, c.z + sin(a) * 1.8) - c.y, sin(a) * 1.8), Vector3.ONE * 0.9)
	var rune := Label3D.new()
	rune.text = "ᛉ\nᚠ ᚱ"
	rune.font_size = 96
	rune.pixel_size = 0.006
	rune.modulate = Color(0.55, 0.95, 1.0)
	rune.position = Vector3(c.x, g + 1.7, c.z + 0.75)
	add_child(rune)
	_light(Vector3(c.x, g + 1.4, c.z + 1.0), Color(0.5, 0.9, 1.0), 1.3, 7.0)

func _light(at: Vector3, col: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.distance_fade_enabled = true
	l.distance_fade_begin = 120.0
	l.position = at
	add_child(l)

## a campfire: logs, a flickering flame and smoke
func _fire(at: Vector3) -> void:
	at.y = town.height_at(at.x, at.z)
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.2, 0.12, 0.07)
	for k in 4:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.09
		cm.bottom_radius = 0.09
		cm.height = 1.1
		var log := MeshInstance3D.new()
		log.mesh = cm
		log.material_override = bark
		log.position = at + Vector3(0, 0.12, 0)
		log.rotation = Vector3(PI * 0.5, k * PI * 0.25, 0)
		add_child(log)
	for layer in [[Color(1.0, 0.55, 0.12, 0.9), 24, 0.42, 1.5], [Color(0.35, 0.35, 0.37, 0.35), 14, 0.7, 3.5]]:
		var p := CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(layer[2])
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		q.material = m
		p.mesh = q
		p.amount = int(layer[1])
		p.lifetime = float(layer[3])
		p.direction = Vector3.UP
		p.spread = 12.0
		p.gravity = Vector3(0, 0.5, 0)
		p.initial_velocity_min = 0.4
		p.initial_velocity_max = 0.9
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.2
		p.color = layer[0]
		p.position = at + Vector3(0, 0.3 if int(layer[1]) > 20 else 1.3, 0)
		add_child(p)
	_light(at + Vector3(0, 1.0, 0), Color(1.0, 0.6, 0.25), 1.8, 10.0)
