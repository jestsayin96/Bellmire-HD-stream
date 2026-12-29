extends Node3D
## Playable mode: the inside of a building: the tavern's common room, or a shop (apothecary, store, smithy,
## armourer). It stands far off under the map and is built only while you are in it. It has its own walls and floor (the town's solids and terrain do not reach in here), its own
## light, and its own camera environment, so the sun and sky stay outside. The furniture packs under
## assets/local_only are used when present; without them the room is barer but still works.

const AT := Vector3(600.0, -100.0, 600.0)
var HALF := Vector2(8.0, 6.0)            # the tavern is 16 m by 12 m; a shop is smaller
var kind := "tavern"                      # set before setup
const HEIGHT := 4.2
const LAYER := 2                          # the sun is told to leave this layer alone
const S := 1.4                            # furniture scale, to match the heroes
const TAV := "res://assets/local_only/tavern/"
const PROP := "res://assets/props/"

var town: Node3D
var player: Node3D
var rects: Array = []                     # [centre Vector2, half Vector2], room coordinates
var _env: Environment
var _flames: Array = []                   # [light, base energy, phase]
var _t := 0.0

func setup(p: Node3D) -> void:
	player = p
	town = p.town
	position = AT
	town.add_child(self)
	if kind != "tavern":
		HALF = Vector2(6.0, 4.5)
	_shell()
	if kind == "tavern":
		_furnish()
		_people()
		_light()
	else:
		_shop()
	for n in find_children("*", "VisualInstance3D", true, false):
		(n as VisualInstance3D).layers = LAYER
	for l in town.find_children("*", "DirectionalLight3D", true, false):
		(l as DirectionalLight3D).light_cull_mask &= ~LAYER

# ---------------------------------------------------------------- walking in it

## just inside the door, looking into the room
func entry() -> Vector3:
	return AT + Vector3(0.0, 0.0, HALF.y - 1.4)

## the door (to leave) and the bar (to be served), world coordinates
func door_spot() -> Vector3:
	return AT + Vector3(0.0, 0.0, HALF.y - 0.6)

func bar_spot() -> Vector3:
	if kind != "tavern":
		return AT + Vector3(0.0, 0.0, -HALF.y + 2.9)
	return AT + Vector3(-1.5, 0.0, -2.6)

func _blocked(q: Vector2, r: float) -> bool:
	if absf(q.x) > HALF.x - r or absf(q.y) > HALF.y - r:
		return true
	for b in rects:
		var d: Vector2 = (q - (b[0] as Vector2)).abs()
		if d.x < (b[1] as Vector2).x + r and d.y < (b[1] as Vector2).y + r:
			return true
	return false

## one short step: each axis on its own, so you slide along walls and tables
func move(p: Vector3, step: Vector3, r: float) -> Vector3:
	var q := Vector2(p.x - AT.x, p.z - AT.z)
	var nx := Vector2(q.x + step.x, q.y)
	if not _blocked(nx, r):
		q = nx
	var nz := Vector2(q.x, q.y + step.z)
	if not _blocked(nz, r):
		q = nz
	return Vector3(AT.x + q.x, AT.y, AT.z + q.y)

## how far back the camera may go before it leaves the room
func clear_length(head: Vector3, back: Vector3, want: float) -> float:
	var d := 0.2
	while d <= want:
		var p := head + back * d - AT
		if absf(p.x) > HALF.x - 0.25 or absf(p.z) > HALF.y - 0.25 or p.y > HEIGHT - 0.3 or p.y < 0.25:
			return maxf(0.2, d - 0.2)
		d += 0.2
	return want

func environment() -> Environment:
	return _env

# ---------------------------------------------------------------- the shell

func _mat(key: String, tint: Color, scale := 0.45) -> StandardMaterial3D:
	var src := town._mat.get(key) as StandardMaterial3D
	var m: StandardMaterial3D = src.duplicate() if src != null else StandardMaterial3D.new()
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.albedo_color = tint
	m.vertex_color_use_as_albedo = false
	return m

