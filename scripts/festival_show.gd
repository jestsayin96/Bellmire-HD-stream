extends Node3D
## The Grand Festival's living part (Mr E 17 Dec: rods for ribbons, a bard nobody could see, nobody watching):
## ribbons that hang in a curve from the maypole to the dancers' hands and sway as they circle, a crowd of valley folk
## in front of the stage, and the bard on the boards with a lute, singing, with notes rising off them.
## A child of the festival's dressing: when the dressing is struck, the visitors leave and the bard is let go.
const DANCERS := 8
const CROWD := 18
const POLE_H := 5.2
const RING_R := 3.1
var town: Node
var stage := Vector3.ZERO
var pole := Vector3.ZERO
var _t := 0.0
var _note_t := 0.0
var _dancers: Array = []
var _crowd: Array = []
var _ribbons: Array = []
var bard: Townsfolk = null

func setup(tw: Node, stage_c: Vector3, pole_at: Vector3) -> void:
	town = tw
	stage = stage_c
	pole = pole_at
	var rng := RandomNumberGenerator.new()
	rng.seed = 1717
	var wood: StandardMaterial3D = town._fest_mat(Color(0.42, 0.29, 0.17))
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.13
	cm.height = POLE_H
	shaft.mesh = cm
	shaft.material_override = wood
	shaft.position = pole + Vector3(0, POLE_H * 0.5, 0)
	add_child(shaft)
	var crown := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.22
	tm.outer_radius = 0.38
	crown.mesh = tm
	crown.material_override = town._fest_mat(Color(0.3, 0.65, 0.25))
	crown.position = pole + Vector3(0, POLE_H, 0)
	add_child(crown)
	for i in DANCERS:
		var d := _visitor(rng, pole)
		_dancers.append(d)
		var mi := MeshInstance3D.new()
		mi.mesh = ImmediateMesh.new()
		var mat := StandardMaterial3D.new()
		var cols: Array = town.FEST_COLS
		mat.albedo_color = cols[i % cols.size()]
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.7
		mi.material_override = mat
		add_child(mi)
		_ribbons.append(mi)
	for i in CROWD:
		# two blocks either side of an open aisle, so the stage is never hidden behind a back
		var col: float = [-6.4, -4.6, -2.8, 2.8, 4.6, 6.4][i % 6]
		var spot := stage + Vector3(col + rng.randf_range(-0.4, 0.4), 0.0, 4.4 + float(i / 6) * 1.7 + rng.randf_range(-0.35, 0.35))
		var c := _visitor(rng, spot)
		c.rotation.y = atan2(stage.x - spot.x, stage.z - spot.z)
		_crowd.append({"v": c, "next": rng.randf_range(0.0, 2.0), "home": c.global_position, "face": c.rotation.y, "dance": i % 3 == 0})
	for p in town.people:
		if is_instance_valid(p) and p is Townsfolk and (p as Townsfolk).role == "bard":
			bard = p
			break
	if bard != null:
		bard.set_physics_process(false)
		bard.set_process(false)
		bard.inside = false
		bard.visible = true
		if bard._anim != null:
			bard._anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		for held in bard.find_children("eq_*", "BoneAttachment3D", true, false):
			(held as Node3D).visible = false        # the bard's book and tool are put away: they hid the face
		_give_lute(bard)

## a festival-goer: a townsperson's body, moved by this script (their own day's walking is switched off)
func _visitor(rng: RandomNumberGenerator, at: Vector3) -> Townsfolk:
	var roles := ["peasant", "farmer", "baker", "washer", "miller", "peasant", "fletcher", "lumberjack"]
	var models := ["Rogue.glb", "Rogue_Hooded.glb", "Barbarian.glb", "Mage.glb"]
	var v: Townsfolk = town._folk(roles[rng.randi() % roles.size()], models[rng.randi() % models.size()], Color(1, 1, 1), rng)
	town._put_folk(v, at)
	town.people.erase(v)                    # not one of the town's souls: no errands, no crowd push, no census
	v.set_physics_process(false)
	v.set_process(false)
	v.global_position = Vector3(at.x, town.height_at(at.x, at.z), at.z)
	if v._anim != null:
		v._anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		Rig.play(v._anim, "Idle")
	return v

func _clip(v: Townsfolk, names: Array) -> void:
	if v._anim == null:
		return
	for n in names:
		if v._anim.has_animation(n):
			if v._anim.current_animation != n:
				v._anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
				v._anim.play(n, 0.2)
			return
	Rig.play(v._anim, "Cheer")

func _process(delta: float) -> void:
	_t += delta
	var top := pole + Vector3(0, POLE_H - 0.08, 0)
	for i in _dancers.size():
		var d: Townsfolk = _dancers[i]
		if not is_instance_valid(d):
			continue
		var a := _t * 0.55 + TAU * float(i) / float(DANCERS)
		var at := pole + Vector3(cos(a) * RING_R, 0.0, sin(a) * RING_R)
		at.y = town.height_at(at.x, at.z) + absf(sin(_t * 4.0 + i)) * 0.12
		d.global_position = at
		d.rotation.y = atan2(-sin(a), cos(a))          # facing the way they go round
		_clip(d, ["Walking_A"])
		var hand := at + Vector3(0, 1.15, 0) + (pole - at).normalized() * 0.3
		_ribbon(_ribbons[i], top, hand, i)
	for c in _crowd:
		var v: Townsfolk = c["v"]
		if bool(c["dance"]) and is_instance_valid(v):      # the dancers in the crowd hop and turn on the spot
			var ph := _t * 3.4 + float(c["face"]) * 5.0 + (c["home"] as Vector3).x
			v.global_position = (c["home"] as Vector3) + Vector3(sin(ph * 0.5) * 0.25, absf(sin(ph)) * 0.22, 0)
			v.rotation.y = float(c["face"]) + sin(ph * 0.5) * 1.6
		c["next"] = float(c["next"]) - delta
		if is_instance_valid(v) and float(c["next"]) <= 0.0:
			c["next"] = randf_range(2.0, 4.5)
			_clip(v, ["Cheer"] if randf() < 0.65 else ["Idle_Talk", "Idle"])
	if bard != null and is_instance_valid(bard):
		var bp := stage + Vector3(0, 0.0, 1.6)
		bp.y = town.height_at(stage.x, stage.z) + 0.5
		bard.global_position = bp
		bard.rotation.y = sin(_t * 0.7) * 0.45        # playing to one side of the crowd, then the other
		bard.visible = true
		_clip(bard, ["Idle_Talk"])
		_note_t -= delta
		if _note_t <= 0.0:
			_note_t = 0.3
			_note(bp + Vector3(randf_range(-0.35, 0.35), 2.0, 0.3))

## one ribbon: from the crown to a hand, hanging in a curve, rippling
func _ribbon(mi: MeshInstance3D, from: Vector3, to: Vector3, i: int) -> void:
	var im := mi.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var side := (to - from).cross(Vector3.UP).normalized()
	for k in 17:
		var s := float(k) / 16.0
		var bow := 4.0 * s * (1.0 - s)
		var p := from.lerp(to, s) + Vector3(0, -1.15 * bow, 0) + side * sin(_t * 3.2 + s * 7.0 + i) * 0.16 * bow
		var w := side.rotated((to - from).normalized(), sin(_t * 2.0 + s * 4.0 + i) * 0.9) * 0.09
		im.surface_set_normal(Vector3.UP)
		im.surface_add_vertex(to_local(p - w))
		im.surface_set_normal(Vector3.UP)
		im.surface_add_vertex(to_local(p + w))
	im.surface_end()

func _note(at: Vector3) -> void:
	var lb := Label3D.new()
	lb.text = "♪" if randf() < 0.5 else "♫"
	lb.font_size = 130
	lb.pixel_size = 0.004
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.modulate = Color(1.0, 0.9, 0.35)
	lb.outline_size = 16
	add_child(lb)
	lb.global_position = at
	var tw := lb.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "global_position", at + Vector3(randf_range(-0.8, 0.8), 1.7, randf_range(-0.2, 0.5)), 1.6)
	tw.tween_property(lb, "modulate:a", 0.0, 1.6).set_delay(0.5)
	tw.chain().tween_callback(lb.queue_free)

func _give_lute(b: Townsfolk) -> void:
	var lute := Node3D.new()
	lute.name = "Lute"
	var wood: StandardMaterial3D = town._fest_mat(Color(0.72, 0.45, 0.18))
	var dark: StandardMaterial3D = town._fest_mat(Color(0.2, 0.12, 0.06))
	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	body.mesh = sm
	body.scale = Vector3(1.0, 1.15, 0.45)
	body.material_override = wood
	lute.add_child(body)
	var neck := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.55, 0.04)
	neck.mesh = bm
	neck.position = Vector3(0, 0.4, 0)
	neck.material_override = dark
	lute.add_child(neck)
	lute.position = Vector3(-0.02, 1.08, 0.27)
	lute.rotation_degrees = Vector3(0, 0, -55)
	b.add_child(lute)

func _exit_tree() -> void:
	for d in _dancers:
		if is_instance_valid(d):
			d.queue_free()
	for c in _crowd:
		if is_instance_valid(c["v"]):
			(c["v"] as Node).queue_free()
	if bard != null and is_instance_valid(bard):
		var l := bard.get_node_or_null("Lute")
		if l != null:
			l.queue_free()
		for held in bard.find_children("eq_*", "BoneAttachment3D", true, false):
			(held as Node3D).visible = true
		bard.set_physics_process(true)
		bard.set_process(true)