func _flat_mat(col: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _box(size: Vector3, at: Vector3, m: Material, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	add_child(mi)
	if solid:
		rects.append([Vector2(at.x, at.z), Vector2(size.x, size.z) * 0.5])
	return mi

func _shell() -> void:
	var w := HALF.x * 2.0
	var d := HALF.y * 2.0
	var boards := _mat("MI_WoodTrim", Color(0.52, 0.36, 0.23), 0.5)
	var dark := _mat("MI_WoodTrim", Color(0.30, 0.19, 0.12), 0.6)
	var plaster := _mat("MI_Plaster", Color(0.86, 0.74, 0.56), 0.35)
	var stone := _mat("MI_UnevenBrick", Color(0.72, 0.66, 0.60), 0.5)
	_box(Vector3(w, 0.2, d), Vector3(0, -0.1, 0), boards)
	var x := -HALF.x + 0.8
	while x < HALF.x:                      # the seams between the floorboards
		_box(Vector3(0.03, 0.004, d), Vector3(x, 0.003, 0), dark)
		x += 0.8
	_box(Vector3(w, 0.2, d), Vector3(0, HEIGHT + 0.1, 0), dark)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.3, HEIGHT, d), Vector3(side * (HALF.x + 0.15), HEIGHT * 0.5, 0), plaster)
		_box(Vector3(w, HEIGHT, 0.3), Vector3(0, HEIGHT * 0.5, side * (HALF.y + 0.15)), plaster)
		# a stone footing and a timber rail round the walls
		_box(Vector3(0.1, 0.9, d), Vector3(side * (HALF.x - 0.05), 0.45, 0), stone)
		_box(Vector3(w, 0.9, 0.1), Vector3(0, 0.45, side * (HALF.y - 0.05)), stone)
		_box(Vector3(0.14, 0.14, d), Vector3(side * (HALF.x - 0.07), 0.97, 0), dark)
		_box(Vector3(w, 0.14, 0.14), Vector3(0, 0.97, side * (HALF.y - 0.07)), dark)
	# upright timbers and ceiling beams
	for bx in [-HALF.x, -4.0, 0.0, 4.0, HALF.x]:
		_box(Vector3(0.22, HEIGHT, 0.12), Vector3(clampf(bx, -HALF.x + 0.11, HALF.x - 0.11), HEIGHT * 0.5, -HALF.y + 0.06), dark)
		_box(Vector3(0.22, 0.26, d), Vector3(clampf(bx, -HALF.x + 0.11, HALF.x - 0.11), HEIGHT - 0.13, 0), dark)
	for bz in [-2.0, 2.0]:
		for side in [-1.0, 1.0]:
			_box(Vector3(0.12, HEIGHT, 0.22), Vector3(side * (HALF.x - 0.06), HEIGHT * 0.5, bz), dark)
	# the door you came in by
	_box(Vector3(1.7, 2.6, 0.12), Vector3(0, 1.3, HALF.y - 0.08), _mat("MI_WoodTrim", Color(0.42, 0.25, 0.14), 0.8))
	_box(Vector3(2.0, 0.18, 0.2), Vector3(0, 2.7, HALF.y - 0.12), dark)
	_box(Vector3(0.1, 0.1, 0.1), Vector3(0.55, 1.25, HALF.y - 0.18), _mat("MI_MetalOrnaments", Color(0.9, 0.75, 0.4)))
	# windows with the evening behind them
	var glass := _flat_mat(Color(0.95, 0.72, 0.42), 0.7)
	for wx in [-5.0, 5.0]:
		_box(Vector3(1.4, 1.2, 0.06), Vector3(wx, 2.1, HALF.y - 0.03), glass)
		_box(Vector3(0.09, 1.3, 0.1), Vector3(wx, 2.1, HALF.y - 0.07), dark)
		_box(Vector3(1.55, 0.09, 0.1), Vector3(wx, 2.1, HALF.y - 0.07), dark)
		_box(Vector3(1.6, 0.14, 0.2), Vector3(wx, 1.45, HALF.y - 0.1), dark)
	if kind in ["store", "armorer"]:
		return
	# the fireplace in the left wall
	var fx := -HALF.x + 0.45
	for side in [-1.0, 1.0]:
		_box(Vector3(0.9, 1.7, 0.45), Vector3(fx, 0.85, side * 1.05), stone, true)
	_box(Vector3(1.0, 0.4, 2.7), Vector3(fx, 1.85, 0), stone)
	_box(Vector3(0.7, HEIGHT - 2.0, 1.7), Vector3(fx - 0.1, 2.0 + (HEIGHT - 2.0) * 0.5, 0), stone)
	_box(Vector3(1.15, 0.1, 2.9), Vector3(fx, 2.1, 0), dark)
	_box(Vector3(0.1, 1.6, 1.65), Vector3(-HALF.x + 0.1, 0.8, 0), _flat_mat(Color(0.06, 0.04, 0.03)))
	_box(Vector3(1.0, 0.12, 1.65), Vector3(fx, 0.06, 0), stone)
	rects.append([Vector2(fx, 0.0), Vector2(0.5, 1.3)])
	for i in range(3):
		var log := _box(Vector3(0.18, 0.18, 0.9), Vector3(fx - 0.1 + 0.18 * float(i % 2), 0.22 + 0.09 * float(i / 2), 0), dark)
		log.rotation.y = 0.35 * float(i - 1)
	_fire(Vector3(fx, 0.35, 0))

func _fire(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.3)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color.WHITE)
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	m.albedo_texture = g
	q.material = m
	p.mesh = q
	p.amount = 40
	p.lifetime = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.18, 0.03, 0.45)
	p.direction = Vector3.UP
	p.spread = 8.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.75, 0.25, 0.9))
	ramp.set_color(1, Color(0.8, 0.12, 0.02, 0.0))
	p.color_ramp = ramp
	p.position = at
	add_child(p)

# ---------------------------------------------------------------- furniture

## a model by name, standing at (x, y, z); `solid` keeps you from walking through it
func _put(path: String, x: float, z: float, yaw := 0.0, y := 0.0, solid := false, scale := S) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.scale = Vector3.ONE * scale
	n.position = Vector3(x, y, z)
	n.rotation.y = yaw
	add_child(n)
	Rig.fix_vcol(n)
	if solid:
		var box := _bounds(n, Transform3D.IDENTITY)
		rects.append([Vector2(box.get_center().x, box.get_center().z), Vector2(box.size.x, box.size.z) * 0.5])
	return n

func _bounds(n: Node, xf: Transform3D) -> AABB:
	var t := xf * (n as Node3D).transform if n is Node3D else xf
	var out := AABB()
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out = t * (n as MeshInstance3D).mesh.get_aabb()
	for c in n.get_children():
		var b := _bounds(c, t)
		if b.size != Vector3.ZERO:
			out = b if out.size == Vector3.ZERO else out.merge(b)
	return out

func _tav(name: String, x: float, z: float, yaw := 0.0, y := 0.0, solid := false, v := "_V1") -> Node3D:
	return _put(TAV + name + v + ".glb", x, z, yaw, y, solid)

func _prop(name: String, x: float, z: float, yaw := 0.0, y := 0.0, solid := false) -> Node3D:
	return _put(PROP + name + ".gltf", x, z, yaw, y, solid, 1.25)

func _furnish() -> void:
	var dark := _mat("MI_WoodTrim", Color(0.36, 0.23, 0.14), 0.8)
	var top := _mat("MI_WoodTrim", Color(0.60, 0.42, 0.26), 0.8)
	# the bar across the back
	_box(Vector3(6.4, 1.1, 0.8), Vector3(-1.5, 0.55, -3.6), dark, true)
	_box(Vector3(6.7, 0.1, 1.05), Vector3(-1.5, 1.15, -3.55), top)
	for i in range(8):
		_box(Vector3(0.08, 1.0, 0.04), Vector3(-4.4 + 0.83 * float(i), 0.55, -3.18), top)
	rects.append([Vector2(-1.5, -4.9), Vector2(3.4, 1.2)])      # behind the bar is the keeper's
	for i in range(4):
		_tav("Bar_Stool", -3.9 + 1.6 * float(i), -2.7, 0.0, 0.0, true)
	for i in range(3):
		_prop("Mug", -3.4 + 1.9 * float(i), -3.45, float(i), 1.2)
	_tav("Beer_Mug_Tray", -0.3, -3.55, 0.2, 1.2)
	_tav("Table_Candelabra", -4.2, -3.55, 0.0, 1.2)
	for sx in [-3.6, -1.5, 0.6]:
		for sy in [1.6, 2.4]:
			_prop("Shelf_Small_Bottles", sx, -HALF.y + 0.12, 0.0, sy)
	for i in range(3):
		_tav("Wine_Barrel_Rack", 3.3 + 1.65 * float(i), -HALF.y + 0.55, 0.0, 0.0, true)
	_tav("Standing_Barrel", -5.6, -5.2, 0.0, 0.0, true)
	_tav("Standing_Barrel", -6.7, -5.0, 1.0, 0.0, true)
	_tav("Standing_Barrel", 2.3, -5.3, 0.5, 0.0, true)
	# round tables with their chairs
	for t in [Vector2(-3.6, 2.4), Vector2(1.6, 0.0), Vector2(-3.4, -0.7)]:
		var table := "Dice_Card_Table" if t.x > 0.0 else "Round_Tavern_Table"
		_tav(table, t.x, t.y, 0.0, 0.0, true)
		_tav("Table_Candelabra", t.x, t.y, t.x, 1.1 if table == "Round_Tavern_Table" else 1.3)
		for a in [0.3, 2.4, 4.5]:
			_tav("Tavern_Wooden_Chair", t.x + sin(a) * 1.15, t.y + cos(a) * 1.15, a + PI)
	# a long table and benches down the right side
	_tav("Long_Feast_Table", 5.6, 1.0, PI * 0.5, 0.0, true)
	_tav("Wooden_Bench", 4.4, 1.0, PI * 0.5, 0.0, true)
	_tav("Wooden_Bench", 6.8, 1.0, -PI * 0.5, 0.0, true)
	_tav("Beer_Mug_Tray", 5.6, 0.3, PI * 0.5, 1.1)
	_tav("Table_Candelabra", 5.6, 1.8, PI * 0.5, 1.1)
	# the hearth corner
	_tav("Woven_Tavern_Rug", -5.3, 0.0, PI * 0.5, 0.01)
	_tav("Tavern_Wooden_Chair", -5.5, 1.5, -PI * 0.65, 0.0, true)
	_tav("Tavern_Wooden_Chair", -5.5, -1.5, -PI * 0.35, 0.0, true)
	# walls
	_tav("Guild_Banner_Wall", -HALF.x + 0.12, -3.4, PI * 0.5, 1.5)
	_tav("Guild_Banner_Wall", HALF.x - 0.12, -3.4, -PI * 0.5, 1.5, false, "_V2")
	_tav("Wall_Shield_Trophy", -HALF.x + 0.95, 0.0, PI * 0.5, 2.5)
	_tav("Wall_Shield_Trophy", HALF.x - 0.14, 1.0, -PI * 0.5, 2.0, false, "_V2")
	_tav("Wall_Dartboard", HALF.x - 0.18, 4.2, -PI * 0.5, 1.5)
	_tav("Tavern_War_Drum", 7.1, -2.2, 0.0, 0.0, true)
	_prop("Barrel_Apples", 7.2, 5.1, 0.0, 0.0, true)
	_prop("Bookcase_2", -7.6, 4.2, PI * 0.5, 0.0, true)
	for cx in [-3.5, 3.0]:
		_put(PROP + "Chandelier.gltf", cx, 0.3, 0.0, HEIGHT - 0.2, false, 1.0)

# ---------------------------------------------------------------- the shops

## models down one wall: [name, gap to the wall, how high]
func _along(side: float, list: Array, solid := true) -> void:
	for i in list.size():
		var z := -HALF.y + 1.6 + float(i) * ((HALF.y * 2.0 - 3.2) / maxf(1.0, float(list.size() - 1)))
		_prop(String(list[i][0]), side * (HALF.x - float(list[i][1])), z, -side * PI * 0.5, float(list[i][2]), solid)

func _shop() -> void:
	var dark := _mat("MI_WoodTrim", Color(0.36, 0.23, 0.14), 0.8)
	var top := _mat("MI_WoodTrim", Color(0.60, 0.42, 0.26), 0.8)
	var cz := -HALF.y + 1.9
	# the counter, and the keeper's side of it
	_box(Vector3(4.6, 1.05, 0.75), Vector3(0, 0.52, cz), dark, true)
	_box(Vector3(4.9, 0.1, 1.0), Vector3(0, 1.1, cz + 0.05), top)
	rects.append([Vector2(0.0, -HALF.y + 0.75), Vector2(2.5, 0.8)])
	for sx in [-3.6, -1.8, 0.0, 1.8, 3.6]:
		for sy in [1.5, 2.35]:
			_prop("Shelf_Small_Bottles" if kind == "apothecary" else "Shelf_Simple", sx, -HALF.y + 0.14, 0.0, sy)
	var keeper := "Mage"
	match kind:
		"apothecary":
			for i in 5:
				_prop(["Potion_1", "Potion_2", "Potion_4", "SmallBottles_1", "BookStand"][i], -1.8 + 0.9 * i, cz, 0.0, 1.16)
			_prop("Cauldron", -HALF.x + 1.9, -0.4, 0.0, 0.0, true)
			_along(1.0, [["Bookcase_2", 0.35, 0.0], ["Workbench_Drawers", 0.6, 0.0], ["Barrel_Holder", 0.7, 0.0]])
			_prop("Table_Large", -3.4, 1.6, PI * 0.5, 0.0, true)
			_prop("Scroll_1", -3.4, 1.2, 0.4, 1.0)
			_prop("CandleStick_Triple", -3.4, 2.0, 0.0, 1.0)
		"store":
			keeper = "Rogue"
			for i in 4:
				_prop(["Pouch_Large", "Coin_Pile", "Lantern_Wall", "Bag"][i], -1.6 + 1.1 * i, cz, 0.0, 1.16)
			_along(-1.0, [["Barrel", 0.7, 0.0], ["Crate_Wooden", 0.7, 0.0], ["Barrel_Apples", 0.7, 0.0], ["Crate_Metal", 0.7, 0.0]])
			_along(1.0, [["FarmCrate_Apple", 0.7, 0.0], ["FarmCrate_Carrot", 0.7, 0.0], ["Bookcase_2", 0.35, 0.0], ["Barrel", 0.7, 0.0]])
			_prop("Table_Large", -2.9, 0.9, PI * 0.5, 0.0, true)
			_prop("Rope_1", -2.9, 0.5, 0.0, 1.0)
			_prop("Bucket_Wooden_1", -2.9, 1.3, 0.0, 1.0)
		"blacksmith":
			keeper = "Barbarian"
			_prop("Anvil_Log", -2.8, 0.6, 0.6, 0.0, true)
			_prop("Workbench", 2.4, 0.9, -PI * 0.5, 0.0, true)
			_prop("Whetstone", -2.6, 2.4, 0.0, 0.0, true)
			_prop("Bucket_Metal", -3.6, 1.4, 0.0, 0.0, true)
			_prop("Sword_Bronze", -0.9, cz, PI * 0.5, 1.16)
			_prop("Axe_Bronze", 0.9, cz, PI * 0.5, 1.16)
			_along(1.0, [["WeaponStand", 0.7, 0.0], ["Peg_Rack", 0.12, 1.4], ["Barrel", 0.7, 0.0], ["WeaponStand", 0.7, 0.0]])
		"armorer":
			keeper = "Knight"
			for z in [-0.4, 1.6]:
				_tav("Knight_Armor_Stand", -HALF.x + 1.0, z, PI * 0.5, 0.0, true)
			_tav("Weapon_Display_Rack", HALF.x - 0.7, -0.4, -PI * 0.5, 0.0, true)
			_prop("Dummy", HALF.x - 1.2, 1.8, -PI * 0.5, 0.0, true)
			for side in [-1.0, 1.0]:
				_tav("Wall_Shield_Trophy", side * (HALF.x - 0.14), -2.0, -side * PI * 0.5, 2.3)
			_prop("Shield_Wooden", -1.1, cz, 0.0, 1.16)
			_prop("Chain_Coil", 1.1, cz, 0.0, 1.16)
	_tav("Woven_Tavern_Rug", 0.0, 1.0, 0.0, 0.01)
	_put(PROP + "Chandelier.gltf", 0.0, 0.3, 0.0, HEIGHT - 0.2, false, 1.0)
	_person(keeper + ".glb", "keeper", 0.0, -HALF.y + 0.85, 0.0, ["Idle"])
	_base_env()
	if kind == "blacksmith":
		_lamp(Vector3(-HALF.x + 1.2, 1.0, 0.0), Color(1.0, 0.45, 0.12), 3.4, 8.0)
	elif kind == "apothecary":
		_lamp(Vector3(-HALF.x + 1.2, 1.0, 0.0), Color(1.0, 0.55, 0.2), 2.2, 7.0)
	_lamp(Vector3(0.0, 2.9, 0.3), Color(1.0, 0.80, 0.52), 1.9, 9.0)
	_lamp(Vector3(0.0, 2.5, -HALF.y + 1.6), Color(1.0, 0.72, 0.44), 1.3, 6.0)
	_lamp(Vector3(0.0, 2.4, HALF.y - 1.2), Color(1.0, 0.82, 0.58), 0.8, 5.0, false)

# ---------------------------------------------------------------- folk

func _person(model: String, role: String, x: float, z: float, yaw: float, clips: Array, tint := Color(1, 1, 1)) -> void:
	var v := Townsfolk.new()
	v.role = role
	v.model = model
	v.tint = tint
	v.town = town
	v.stay = true
	v.face_yaw = yaw
	v.position = Vector3(x, 0.0, z)
	add_child(v)
	# they keep their places: none of the street routine runs in here
	v.set_process(false)
	v.set_physics_process(false)
	v.rotation.y = yaw
	for n in v.find_children("*", "Label3D", true, false):
		(n as Label3D).visible = false
	for ap in v.find_children("*", "AnimationPlayer", true, false):
		for clip in clips:
			if (ap as AnimationPlayer).has_animation(clip):
				(ap as AnimationPlayer).get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				(ap as AnimationPlayer).play(clip)
				break

func _people() -> void:
	_person("Barbarian.glb", "tavern", -1.5, -4.5, 0.0, ["Idle"], Color(0.92, 0.78, 0.58))
	_person("Rogue.glb", "patron", -3.6 + sin(0.3) * 1.15, 2.4 + cos(0.3) * 1.15, 0.3 + PI, ["Sit_Chair_Idle", "Idle"])
	_person("Knight.glb", "patron", 1.6 + sin(4.5) * 1.15, 0.0 + cos(4.5) * 1.15, 4.5 + PI, ["Sit_Chair_Idle", "Idle"])
	_person("Mage.glb", "patron", -5.5, -1.5, -PI * 0.35, ["Sit_Chair_Idle", "Idle"])
	_person("Rogue_Hooded.glb", "patron", 4.4, 1.6, PI * 0.5, ["Sit_Chair_Idle", "Idle"])

# ---------------------------------------------------------------- light

func _lamp(at: Vector3, col: Color, energy: float, reach: float, flicker := true) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.position = at
	add_child(l)
	if flicker:
		_flames.append([l, energy, randf() * TAU])

func _light() -> void:
	_base_env()
	_lamps()

func _base_env() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.04, 0.025, 0.02)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.80, 0.62, 0.46)
	_env.ambient_light_energy = 0.45
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.5

func _lamps() -> void:
	_lamp(Vector3(-6.6, 1.0, 0.0), Color(1.0, 0.52, 0.18), 3.2, 9.0)          # the fire
	_lamp(Vector3(-3.5, 2.9, 0.3), Color(1.0, 0.76, 0.46), 1.5, 8.0)          # chandeliers
	_lamp(Vector3(3.0, 2.9, 0.3), Color(1.0, 0.76, 0.46), 1.5, 8.0)
	_lamp(Vector3(-1.5, 2.6, -4.4), Color(1.0, 0.68, 0.38), 1.4, 6.0)         # over the bar
	_lamp(Vector3(5.4, 1.9, 1.2), Color(1.0, 0.70, 0.40), 0.8, 4.0)           # the long table
	_lamp(Vector3(0.0, 2.4, 4.6), Color(1.0, 0.80, 0.55), 0.7, 5.0, false)    # the door

func _process(delta: float) -> void:
	_t += delta
	for f in _flames:
		var p: float = f[2]
		(f[0] as OmniLight3D).light_energy = float(f[1]) * (1.0 + sin(_t * 9.0 + p) * 0.05 + sin(_t * 23.0 + p * 2.0) * 0.035)
