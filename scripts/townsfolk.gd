class_name Townsfolk
extends Node3D

## A person of Bellmire. Same KayKit bodies and tints as the old game's
## villagers (Mr. E: keep the characters looking the same for now) - only the
## town around them changed. This is the WALKING half of villager.gd: home ->
## work -> home along the streets. Fighting, delving and the hero sheet come
## across when the dungeon does.

const ADV := "res://addons/kaykit_character_pack_adventures/Characters/gltf/"
## S136 (System 12, S110c-3): a `model` of "uacp/<Body>.glb" is a Quaternius UACP body (CC0). They stand on a
## head-bone scale measured at S134 (Head rest y 2.167 on all 20 vs KayKit 1.241, hat-free) and carry no KayKit
## hand bones (Fist.L/Fist.R, not handslot.r), so Gear's prop strip / role dress / clothe are SKIPPED for them -
## a remap needs its own held-rotation measurement per bone and is not guessed here.
const UACP := "res://assets/characters/uacp/"
const UACP_K := 0.5728
## THE ONE SKIN SWITCH. Alpha 0 = pack-native "Skin" as Quaternius shipped it (near-black, S135). Any colour with
## alpha 1 overrides the "Skin" material on every UACP body. The look is Mr. E's / the supervisor's call.
## S137 (supervisor ruling 25 Nov 13:52 CT, option B): ON, matched to KayKit's own skin - the modal texel under
## the Knight/Barbarian/Mage Head UVs in their pack textures is sRGB (246,195,159). REVERSIBLE in one line:
## Color(0, 0, 0, 0) puts every UACP body back on Quaternius' pack-native dark skin.
const UACP_SKIN := Color(246.0 / 255.0, 195.0 / 255.0, 159.0 / 255.0, 1.0)
## Per-role UACP bodies for the ROSTER walkers (town.gd asks body_for at spawn). Roles whose look IS their held
## gear (guard, fletcher) or their cast (chief, healer - UACP has no Spellcasting clip) stay KayKit until gear is
## remapped onto Fist.L/Fist.R. UACP_ON false puts every role back on its KayKit row in one line.
const UACP_ON := false   # Mr E 14 Dec: UACP bodies are flat-colour with blank faces; back to the textured KayKit bodies. true = undo
## Realistic townsfolk (Universal base + outfits, scripts/universal_body.gd). Mr E 16 Dec: realistic bodies are the
## default. false = the KayKit chibis again; they also stand in when the pack in assets/local_only is missing.
const UNIVERSAL_TOWNSFOLK := true
static var universal := UNIVERSAL_TOWNSFOLK or OS.get_environment("UBC_ON") == "1"
## the same for heroes (scripts/universal_body.gd HEROES)
const UNIVERSAL_HEROES := true
static var universal_heroes := UNIVERSAL_HEROES or OS.get_environment("UBH_ON") == "1"
var _stride_k := 1.0                       # Rig.drive's scale for this body's stride
const UACP_ROLE := {
	"farmer": ["Worker_Male", "Worker_Female"],
	"lumberjack": ["Viking_Male", "Viking_Female"],
	"miner": ["Worker_Male"],
	"smith": ["Viking_Male"],
	"merchant": ["OldClassy_Male", "OldClassy_Female"],
	"trader": ["OldClassy_Female", "OldClassy_Male"],
	"miller": ["Chef_Male"],
	"innkeeper": ["Chef_Male", "Chef_Female"],
}

static func body_for(role: String, kaykit: String, pick: int) -> String:
	if not UACP_ON or not UACP_ROLE.has(role):
		return kaykit
	var l: Array = UACP_ROLE[role]
	var m := "uacp/%s.glb" % l[absi(pick) % l.size()]
	return m if ResourceLoader.exists(UACP + m.substr(5)) else kaykit
## the old game's pace multiplier: flat 4-6 m/s read as skating
## (D17b: 0.62 put a stroll at 2.6 m/s - a sprint for these short KayKit legs,
## whose walk covers 0.8 m/s. 0.40 is a brisk walk the gait can match.)
static var pace := 0.40
## D58: GAIT QUALITY. At pace 0.40 an ordinary stroll is 1.6-1.9 m/s - Rig.drive
## kept the feet planted (slip ~1.0) but only by playing the 0.8 m/s KayKit walk
## at ~2x, a frantic double-time shuffle, and that cruise speed sat inside the
## walk<->jog hysteresis band so folk flicked between the two clips mid-street
## (tools/_d58_gait_probe.gd: 476/481 walk samples over 1.5x, 23 flips in 30 s).
## That is Mr. E's "having trouble walking". A walker (not a flee, not a runner
## like the watch) now strolls at `stroll` of that: ~1.1-1.3 m/s, the walk at
## ~1.4-1.6x - a relaxed step, clear of the jog band. 1.0 = the old pace.
static var stroll := 0.66
const STROLL_BELOW := 2.4       # m/s: anything set to move faster is a runner, left alone

## the ground speed this body's walk steps at this frame
func _step_v() -> float:
	var v := speed * pace * _flee_k
	if stroll < 1.0 and _flee_k <= 1.0 and v < STROLL_BELOW:
		v *= stroll
	return gait_speed(v)

## round five: a walk or a run, nothing between. Between them the jog clip played at about 0.6 speed and
## read as slow motion; a run is now about twice a walk.
const WALK_V := 2.5
const RUN_V := 4.8
static func gait_speed(v: float) -> float:
	return maxf(v, RUN_V) if v >= 3.0 else minf(v, WALK_V)
## On stream the names that matter are the viewers' heroes (HeroBody turns its
## own back on). Townsfolk names are off unless this is set.
static var show_names := false

var role := "peasant"
var person_name := "Villager"
var model := "Rogue.glb"
var tint := Color(1, 1, 1)
var speed := 6.2  # FIX-SPEED: ~2.5 m/s = clean Running_B jog band (>=6.0 skips the stroll factor; 8.4 tripled speed and the gait glided)
var town: Node3D
var home := Vector3.ZERO
var work := Vector3.ZERO
## just inside the door. ZERO = nowhere to go in (a yard, a stall, a post)
var home_in := Vector3.ZERO
var work_in := Vector3.ZERO
var inside := false
var stay := false              # guards and stallholders keep their post
var face_yaw := 0.0
var gear_role := ""             # overrides role for kit (gate guard, lookout)
var gear_seed := 0
var livery := Color(0.5, 0.4, 0.3)   # district banner colour
var rank := -1                       # guild rank (heroes); -1 = townsfolk
## A DAY: a loop of stops, each [outside point, inside point or ZERO, linger s].
## When set it replaces the plain home<->work shuttle.
var stops: Array = []
var _stop_i := 0
var leader: Node3D = null            # watch pairs: the second man walks at the first's shoulder
var shout_lines: Array = []          # town crier
var _shout_t := 4.0
var _shout: Label3D
var cart: Node3D = null:            # carters pull a wagon
	set(v):
		cart = v
		# D90: hitched the moment it is handed over - never one frame side-on
		# where it was spawned
		if v != null and town != null and is_inside_tree() and v.is_inside_tree():
			_tow_h = rotation.y
			tow_state = TOW_TOWED
			_put_cart(_tow_pose(rotation.y, 1.0), rotation.y, 1.0)
var size_k := 1.0                    # children are smaller
## D6: Bellmire's named people (Notables): a title under the name, the tag shown
## up close even with names off, and how far they weave as they walk (the drunk)
var notable_title := ""
var sway := 0.04
var _tag: Label3D
## D16a: room a body takes (centre to shoulder, m) and the way it is walking
## this step (ZERO standing) - town.crowd_push reads both to make room and yield
var body_r := 0.28
var move_dir := Vector3.ZERO

var _anim: AnimationPlayer
var _mdl: Node3D
## D16d: a route asked for before the navmesh is in the server's map comes
## from the old road-hex fallback - 1.8 m right of the hex centres and, for any
## goal past the wall, out through the nearest gate and back in: at the start of
## every stream the first trips crowded the gates two ways for nothing. Such a
## route is marked (the setter) and walked again from the navmesh once it syncs.
var _route: Array = []:
	set(value):
		_route = value
		_route_presync = not value.is_empty() and _nav_unsynced()
var _route_presync := false
static var funnel_fix := true        # false only for the before figure (tools/_d16d_test.gd)
static var presync_reroutes := 0
var _enter_at := Vector3.ZERO
var _wait := 0.0
## D54: a watched NPC goes invisible behind solid walls while indoors. The old
## daytime dwell ran 18-45 s (a probe saw 59 s) - long enough that a pane loses
## them ("I can't find them", Mr. E clip 14-29-22). Cap the DAYTIME indoor stay
## so one always re-emerges within this, like the flee duck brings folk back.
const INDOOR_MIN := 7.0
const INDOOR_MAX := 14.0
var _to_work := true
var _wobble := 0.0
## D7: far-away LOD, set by town._lod_pass from the camera's distance. 0 = every
## physics tick; 1 = every 2nd; 2 = every 4th, the step taken with the summed
## time so nobody walks slower. Past 0 the rig is advanced by hand on the same
## beat (a 15 fps pose a hundred metres off reads the same on stream).
## D23: 3 = in NO drawing camera's view (town._lod_pass) - every 8th tick.
const LOD_TICKS := [1, 2, 4, 8]
## D23: a body is MOVED on the physics tick (60 Hz, no physics interpolation), so
## posing it every RENDER frame bought nothing but cost - at 120 fps every
## skeleton was solved twice per step it took. Poses now follow the physics tick.
const POSE_MODE := AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
var lod := 0
static var glide_fixed := 0    # glide guard corrections (see _gait_step)
static var steps := 0          # walker steps taken, all townsfolk (tools/_d7_test.gd)
## D21b: a quick white flash + a damage number so a defender hit reads at
## stream distance, matching the raider side (Monster._flash/_number).
var _flash_t := 0.0
var _flash_mats: Array = []
## D84: which flash is live - a timer only ends the flash it was armed for
var _flash_gen := 0
var _flash_red := false
var _lod_n := 0
var _lod_acc := 0.0

## D17b: the gait follows how fast the body really moves this frame (its own
## steps, the crowd's push, a raid's _step - whoever moved it), smoothed; and a
## body walking faces the way it goes, so it never walks backwards in a walk
var _gp := Vector3.INF
var _gl := Vector3.INF
var _gt := 0
var _vel := Vector2.ZERO
const GAIT_TICKS := 8
var _vs := 0.0
var _phys_n := 0        # T3 FPS: frame counter for rate-limited off_wagons check
## D42: footstep sounds - one step per stride of real travel, surface-aware.
static var foot_sfx := true
var _stride := 0.0
static var face_fix := true

var _gait_n := 0
var _gait_acc := 0.0

func _process(delta: float) -> void:
	var fd := delta
	if _flash_t > 0.0:
		_tick_flash(delta)
	if lod >= 3:
		# D23: no drawing camera sees this body - its gait (speed, facing, turn
		# ease) catches up every 8th frame with the summed time, like its steps
		_gait_acc += delta
		_gait_n += 1
		if _gait_n < LOD_TICKS[3]:
			if cart != null:
				_tow_cart(delta)    # D90: the cart is posed every drawn frame, whatever the LOD
			return
		delta = _gait_acc
	_gait_n = 0
	_gait_acc = 0.0
	_lift_tag()
	_gait_step(delta)
	if cart != null:
		_tow_cart(fd)               # D90: after the facing is settled for this frame

## Mr E 16 Dec: a bubble and the name under it ran into each other - while one shows, the name stands above it.
## The bubble holds one size on screen, so its height in the world grows with the camera's depth.
func _lift_tag() -> void:
	if _tag == null:
		return
	var y := 2.45
	if _shout != null and _shout.visible:
		var cam := get_viewport().get_camera_3d()
		var plate := _shout.get_node_or_null("plate") as MeshInstance3D
		if cam != null and plate != null:
			var depth := -(cam.global_transform.affine_inverse() * _shout.global_position).z
			if depth > 0.0 and depth < BUBBLE_FAR + 20.0:
				var half: float = (plate.mesh as QuadMesh).size.y * 0.5 * depth / maxf(scale.y, 0.1)
				y = maxf(y, _shout.position.y + half + _tag.pixel_size * _tag.font_size * 1.35 + 0.1)
	_tag.position.y = y

func _gait_step(delta: float) -> void:
	if _anim == null or delta <= 0.0 or not Rig.gait:
		return
	if inside or not visible:
		_gp = Vector3.INF
		_gl = Vector3.INF
		_vel = Vector2.ZERO
		_vs = 0.0
		_yaw_shown = INF
		return
	var p := global_position
	var jump := _gl != Vector3.INF and Vector2(p.x - _gl.x, p.z - _gl.z).length() > 1.2   # a teleport (out of a door, a raid reset)
	_gl = p
	# Mr E 16 Dec: SPEED IS MEASURED OVER PHYSICS TICKS. Bodies move at 60 Hz but this runs every drawn
	# frame, so per-frame speed swung 0.8..2.9 on a steady walk and the gait flapped walk/run, restarting the legs.
	var tick := Engine.get_physics_frames()
	if _gp == Vector3.INF or jump:
		_gp = p
		_gt = tick
	elif tick - _gt >= GAIT_TICKS:
		_vel = Vector2(p.x - _gp.x, p.z - _gp.z) * (float(Engine.physics_ticks_per_second) / float(tick - _gt))
		_gp = p
		_gt = tick
	_vs = lerpf(_vs, _vel.length(), minf(delta * 8.0, 1.0))
	var vel := _vel
	# moved along in an idle (a wagon's shove, a pair's shoulder spot, a raid
	# walking them home) - take the steps, the gait stands them again after
	if _vs > 0.6 * size_k and not bool(_anim.get_meta("rig_move", false)) \
			and String(_anim.current_animation) == Rig.idle_of(_anim):
		Rig.play(_anim, "Walking_A")
	elif _vs > 1.2 * size_k and not bool(_anim.get_meta("rig_move", false)) \
			and _anim.current_animation != "" and Rig.loops(String(_anim.current_animation)) \
			and not Rig.is_gait(String(_anim.current_animation)):
		Rig.play(_anim, "Walking_A")     # Mr E: moving across the ground in some other loop = gliding
	Rig.drive(_anim, _vs, size_k * _stride_k, delta)
	# GLIDE GUARD (Mr E 14 Dec): a body covering ground with feet that are not walking -
	# an idle, a stopped or frozen player, a stand gait - is made to walk. Logs the cause
	# (first few only) so the real source can be found from the log.
	if not jump and _vs > 0.9 * size_k and cart == null and not _dead_body and not bool(_anim.get_meta("rig_dead", false)) \
			and String(get_script().get_global_name()) != "Cavalry":
		var _gc := String(_anim.current_animation)
		var _oneshot := _gc != "" and not Rig.loops(_gc)
		var _why := ""
		if _oneshot:
			_why = ""
		elif not _anim.is_playing():
			_why = "stopped"
		elif _anim.speed_scale < 0.25:
			_why = "frozen"
		elif _gc == "":
			_why = "noclip"
		elif _gc == Rig.idle_of(_anim):
			_why = "idle"
		elif Rig.loops(_gc) and not Rig.is_gait(_gc):
			_why = "otherloop:" + _gc
		if _why != "":
			glide_fixed += 1
			if glide_fixed <= 12:
				print("[GLIDE-FIX] ", _why, " role=", role, " v=", snappedf(_vs, 0.01), " rig_move=", _anim.get_meta("rig_move", false), " gait=", _anim.get_meta("rig_gait", "-"), " lod=", lod)
			_anim.speed_scale = 1.0
			_anim.set_meta("rig_gait", "Walking_A")
			Rig.play(_anim, "Walking_A")
			if not _anim.is_playing():
				_anim.play(String(_anim.get_meta("rig_loop", "Walking_A")))
	# D50: the LOD throttle in _physics_process (nav logic every 2nd/4th frame)
	# also advanced the animation in chunks - the stutter Mr. E saw on mid-distance
	# folk. Advance the clip every frame for the clearly-visible lod-1 band (60-120 m)
	# so it animates smoothly; lod 2 (tiny, past 120 m) stays chunked for the budget.
	# (D23: that every-frame advance now happens on every PHYSICS tick, in
	# _physics_process before the LOD skip - the body only moves at 60 Hz anyway)
	# D42: FOOTFALLS. The town read as silent because nothing ever played the
	# footstep sounds Sfx defines. A step per stride of real travel, near the
	# camera only (far steps are inaudible and only spend voices), the surface
	# taken from the ground under the foot. A town-wide gap in Sfx (0.05 s) keeps
	# a crowd a patter rather than a machine-gun.
	if foot_sfx and lod == 0 and town and town.has_method("surface_at"):
		if _vs > 0.5 * size_k:
			_stride += _vs * delta
			if _stride >= 0.62 * size_k:
				_stride = 0.0
				Sfx.at("footstep_" + String(town.call("surface_at", global_position)), global_position, -13.0)
		else:
			_stride = 0.0
	if face_fix and _vs > 0.35 and vel.length() > 0.25 and Rig.is_gait(String(_anim.current_animation)):
		# (D17d: from the yaw on screen, not one steering just snapped to)
		var from := _face if _face_ok else (_yaw_shown if Rig.smooth and _yaw_shown != INF and not jump else rotation.y)
		_face = lerp_angle(from, atan2(vel.x, vel.y), minf(delta * 9.0, 1.0))
		_face_ok = true
		rotation.y = _face
	else:
		_face_ok = false
	# a walker already turns smoothly with the way it goes (face_fix)
	_ease_turn(delta, jump or _face_ok)

## D17d: TURNS EASE. Steering sets rotation.y outright - a raid's step faces
## the foe, a new leg of a route, a seat, a post - up to an about-face in one
## frame. The body now swings round toward whatever was set at TURN_RATE; a
## teleport (out of a door) still snaps, and a walker's heading is face_fix's.
const TURN_RATE := 9.5          # rad/s, ~540 deg/s: an about-face in a third of a second
var _yaw_shown := INF
var _yaw_goal := 0.0
var _yaw_set := 0.0             # what was last written here; anything else is a new heading

func _ease_turn(delta: float, jump: bool) -> void:
	if not Rig.smooth:
		return
	var r := rotation.y
	if _yaw_shown == INF or jump:
		_yaw_shown = r
		_yaw_goal = r
		_yaw_set = r
		return
	if absf(angle_difference(r, _yaw_set)) > 0.0005:
		_yaw_goal = r
	_yaw_shown = rotate_toward(_yaw_shown, _yaw_goal, TURN_RATE * delta)
	rotation.y = _yaw_shown
	_yaw_set = _yaw_shown

var _face := 0.0
var _face_ok := false

## turns toward `at`; true once the body on screen is within `tol` of facing it (attack then, not before)
func facing(at: Vector3, tol := 0.7) -> bool:
	var want := atan2(at.x - global_position.x, at.z - global_position.z)
	var shown := _yaw_shown if Rig.smooth and _yaw_shown != INF else rotation.y
	rotation.y = want
	return absf(angle_difference(shown, want)) <= tol

## S136: override the UACP "Skin" surface (the single switch is UACP_SKIN above).
## SV-176 e4: also tint the UACP "Face" surface. The uacp pack ships Face at
## baseColorFactor (1.0, 1.0, 0.9733) - near-white with a yellow tip - as a
## neutral white that artists would normally tint to a per-character face
## texture. The pack has no face texture, so the raw material renders bright
## white-yellow in-scene, which is what Mr E has called "butter-yellow
## citizens". The Face polygons cover the head (ears/nose/forehead) under
## the hair, so untinted they wash out whichever uacp character the pack
## drew with a thin hair cap (Viking_Male, Viking_Female, OldClassy_Male,
## Rogue_Hooded's shaped head slice). Tinting Face to the same UACP_SKIN
## colour as Skin keeps the head reading as one skin tone.
static func uacp_skin(root: Node, col: Color) -> int:
	var n := 0
	const UACP_SKIN_SURFS := ["Skin", "Face"]
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat is BaseMaterial3D and UACP_SKIN_SURFS.has(String(mat.resource_name)):
				var d := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				d.albedo_color = col
				m.set_surface_override_material(i, d)
				n += 1
	return n

## SV-176 e17: per-townsperson clothing variation. The UACP pack ships
## every character with 4-6 flat-color surfaces (Shirt, Vest, Pants, Hat,
## Clothes, Band, DarkClothes) and no texture, which Mr E has described
## as "single color, like it's not rendering". Every townsperson of the
## same role ends up identical. Fix: for each non-skin surface, apply a
## small per-townsperson HSV shift (seed = `seed_f`) so every character's
## clothes read as its own. The livery (district banner) also layers in
## so folk from the same district share an undertone. Non-Skin/Face/Hair
## surfaces only - skin stays UACP_SKIN, hair stays natural.
static func uacp_variate(root: Node, livery: Color, seed_f: int) -> int:
	var n := 0
	const KEEP := ["Skin", "Face", "Hair", "Teeth"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_f)
	# A small per-townsperson hue + value jitter, and a gentle pull toward
	# the district livery. Caps kept tight so a shirt stays recognisably
	# its base colour (we are NOT re-coloring, just varying).
	# SV-177 e6 (11 Dec, live): widened per-person hue + value jitter, and halved the livery
	# pull. Mr E live-reported at pub-145 test: townsfolk all reading as the same pale-yellow
	# ("mayonnaise") - that's the signature of the district livery dominating rather than the
	# base shirt colors being wrong. So: more hue spread, more brightness spread, lighter
	# livery blend. Caps still kept so shirts stay recognisably their base colour.
	var hue_jit := rng.randf_range(-0.13, 0.13)
	var sat_jit := rng.randf_range(0.80, 1.18)
	var val_jit := rng.randf_range(0.78, 1.18)
	var liv_mix := rng.randf_range(0.05, 0.14)
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if not (mat is BaseMaterial3D):
				continue
			var rn := String(mat.resource_name)
			if KEEP.has(rn):
				continue
			var base := (mat as BaseMaterial3D).albedo_color
			# Skip white-ish Face holdouts and transparent materials.
			if base.a < 0.05:
				continue
			# Mr E (14 Dec): some UACP bodies (the lumberjack Viking "Body") ship a pure-white, untextured
			# surface, which the HSV jitter cannot colour (saturation 0 stays white). Give those a real cloth
			# colour from an earth-tone palette, chosen per person. Chef whites are left alone.
			if base.s < 0.10 and base.v > 0.85 and not String(root.name).contains("Chef") \
					and (mat as BaseMaterial3D).albedo_texture == null:
				const CLOTH := [Color(0.42, 0.30, 0.20), Color(0.30, 0.38, 0.26), Color(0.52, 0.22, 0.20),
					Color(0.26, 0.32, 0.46), Color(0.55, 0.45, 0.28), Color(0.38, 0.26, 0.38), Color(0.34, 0.34, 0.30)]
				base = CLOTH[rng.randi() % CLOTH.size()]
			# HSV jitter the base; keep the tint perceptually close.
			var h := base.h + hue_jit
			if h < 0.0:
				h += 1.0
			elif h >= 1.0:
				h -= 1.0
			var tinted := Color.from_hsv(h,
				clampf(base.s * sat_jit, 0.0, 1.0),
				clampf(base.v * val_jit, 0.0, 1.0),
				base.a)
			# Gentle pull toward the livery so district families read.
			tinted = tinted.lerp(livery, liv_mix)
			var d := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
			d.albedo_color = tinted
			m.set_surface_override_material(i, d)
			n += 1
	return n

func set_lod(l: int) -> void:
	if l == lod:
		return
	lod = l
	_lod_n = 0
	_lod_acc = 0.0
	if _anim:
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if l > 0 \
				else POSE_MODE

## FX-13 A: every body carries one yellow ground ring ("SelectRing") so any unit can be seen and clicked.
## G toggles this; a ring made after the toggle (a new monster, a new body) starts in the same state.
static var rings_visible := true

static func make_ring(radius: float, col: Color) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.name = "SelectRing"
	ring.visible = rings_visible
	var tm := TorusMesh.new()
	tm.inner_radius = radius * 0.8
	tm.outer_radius = radius
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.0
	m.no_depth_test = true          # never Z-fights with plaza / hex / grass
	m.render_priority = 10
	ring.material_override = m
	ring.position = Vector3(0, 0.1, 0)
	ring.scale = Vector3(1, 0.3, 1)
	return ring

func ensure_select_ring() -> void:
	if get_node_or_null("SelectRing") == null:
		add_child(make_ring(0.62, Color(1.0, 0.82, 0.3)))

## The realistic body for this person, put on as _mdl and animated; null when the flags say chibi (or
## the files are not here). Every path that builds or re-dresses a person must come through this.
func wear_universal() -> Node3D:
	var human: Node3D = null
	if universal and get_script() == Townsfolk:
		human = UniversalBody.person(gear_role if gear_role != "" else role, hash(person_name), voice_sex() == "female")
	elif universal_heroes and get("roster") != null and get("user_id") != null:
		var rost = get("roster")
		var hd: Dictionary = rost.get_hero(String(get("user_id")))
		if not hd.is_empty():
			var fem: bool = String(rost.voice_of(hd)).begins_with("female") if rost.has_method("voice_of") else voice_sex() == "female"
			human = UniversalBody.hero(String(hd["class"]), fem, hash(person_name))
			if human != null and get_node_or_null("SelectRing") == null:
				var ring := make_ring(0.62, UniversalBody.ring_colour(String(hd["class"])))
				ring.name = "SelectRing"
				add_child(ring)
	if human == null:
		return null
	_mdl = human
	add_child(_mdl)
	_stride_k = UniversalBody.STRIDE_K
	_anim = Rig.find(_mdl)
	Rig.prep(_anim)
	_anim.callback_mode_process = POSE_MODE
	# not everyone stands the same way
	var stand: String = ["Idle", "Idle_B", "Idle_C"][absi(hash(person_name)) % 3]
	if _anim.has_animation(stand):
		_anim.set_meta("rig_idle", stand)
	Rig.play(_anim, stand)
	_anim.seek(randf() * 2.0, true)
	if size_k != 1.0:
		_mdl.scale *= size_k
	return human

func _ready() -> void:
	call_deferred("ensure_select_ring")
	var uacp := model.begins_with("uacp/")
	var mpath := (UACP + model.substr(5)) if uacp else (ADV + model)
	if uacp and not ResourceLoader.exists(mpath):
		print("[IMPORT-MISS] role=", role, " mesh=", mpath, " name=", person_name, " -> Rogue.glb (this is how a whole family ends up with one body)")
		uacp = false
		mpath = ADV + "Rogue.glb"
	elif not uacp and not ResourceLoader.exists(mpath):
		print("[IMPORT-MISS] role=", role, " mesh=", mpath, " name=", person_name, " (no such file)")
	var human := wear_universal()
	if human != null and size_k != 1.0:
		body_r *= size_k
	var sc: PackedScene = load(mpath) if human == null else null
	if sc:
		_mdl = sc.instantiate()
		add_child(_mdl)
		if uacp:
			_mdl.scale = Vector3.ONE * UACP_K
			if UACP_SKIN.a > 0.0:
				uacp_skin(_mdl, UACP_SKIN)
			# SV-176 e17: vary each UACP townsperson's clothes so they
			# don't all look identical. Uses `gear_seed` (per-person) +
			# district livery so same-district folk share an undertone.
			uacp_variate(_mdl, livery, gear_seed if gear_seed != 0 else hash(person_name))
		if tint != Color(1, 1, 1):
			Rig.tint(_mdl, tint)
		_anim = Rig.find(_mdl)
		if uacp:
			Rig.alias_prefixed(_anim)
		else:
			Rig.alias_jobs(_anim)
		Rig.prep(_anim)
		if _anim:
			_anim.callback_mode_process = POSE_MODE
		Rig.play(_anim, "Idle")
		if _anim:
			_anim.seek(randf() * 2.0, true)
		if size_k != 1.0:
			_mdl.scale = Vector3.ONE * size_k * (UACP_K if uacp else 1.0)
			body_r *= size_k
		if not uacp:
			Gear.strip_props(_mdl)
			Gear.dress_role(_mdl, gear_role if gear_role != "" else role, gear_seed)
			Gear.clothe(_mdl, gear_role if gear_role != "" else role, livery, rank)
		# SV-206-D: mayo-material fallback for any surface that imported white
		# and untextured. Role drives the family tint: bandits brown, guards /
		# chief / lookouts scholar grey, everything else villager tan.
		# SV-207-E: runs on every townsfolk/hero _ready() - this is the post-
		# spawn hook for settlers / recruited heroes / arriving traders that
		# the SV-206 boot sweep missed. [MAYO-POST-SPAWN] log once per role.
		var _mayo_kind := "villager"
		if role == "bandit":
			_mayo_kind = "bandit"
		elif role == "guard" or role == "chief":
			_mayo_kind = "scholar"
		Monster.apply_mayo_fallback(_mdl, _mayo_kind)
		if not Monster._mayo_spawn_logged.has("townsfolk|" + _mayo_kind):
			Monster._mayo_spawn_logged["townsfolk|" + _mayo_kind] = true
			print("[MAYO-POST-SPAWN] hook fired for townsfolk role=", role, " kind=", _mayo_kind)
	var tag := Label3D.new()
	tag.text = person_name if notable_title == "" else "%s\n%s" % [person_name, notable_title]
	tag.font_size = 64
	tag.pixel_size = 0.008
	## names only up close - forty labels at once was a wall of text
	## with 130+ people, names only for whoever is right in front of the camera
	tag.visibility_range_end = 9.0
	tag.visible = show_names or notable_title != ""
	tag.visibility_range_end_margin = 2.0
	tag.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.outline_size = 16
	tag.outline_modulate = Color(0, 0, 0, 0.85)
	tag.position = Vector3(0, 2.45, 0)
	if notable_title != "":
		tag.modulate = Color(1.0, 0.88, 0.55)
		tag.visibility_range_end = 14.0
	add_child(tag)
	_tag = tag
	_wobble = randf() * TAU
	_wait = randf_range(0.0, 5.0)
	if stay:
		rotation.y = face_yaw
	# FX-25 followup: load trade-specific bark lines so regular villagers
	# (farmer, smith, baker, etc.) chatter above their heads like the crier
	# does. Lore pool is static; _ensure_trade_barks() caches per role.
	if shout_lines.is_empty():
		var _barks: Array = Townsfolk._trade_bark_for(role)
		if not _barks.is_empty():
			shout_lines = _barks

## who casts in town, and what (healers mend the neighbourhood, the chief
## wards the hall, apothecaries test their brews on the air)
const CASTERS := {"healer": "heal", "chief": "ward", "apothecary": "mend"}
var _cast_t := randf_range(6.0, 20.0)

func _try_cast(delta: float) -> void:
	if not CASTERS.has(role) or inside:
		return
	_cast_t -= delta
	if _cast_t > 0.0:
		return
	_cast_t = randf_range(14.0, 30.0)
	var kind: String = CASTERS[role]
	var tgt := global_position + global_transform.basis.z * 3.0
	var best := 9.0
	for v in town.get("people"):
		if not is_instance_valid(v):
			continue
		var d: float = (v as Node3D).global_position.distance_to(global_position)
		if v != self and d < best and not v.inside:
			best = d
			tgt = (v as Node3D).global_position
	var in_scar: bool = town.call("in_scar", global_position)
	Spells.cast(kind, self, tgt, in_scar)
	Rig.play(_anim, Spells.CAST_ANIM.get(kind, "Spellcasting"))

func _cry(delta: float) -> void:
	if shout_lines.is_empty():
		return
	_shout_t -= delta
	if _shout_t > 0.0:
		return
	_shout_t = randf_range(9.0, 16.0)
	if role != "crier" and not _bubble_room():
		return                       # someone close is already talking, or the square is loud enough
	_shout_label()
	_shout.text = "\"" + String(shout_lines[randi() % shout_lines.size()]) + "\""
	_shout.visible = true
	UiTheme.fit_plate(_shout)
	# Mr E 16 Dec: "idle hands-up pose" - every trade bark threw both arms up. Only the crier cries like
	# that; everyone else talks with a hand, and a walker just keeps walking.
	if role == "crier":
		Rig.play(_anim, "Cheer")
	elif _anim and not Rig.is_gait(String(_anim.current_animation)):
		Rig.play(_anim, "Interact")
	_cry_voice_and_hide()

## D63b: one line in the shout bubble, once (a festival-goer's toast) - does NOT
## make them a crier (shout_lines stays empty, so seats and voices are unchanged)
var said_once := 0
func say_once(line: String, paid := false) -> void:     # paid: a redeemed act is always heard
	if line == "" or not shout_lines.is_empty() or not (paid or _bubble_room()):
		return
	_shout_label()
	_shout.text = "\"" + line + "\""
	_shout.visible = true
	UiTheme.fit_plate(_shout)
	said_once += 1
	var st := create_tween()
	st.tween_interval(4.5)
	st.tween_callback(func() -> void:
		if is_instance_valid(_shout) and shout_lines.is_empty():
			_shout.visible = false)

## Mr E 16 Dec: up to 39 bubbles were up at once, printed over each other. Now at most BUBBLE_MAX, none
## within BUBBLE_GAP of another, and none from someone too far off to be worth reading. The crier always may.
const BUBBLE_MAX := 4
const BUBBLE_GAP := 14.0
const BUBBLE_FAR := 75.0
static var _talking: Array = []

func _bubble_room() -> bool:
	_talking = _talking.filter(func(v): return is_instance_valid(v) and v._shout != null and v._shout.visible)
	if _talking.size() >= BUBBLE_MAX:
		return false
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null and cam.global_position.distance_to(global_position) > BUBBLE_FAR:
		return false
	for v: Node3D in _talking:
		if v != self and v.global_position.distance_to(global_position) < BUBBLE_GAP:
			return false
	_talking.append(self)
	return true

func _shout_label() -> void:
	if _shout == null:
		_shout = Label3D.new()
		_shout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_shout.font_size = 48
		_shout.pixel_size = 0.009
		_shout.width = 560.0
		_shout.autowrap_mode = TextServer.AUTOWRAP_WORD
		_shout.outline_size = 14
		_shout.modulate = Color(1.0, 0.92, 0.6)
		# D6: above a named person's two-line tag, not over it
		# a hero's two-line plate sits where a townsperson's bubble would, so theirs goes higher
		_shout.position = Vector3(0, 3.95 if get("user_id") != null else (3.1 if notable_title == "" else 3.75), 0)
		add_child(_shout)
		UiTheme.style_bubble(_shout)       # laptop L16 phone test (Mr. E): ink on a parchment plate, ~28 px at 1080p
		# audit: bubbles hold one size on screen, so from far up they buried the town
		_shout.visibility_range_end = BUBBLE_FAR + 20.0

func _cry_voice_and_hide() -> void:
	var now := Time.get_ticks_msec()
	if randf() < 0.5 and now - _voice_last >= VOICE_GAP:   # S1: every other cry is shouted out loud (same town-wide gap)
		_voice_last = now
		var k := voice_sex() + "_attack_yell"
		voices[k] = int(voices.get(k, 0)) + 1
		Sfx.at(k, global_position + Vector3(0, 1.7, 0), -5.0)
	var st := create_tween()                 # D8: bound to this walker, dies with it
	st.tween_interval(5.0)
	st.tween_callback(func() -> void:
		if is_instance_valid(_shout):
			_shout.visible = false
			Rig.play(_anim, "Idle"))

## S1: VOICES. Now and then a person of Bellmire grunts, puffs or laughs - by
## their sex (the lore's first names; else the body: KayKit's Rogue bodies are
## women). SAMPLED, never a crowd: each person speaks every 45-120 s at most,
## only near the camera (LOD 0), out in the street, and the whole town gives at
## most one voice every VOICE_GAP ms (real time - at 4x the town is no louder).
## The crier's shout is a yell, under the same gap.
const FEMALE := ["Edda", "Mira", "Hilda", "Ysolde", "Petra", "Nessa", "Wren", "Sable", "Tove", "Ingrid", "Maela"]
const MALE := ["Bran", "Rolf", "Talen", "Osric", "Cort", "Garm", "Aldric", "Dunn", "Harl", "Rask", "Corvin"]
const VOICE_GAP := 3500
const QUIET := ["bandit"]                  # raiders cry in raids.gd, not here
static var _voice_last := -100000
static var voices := {}                    # kind -> count (tests)
var sex := ""                              # "male" / "female"; "" = worked out once
var _voice_t := randf_range(25.0, 120.0)

func voice_sex() -> String:
	if sex != "":
		return sex
	var first := person_name.get_slice(" ", 0)
	if FEMALE.has(first):
		sex = "female"
	elif MALE.has(first):
		sex = "male"
	else:
		sex = "female" if model.begins_with("Rogue") else "male"
	return sex

## the kind this person would voice now (a laugh, a grunt, an effort on the move)
func voice_kind() -> String:
	var s := voice_sex()
	if role in ["child", "drunk", "bard"]:
		return s + "_laugh"
	if not _route.is_empty():
		return s + ("_effort" if randf() < 0.6 else "_grunt")
	var r := randf()
	return s + ("_laugh" if r < 0.35 else ("_grunt" if r < 0.8 else "_effort"))

func _voice(delta: float) -> void:
	_voice_t -= delta
	if _voice_t > 0.0:
		return
	_voice_t = randf_range(45.0, 120.0)
	# heroes (rank >= 0) are the laptop's (S2: their voices ride their blows)
	if inside or not visible or lod > 0 or rank >= 0 or QUIET.has(role) or not shout_lines.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - _voice_last < VOICE_GAP:
		return
	_voice_last = now
	var k := voice_kind()
	voices[k] = int(voices.get(k, 0)) + 1
	Sfx.at(k, global_position + Vector3(0, 1.6 * size_k, 0), -9.0)

var _blk_n := 0
var _blk_last_ms := 0
var _slot_i := 0
var _slot_t := 0.0
func _follow(delta: float) -> void:
	if not is_instance_valid(leader):
		return
	# FX-19 A: every follower used to aim at the SAME point beside the leader, so a party walked as a
	# stack. Each follower gets its own slot: 0.6 m further back per slot, lateral +/-0.3 m alternating.
	_slot_t -= delta
	if _slot_t <= 0.0 or _slot_i < 1:
		_slot_t = 1.0
		var _mine: Array = []
		for _c in town.get_children():
			if _c is Townsfolk and (_c as Townsfolk).leader == leader:
				_mine.append(_c.get_instance_id())
		_mine.sort()
		_slot_i = maxi(1, _mine.find(get_instance_id()) + 1)
	var _back := 0.6 * float(_slot_i)
	var _lat := 0.3 if (_slot_i % 2 == 1) else -0.3
	var tgt: Vector3 = leader.global_position + leader.global_transform.basis.x * _lat + leader.global_transform.basis.z * _back
	var to := tgt - global_position
	to.y = 0.0
	if to.length() > 0.35:
		var p := global_position + to.normalized() * minf(to.length(), speed * pace * 1.15 * delta)
		p += (town.call("crowd_push", self, to.normalized()) as Vector3) * delta
		move_dir = to.normalized()
		global_position = town.call("keep_walkable", p)
		rotation.y = leader.rotation.y
		Rig.play(_anim, "Walking_A")
	else:
		move_dir = Vector3.ZERO
		rotation.y = leader.rotation.y
		# D17b: at the shoulder and keeping up is still walking (stepping
		# between Idle and Walking_A every other frame read as a glide);
		# the gait stands him once the pair has stopped
		if not (Rig.gait and leader is Townsfolk and (leader as Townsfolk)._vs > 0.3):
			Rig.play(_anim, "Idle")

## D20b: who takes cover when raiders are in the valley - ordinary folk, not
## the watch, the chief, a tower lookout, a posted stallholder, or a raider.
func _flee_ok() -> bool:
	# heroes fight, they do not hide (18 Dec soak: a hero walking to the scar fled indoors, the doorway counted as
	# "arrived", and they stayed hidden and stuck for hours)
	return not (self is HeroBody) and rank < 0 and not stay and leader == null and cart == null \
		and role != "guard" and role != "chief" and role != "bandit" \
		and gear_role != "lookout"

## D20b: while a raid is live an ordinary body drops what it is doing and runs
## for the nearest cover (its home, else any house), then cowers indoors until
## the all-clear. Returns true when it fully owns this frame (held indoors).
## a budget for path searches that many bodies want at once
static var _slot_at := -1
static var _slot_n := 0
static func route_slot() -> bool:
	var f := Engine.get_physics_frames()
	if f != _slot_at:
		_slot_at = f
		_slot_n = 0
	_slot_n += 1
	return _slot_n <= 2


func _civic_flee() -> bool:
	if town == null or not town.has_method("is_raid_on"):
		return false
	if not bool(town.call("is_raid_on")):
		if _fleeing:
			_fleeing = false
			_flee_end = Vector3.INF
			_flee_k = 1.0
			_wait = randf_range(1.0, 6.0)   # ease out after the all-clear, staggered
		return false
	if not _flee_ok():
		return false
	if inside:
		_route.clear()
		_fleeing = true
		_flee_k = 1.0
		_wait = 4.0
		return true
	# at the doorway with no interior point to step into (a homeless body's
	# refuge, or a home with no inside point): duck inside at the threshold so
	# the street truly clears, rather than mill about the door
	# D44c: OR the flight's route has run out by its end point. The route ends on the
	# navmesh beside the door, often ~2 m off it; with the 0.9 m arrival a body
	# could stop 2.5-3 m from the door, fail the test above, be routed to the same
	# end again, arrive again - every frame, a knot of a dozen folk frozen at one
	# refuge for the whole raid (the townwalk STUCK_EX hotspot at (74,-63.5)).
	var at_end := _route.is_empty() and _flee_end != Vector3.INF \
			and Vector2(_flee_end.x - global_position.x, _flee_end.z - global_position.z).length() < 2.5
	if _fleeing and _enter_at == Vector3.ZERO and _door_out != Vector3.ZERO \
			and (at_end or Vector2(_door_out.x - global_position.x, _door_out.z - global_position.z).length() < 2.5):
		if at_end:
			flee_end_tucks += 1
		inside = true
		visible = false
		_route.clear()
		_wait = 4.0
		return true
	if _fleeing and not _route.is_empty():
		return false                         # already running for cover
	# a raid sent seventy people looking for a way out in the same instant (a half-second freeze): two a tick
	if not route_slot():
		return true
	var dest := home
	var inpt := home_in
	if dest == Vector3.ZERO:
		var rf: Array = town.call("flee_refuge", global_position)
		if rf.size() == 2:
			dest = rf[0]
			inpt = rf[1]
	if dest == Vector3.ZERO:
		return false
	if _sat:
		_sat = false
		_release_seat()
	_seat_i = -1
	var r: Array = town.call("route", global_position, dest)
	if r.is_empty():
		return false
	_enter_at = inpt
	_door_out = dest
	var end: Vector3 = r.back()
	if inpt != Vector3.ZERO and Vector2(end.x - dest.x, end.z - dest.z).length() <= 1.0:
		r.append(inpt)
	else:
		_enter_at = Vector3.ZERO     # no interior leg; the doorway tuck takes over
	_route = r
	_flee_end = end
	_fleeing = true
	_at_fest = false
	_flee_k = 1.7
	_linger = 999.0
	_wd_at = Vector3.INF
	_wd_n = 0
	_best_d = INF
	_prog_t = 0.0
	_wait = 0.0
	fled += 1
	return false

## D20b: when a festival is on, an idle ordinary body wanders to the square to
## join the crowd (and cheers there via _idle_acts). Returns true when it set a
## route (the caller stops this frame), like _maybe_errand.
func _maybe_gather() -> bool:
	if town == null or not town.has_method("is_festival") or not bool(town.call("is_festival")):
		_at_fest = false
		_fest_act = ""
		return false
	if not _flee_ok() or _fleeing or _seat_i >= 0 or _sat:
		return false
	var fp = town.get("festival_at")
	if not (fp is Vector3) or (fp as Vector3) == Vector3.ZERO:
		return false
	var centre: Vector3 = fp
	if Vector2(centre.x - global_position.x, centre.z - global_position.z).length() < 12.0:
		_at_fest = true                       # already here - join in
		if _fest_act == "":
			_fest_act = _pick_fest_act()
		return false
	if _at_fest:
		return false
	if inside:
		if _door_out == Vector3.ZERO:
			return false
		inside = false
		visible = true
		global_position = town.call("door_emerge", _door_out, self)    # D91d: not all on one spot
	# D63.3: each body comes to the festival to DO something - dance near the
	# middle, drink and toast on the edge, haggle at a stall, or watch and cheer
	_fest_act = _pick_fest_act()
	var a := randf() * TAU
	var rr := Vector2(4.0, 11.0)
	match _fest_act:
		"dance": rr = Vector2(3.5, 6.5)
		"drink": rr = Vector2(8.0, 11.0)
	var want := centre + Vector3(cos(a), 0.0, sin(a)) * randf_range(rr.x, rr.y)
	var sts = town.get("_stalls")
	if _fest_act == "haggle" and sts is Array and not (sts as Array).is_empty():
		var st: Array = (sts as Array)[randi() % (sts as Array).size()]
		var sp: Vector3 = st[0]
		var inward := Vector3(centre.x - sp.x, 0.0, centre.z - sp.z).normalized()
		want = sp + inward * randf_range(2.6, 3.6) + Vector3(-inward.z, 0.0, inward.x) * randf_range(-1.2, 1.2)
	var spot: Vector3 = town.call("keep_walkable", want)
	var r: Array = town.call("route", global_position, spot)
	if r.is_empty():
		return false
	_route = r
	_enter_at = Vector3.ZERO
	_door_out = Vector3.ZERO
	_linger = randf_range(25.0, 50.0)
	_wait = 0.0
	_wd_at = Vector3.INF
	_wd_n = 0
	_best_d = INF
	_prog_t = 0.0
	_at_fest = true
	gathered += 1
	acts["festival"] = int(acts.get("festival", 0)) + 1
	return true

## D20a: RICHER ROUTINES. An ordinary shuttle-walker (empty stops, no leader,
## no cart) breaks off ONCE a day around midday to shop the market, and once of
## an evening for the tavern yard - so the day reads work -> market -> tavern ->
## home rather than a bare work<->home shuttle. Each body has its own hour for
## each (staggered, so the square fills over a few seconds, not all at once).
## The right anim plays on arrival via _idle_acts (buy/haggle at the market, a
## mug/bite at the tavern). Interrupts the linger (not the trip clock) so a long
## job stint never swallows the short midday window. Returns true when it set a
## new route (the caller stops this frame).
func _maybe_errand() -> bool:
	if market_off:
		return false
	if stay or rank >= 0 or leader != null or cart != null or not stops.is_empty():
		return false
	if _seat_i >= 0 or _sat or town == null:
		return false
	if inside and _door_out == Vector3.ZERO:
		return false
	var er = get("errand")
	if er != null and String(er) != "":
		return false
	var eco = town.get("economy")
	if eco == null or not town.has_method("keep_walkable"):
		return false
	var h: float = eco.hour()
	var dest_key := ""
	if not _mkt_done and not eco.is_night() and h >= _mkt_at and h < 15.0:
		dest_key = "market"
	elif not _tav_done and h >= _tav_at and h < 20.0:
		dest_key = "tavern"
	if dest_key == "":
		return false
	# FX-15 C / FX-17 #13: not everyone converges on the one spot. Each body draws from a pool that
	# depends on its trade; a body that draws "stay" keeps to its own yard this round (errand done).
	var pool: Array = ["market", "tavern", "stay"] if role in ["farmer", "lumberjack", "miner", "peasant"] else ["market", "tavern", "stay", "stay"]
	var picked: String = String(pool[randi() % pool.size()])     # FX-19 E: pure pool draw - the old 55% "keep the scheduled stop" bias made fletchers 89% tavern
	if picked == "stay":
		if dest_key == "market":
			_mkt_done = true
		else:
			_tav_done = true
		if _routine_logged < 900:
			_routine_logged += 1
			print("[ROUTINE] picked=stay role=%s pool=%s sched=%s" % [role, ",".join(PackedStringArray(pool)), dest_key])
		return false
	if _routine_logged < 900:
		_routine_logged += 1
		print("[ROUTINE] picked=%s role=%s pool=%s sched=%s" % [picked, role, ",".join(PackedStringArray(pool)), dest_key])
	var centre: Vector3
	if dest_key == "market":
		var mk = town.get("_market_pos")
		if not (mk is Vector3) or (mk as Vector3) == Vector3.ZERO:
			return false
		centre = mk
	else:
		var tv = town.get("tavern_at")
		if not (tv is Vector3) or (tv as Vector3) == Vector3.INF or (tv as Vector3) == Vector3.ZERO:
			return false
		# folk knock off at dusk and some head to the tavern yard for a mug
		# before home (the single tavern is across town, so this is the one
		# errand that may land them there after dark - better than the aimless
		# walk home the compressed night already gives everyone)
		centre = tv
	# indoors at work or home: step out through the door, then make for it
	if inside:
		inside = false
		visible = true
		global_position = town.call("door_emerge", _door_out, self)    # D91d: not all on one spot
	# already there (work or home by the square/tavern): count it done, no trip
	if Vector2(centre.x - global_position.x, centre.z - global_position.z).length() < 8.0:
		if dest_key == "market":
			_mkt_done = true
		else:
			_tav_done = true
		return false
	var a := randf() * TAU
	var spot: Vector3 = town.call("keep_walkable", centre + Vector3(cos(a), 0.0, sin(a)) * randf_range(3.0, 13.0))
	var r: Array = town.call("route", global_position, spot)
	if r.is_empty():
		return false
	_route = r
	_enter_at = Vector3.ZERO
	_door_out = Vector3.ZERO
	_linger = randf_range(60.0, 120.0)        # FX-15 C: stay 60-120 s, not a 14-26 s flicker through the square
	_wait = 0.0
	_wd_at = Vector3.INF
	_wd_n = 0
	_best_d = INF
	_prog_t = 0.0
	if dest_key == "market":
		_market_errand = true
		_mkt_done = true
		acts["market"] = int(acts.get("market", 0)) + 1
	else:
		_eve_drink = true
		_tav_done = true
		acts["tavern_errand"] = int(acts.get("tavern_errand", 0)) + 1
	return true

func _next_trip() -> Vector3:
	_at_job = false
	_eve_drink = false
	_market_errand = false
	# old villager: at night the WORK state ends and they go home to REST until
	# morning (the old clock: night before 6:00 and after 18:30)
	var eco = town.get("economy") if town else null
	var on_errand: bool = String(get("errand")) != "" if get("errand") != null else false
	if stops.is_empty() and eco and eco.is_night() and home != Vector3.ZERO and not on_errand:
		_enter_at = home_in
		_to_work = true                     # in the morning, off to work
		_mkt_done = false                   # D20a: a fresh day - shop + drink again
		_tav_done = false
		_mkt_at = randf_range(10.5, 14.5)
		_tav_at = randf_range(15.0, 17.0)
		var h: float = eco.hour()
		var left: float = (6.0 - h if h < 6.0 else 30.0 - h) / 24.0 * float(eco.DAY_SECONDS)
		_linger = maxf(left, 2.0)
		return home
	if stops.is_empty():
		var dest: Vector3 = work if _to_work else home
		_enter_at = work_in if _to_work else home_in
		_linger = -1.0
		# D17c: a worker works the job out of doors a while (a yard with no
		# door always; one with a door half the time) - seen at it, not gone in
		if _to_work and job_out > 0.0 and JOB_ANIMS.has(role) and rank < 0 \
				and (work_in == Vector3.ZERO or randf() < job_out):
			_enter_at = Vector3.ZERO
			_at_job = true
			_linger = randf_range(25.0, 50.0)
		_to_work = not _to_work
		return dest
	# D17c: an evening's drink - now and then of an evening a body breaks off
	# its round for the tavern's yard (a stool at the tables, or a mug stood
	# up), then takes the round up again where it left it
	if job_out > 0.0 and eco and (eco.hour() >= 17.0 or eco.hour() < 0.5) and rank < 0 \
			and leader == null and cart == null and randf() < 0.3 and town.has_method("_shop_door"):
		var td: Array = town.call("_shop_door", "tavern")
		if not td.is_empty():
			var dv: Vector3 = td[0]
			if Vector2(dv.x - global_position.x, dv.z - global_position.z).length() > 8.0:
				_enter_at = Vector3.ZERO
				_linger = randf_range(20.0, 35.0)
				_eve_drink = true
				acts["tavern_eve"] = int(acts.get("tavern_eve", 0)) + 1
				return dv
	var s: Array = stops[_stop_i % stops.size()]
	_stop_i += 1
	_enter_at = s[1]
	_linger = float(s[2])
	# D17c: of an evening the tavern stop is often out in its yard - a seat at
	# the tables, or a mug stood up - rather than gone indoors
	var tv = town.get("tavern_at") if town else null
	var sp: Vector3 = s[0]
	if job_out > 0.0 and _enter_at != Vector3.ZERO and tv is Vector3 and tv != Vector3.INF \
			and Vector2(sp.x - tv.x, sp.z - tv.z).length() < 12.0 and eco and (eco.hour() >= 17.0 or eco.hour() < 1.0) \
			and randf() < 0.6:
		_enter_at = Vector3.ZERO
	return s[0]

var _linger := -1.0
static var _routine_logged := 0     # FX-15 C: cap on [ROUTINE] log lines
var _door_out := Vector3.ZERO
var _stuck_t := 0.0
var _door_retry := 0
# D14: progress toward the waypoint (not just "did the feet move") and the
# side a walker slides round a prop by - kept so it does not dither
var _best_d := INF
var _best_tgt := Vector3.INF
var _prog_t := 0.0
var _slide_side := 0.0
var _rerouted := 0
var slides := 0
var reroutes := 0
# D16b: the unstick watchdog - where the feet stood WD_WINDOW s ago, how
# long since, and how many tries in a row came to nothing
static var watchdog := true    # off only for the D16b before/after test
const WD_WINDOW := 2.0
const WD_MIN := 0.2
var _wd_at := Vector3.INF
var _wd_t := 0.0
var _wd_n := 0
var wd_fires := 0
var wd_close := 0
var wd_repaths := 0
var wd_nudges := 0
var wd_giveups := 0
## D44c: final legs ended as arrived because the spot was taken
var crowd_arrivals := 0
## D44c: fleers tucked in at the end of their flight route (not within 2.5 m of the door)
var flee_end_tucks := 0
const ARRIVE_CROWDED := 2.5
# D16c: when the wagons were last checked against the next leg, and how often
# a walker went round one
var _wag_t := randf() * 0.5
var wag_detours := 0
var _park: Array = []           # D16c: where the wagon is drawn up while stood still [pos, yaw]

## D90: THE TOW IS RIGID (Mr. E, third report: "the wagon is still trailing
## behind the person carrying it ... sideways, hes not even touching it").
## THREE faults, all fixed here:
##  1. THE CART WAS TURNED A QUARTER ROUND, ALWAYS. Prop_Wagon's shafts run along
##     its own +z (tips at z +0.87, the wheels at z -2.5, measured from the
##     .gltf with tools/_d90_probe.gd). D16c/D53 set its yaw to the hauler's
##     +PI/2, so every towed cart in Bellmire rolled along SIDEWAYS beside its
##     hauler with the shafts pointing off into the street - the green-hooded
##     caravan master in Mr. E's shot exactly. Now the cart's +z points at the
##     hauler and the SHAFT TIPS are put at his hips, lifted to hand height
##     (TILT, pivoting on the axle so the wheels stay on the ground).
##  2. IT WAS A FREE BODY CHASING A TARGET: snapped only past a 5 m gap (so up
##     to 2.4 m of open air was "fine"), otherwise crawling and lerping. Now its
##     pose is DERIVED from the hauler every drawn frame, never integrated. The
##     one honest degree of freedom: its heading trails a turn (swinging in at
##     speed / TOW_LEVER, like a towed cart), clamped to TOW_LAG.
##  3. IT GRABBED THE PARK POSE ANY FRAME THE ROUTE WAS EMPTY, even between legs.
##     Parking is now an explicit STATE, entered only once the hauler has really
##     stood still PARK_AFTER s: the shafts are set down and the cart rolls back
##     a step (animated); leaving it, the hauler turns his back to the cart,
##     takes the shafts up where they lie and waits UNPARK_T s while it lifts.
## WAGON_SNAP is gone: there is no gap to snap.
const CART_TIP := Vector3(0.0, 0.08, 0.87)     # shaft tips, mesh space (unscaled)
const CART_AXLE := Vector3(0.0, 0.75, -2.5)    # wheel axle, mesh space; 0.75 = wheel radius
const CART_BODY := Vector3(0.0, 0.7, -1.6)     # the bed's middle (the tests' "is it ahead of him")
const HITCH_BACK := -0.25       # m: the shaft tips sit this far AHEAD of the hauler's centre (negative = in front), where the hands are
const TILT := 0.30              # rad: shafts lifted from the ground to hand height (about 0.9 m at the tips; the wheels stay on the ground)
const PARK_STEP := 0.5          # m: a parked cart is set down this far back, clear of his heels
const TOW_LEVER := 2.8          # m: tips to axle, the turn-trail lever
const TOW_LAG := 0.35           # rad (~20 deg): the most a cart trails a turn
const PARK_AFTER := 1.5         # s stood still before the cart is drawn up
const PARK_T := 1.2             # s: setting it down
const UNPARK_T := 0.9           # s: taking it up again, the hauler waits for it
const TOW_FAR := 8.0            # a parked cart this far from its hauler (a door, a respawn) is re-hitched at once
enum { TOW_TOWED, TOW_PARKING, TOW_PARKED, TOW_UNPARKING }
var tow_state := TOW_TOWED
var tow_hold := 0.0             # > 0: the hauler waits for its cart to re-hitch
var _tow_h := INF               # the cart's heading (= its mesh yaw: +z points at the hauler)
var _still_t := 0.0
var _tow_t := 0.0
var _tow_unh := 0.0             # the heading the hauler takes up the shafts on
var _tow_from: Array = []       # [pos, yaw, lift] where a park / re-hitch started
var _tow_lift := 1.0
var _park_at := Vector3.ZERO    # where the hauler stood when the cart was drawn up

## the cart's origin for heading h, shafts lifted `lift` (0 down .. 1 in hand),
## tips `back` m behind the hauler's centre: tips placed, axle on the ground
func _tow_pose(h: float, lift: float, back := HITCH_BACK) -> Vector3:
	var sc := cart.scale.x
	var bs := Basis.from_euler(Vector3(-TILT * lift, h, 0.0)) * sc
	var tip := bs * CART_TIP
	var ax := bs * CART_AXLE
	var f := Vector3(sin(h), 0.0, cos(h))
	var o := global_position - f * back - Vector3(tip.x, 0.0, tip.z)
	var ag := Vector2(o.x + ax.x, o.z + ax.z)
	o.y = float(town.call("height_at", ag.x, ag.y)) + CART_AXLE.y * sc - ax.y
	return o

func _put_cart(o: Vector3, yaw: float, lift: float) -> void:
	_tow_lift = lift
	cart.global_position = o
	cart.rotation = Vector3(-TILT * lift, yaw, 0.0)

## D90 test hooks: the shaft tips and the bed's middle in the world
func cart_tip() -> Vector3:
	return cart.global_transform * CART_TIP

func cart_body() -> Vector3:
	return cart.global_transform * CART_BODY

func _tow_cart(delta: float) -> void:
	if cart == null or not is_instance_valid(cart) or town == null:
		return
	var ry := rotation.y
	if inside or not visible:
		# indoors or culled: the cart stays where it stands
		if tow_state != TOW_PARKED:
			tow_state = TOW_PARKED
			_park_at = global_position
			tow_hold = 0.0
		return
	if tow_state == TOW_TOWED:
		if _tow_h == INF:
			_tow_h = ry
		if _route.is_empty() and _vs < 0.2:
			_still_t += delta
		else:
			_still_t = 0.0
		_tow_h += angle_difference(_tow_h, ry) * clampf(_vs * delta / TOW_LEVER, 0.0, 1.0)
		_tow_h = ry + clampf(angle_difference(ry, _tow_h), -TOW_LAG, TOW_LAG)
		_put_cart(_tow_pose(_tow_h, 1.0), _tow_h, 1.0)
		if _still_t >= PARK_AFTER:
			var d := CART_TIP.z * cart.scale.x + HITCH_BACK + PARK_STEP
			_park = town.call("wagon_park", self, 2, d) if town.has_method("wagon_park") else []
			if _park.is_empty():
				_park = [_tow_pose(_tow_h, 0.0, HITCH_BACK + PARK_STEP), _tow_h]
			else:
				# the park spot's origin at the right height for the shafts down
				var pa: float = _park[1]
				_park = [_tow_pose_at(_park[0], pa), pa]
			_tow_from = [cart.global_position, cart.rotation.y, _tow_lift]
			_park_at = global_position
			_tow_t = 0.0
			tow_state = TOW_PARKING
		return
	if tow_state == TOW_PARKING or tow_state == TOW_PARKED:
		var flat := Vector2(global_position.x - _park_at.x, global_position.z - _park_at.z).length()
		if not _route.is_empty() or _vs > 0.3 or flat > 0.4:
			var tgt := _tow_pose(ry, 1.0)
			if Vector2(tgt.x - cart.global_position.x, tgt.z - cart.global_position.z).length() > TOW_FAR:
				# out of a door far from where the cart stood, a respawn: re-hitch now
				_tow_h = ry
				_put_cart(tgt, ry, 1.0)
				tow_state = TOW_TOWED
				_still_t = 0.0
				return
			_tow_from = [cart.global_position, cart.rotation.y, _tow_lift]
			# the hauler turns his back to the cart and takes up the shafts
			# where they lie (they point at him); the walk off then swings the
			# cart round behind him through the clamped tow lag - it is never
			# dragged sideways or through him
			var tp := cart_tip()
			var bd := cart_body()
			_tow_unh = atan2(tp.x - bd.x, tp.z - bd.z)
			_tow_t = 0.0
			_park_at = global_position
			tow_state = TOW_UNPARKING
			tow_hold = UNPARK_T
			return
		if tow_state == TOW_PARKING:
			_tow_t += delta
			var k := smoothstep(0.0, 1.0, _tow_t / PARK_T)
			_put_cart((_tow_from[0] as Vector3).lerp(_park[0], k), lerp_angle(float(_tow_from[1]), float(_park[1]), k), lerpf(float(_tow_from[2]), 0.0, k))
			if _tow_t >= PARK_T:
				tow_state = TOW_PARKED
		return
	# TOW_UNPARKING: the shafts come up and the cart rolls in behind him
	if Vector2(global_position.x - _park_at.x, global_position.z - _park_at.z).length() > 0.3:
		# something stronger than the hold is moving him (a raid's flight, a
		# shove): the cart is hitched NOW, behind him, rather than dragged
		# sideways through the swing
		_tow_h = ry
		_put_cart(_tow_pose(ry, 1.0), ry, 1.0)
		tow_state = TOW_TOWED
		tow_hold = 0.0
		_still_t = 0.0
		return
	_tow_t += delta
	var k2 := smoothstep(0.0, 1.0, _tow_t / UNPARK_T)
	_put_cart((_tow_from[0] as Vector3).lerp(_tow_pose(_tow_unh, 1.0), k2), lerp_angle(float(_tow_from[1]), _tow_unh, k2), lerpf(float(_tow_from[2]), 1.0, k2))
	if _tow_t >= UNPARK_T:
		_tow_h = _tow_unh
		tow_state = TOW_TOWED
		tow_hold = 0.0
		_still_t = 0.0

## a park spot's origin (from town.wagon_park) set on the ground, shafts down
func _tow_pose_at(o: Vector3, yaw: float) -> Vector3:
	var sc := cart.scale.x
	var ax := Basis.from_euler(Vector3(0.0, yaw, 0.0)) * sc * CART_AXLE
	o.y = float(town.call("height_at", o.x + ax.x, o.z + ax.z)) + CART_AXLE.y * sc - ax.y
	return o

func _physics_process(delta: float) -> void:
	# SV-207-G: a felled body is fully frozen - no wagon push, no shared
	# crowd shove, no route step. Keeps corpses from sliding across the
	# square during the 25 s pre-queue_free window. (SV-191-X.)
	if _dead_body:
		move_dir = Vector3.ZERO
		_route = []
		return
	# D16c: a wagon is not in the navmesh - one rolling into someone (walking
	# or stood still) shoves them aside; never a foot inside a wagon.
	# T3 FPS: stationary folk (_vs < 0.01) skip the per-frame shove query;
	# a 10-tick fallback catches the rare parked-on-top edge case.
	if town != null and not inside and visible and town.has_method("off_wagons"):
		if _vs >= 0.01 or _phys_n % 10 == 0:
			var wq: Vector3 = town.call("off_wagons", global_position, self)
			if wq != global_position:
				global_position = town.call("keep_walkable", wq)
	_phys_n += 1
	# SV-214-F: soft person-on-person separation. Townsfolk are Node3D (not
	# CharacterBody3D) so there is no physics collider - Mr E's retest
	# showed figures walking inside each other. A full CharacterBody3D
	# re-architecture is too big a swing pre-launch, so this is a cheap
	if _sep_vel.length_squared() > 0.0004 and not _dead_body:
		if _sep_vel.length() > 2.2:
			_sep_vel = _sep_vel.normalized() * 2.2
		global_position += _sep_vel * delta
		_sep_vel = _sep_vel.move_toward(Vector3.ZERO, 9.0 * delta)
	# separation pass: every 20 physics ticks (~3 Hz), for anyone within
	# SOFT_SEP_RADIUS and visible, apply a horizontal nudge of 1/3 the
	# overlap. Camera-distance gated so it runs only in the near band
	# (lod == 0 or 1) where overlaps actually read on screen.
	# FX-3: only pure idlers get separated. A body that is routing or posted (stay) was being
	# shoved every pass inside crowds and fighting its own route (watchdog re-routes, nobody leaving
	# the square). Walkers still push idlers off THEIR path because the idler runs the pass.
	# Mr E 15 Dec: two heroes walked through each other (one coming out of the dungeon). Heroes are pushed apart
	# even while routing or standing a post - the nudge is small and only at < 0.9 m.
	if visible and not _dead_body and lod <= 1 and ((not stay and _route.is_empty()) or self is HeroBody) and not inside \
			and (_phys_n + (get_instance_id() & 3)) % SOFT_SEP_EVERY == 0 and town != null:
		_soft_separation_pass()
	# SV-206-P: non-combatant townsfolk flee to the market square under a
	# bits_summon raid instead of standing at the docks / fishing / hauling.
	# Combat roles (guard, chief, Commander, bandit) stay on their posts; the
	# rest route back toward the square once every ~90 ticks so we don't spam
	# route recomputes. Hero bodies have their own SV-205-I RTB path.
	if town != null and not (self is HeroBody) and visible and _phys_n % 90 == 0:
		var _r = town.get("raids")
		if _r != null and bool(_r.get("_bits_summon_active")) and role != "guard" \
				and role != "chief" and role != "bandit" and notable_title != "Commander of the Guards":
			var _mp: Vector3 = town.get("_market_pos")
			if _mp != Vector3.ZERO and global_position.distance_to(_mp) > 20.0 and route_slot():
				var _route_try: Array = town.call("route", global_position, _mp) if town.has_method("route") else []
				if not _route_try.is_empty():
					_route = _route_try
					stay = false
	if lod == 1 and _anim and visible:
		_anim.advance(delta)            # D50: the 60-120 m band poses every tick (smooth)
	if lod > 0:
		_lod_acc += delta
		_lod_n += 1
		if _lod_n < LOD_TICKS[lod]:
			return
		_lod_n = 0
		delta = _lod_acc
		_lod_acc = 0.0
		if lod >= 2 and _anim and visible:
			_anim.advance(delta)
	steps += 1
	if town != null:
		_try_cast(delta)
		_cry(delta)
		_voice(delta)
	if town != null and not inside and visible and town.has_method("off_wagons"):
		# on a route, twice a second: a waypoint under a parked wagon is moved
		# beside it, a leg across one goes round its corner (the navmesh does
		# not know the wagons). Not the door leg - that is a step indoors.
		_wag_t -= delta
		if _wag_t <= 0.0 and not _route.is_empty() and not (_route.size() == 1 and _enter_at != Vector3.ZERO):
			_wag_t = 0.5
			var ww: Array = town.call("wagon_way", global_position, _route[0], self)
			if not ww.is_empty():
				wag_detours += 1
				if ww[0] == "under":
					_route[0] = ww[1]
				elif _route.size() < 400:
					_route.insert(0, ww[1])
	# D90: a hauler leaving a park waits while its cart swings back in behind
	# it (the re-hitch), so the cart is never left sideways while they walk off
	if tow_hold > 0.0:
		tow_hold -= delta
		move_dir = Vector3.ZERO
		rotation.y = _tow_unh       # turned to the shafts, back to the cart
		return
	if _route_presync and funnel_fix and town != null:
		_resync_route()
	if leader != null and town != null:
		_follow(delta)
		return
	if town == null:
		return
	if _civic_flee():
		return
	if stay:
		_posted(delta)
		return
	if _route.is_empty():
		move_dir = Vector3.ZERO
		_wd_at = Vector3.INF
		_wd_n = 0
		if not inside and visible:
			if _seated(delta):
				return
			_idle_acts(delta)
		if _maybe_gather():
			return
		if _maybe_errand():
			return
		_wait -= delta
		if _wait <= 0.0:
			if inside:
				# step back out through the door - FROM the door: the inside
				# point sits within the walls, and a path from there cut
				# straight through the house to the nearest open ground
				inside = false
				visible = true
				if _door_out != Vector3.ZERO:
					global_position = town.call("door_emerge", _door_out, self)    # D91d: not all on one spot
			var dest: Vector3 = _next_trip()
			# D44b: a generated stop point can sit inside a footprint in the
			# dense south-market overlap (the (52,-88.6) hotspot) - route to the
			# walkable point beside it so a body does not stand embedded on
			# arrival (what the walk audit counts). No-op when dest is already
			# clear; the door/interior leg still runs from here via _enter_at.
			if not (town.call("solid_at", dest, 0.0) as Array).is_empty():
				dest = town.call("keep_walkable", dest)
			_door_out = dest if _enter_at != Vector3.ZERO else Vector3.ZERO
			_route = town.call("route", global_position, dest)
			if _enter_at != Vector3.ZERO:
				# D1: in only through the door - if the street does not reach
				# it, wait outside rather than walk through the walls
				var end: Vector3 = _route.back() if not _route.is_empty() else global_position
				if Vector2(end.x - dest.x, end.z - dest.z).length() > 1.0:
					_enter_at = Vector3.ZERO
					_door_out = Vector3.ZERO
				else:
					_route.append(_enter_at)
			if _route.is_empty():
				_wait = 3.0
		return
	var tgt: Vector3 = _route[0]
	var to: Vector3 = tgt - global_position
	to.y = 0.0
	if _sat:
		# D17c: called away while sitting (a raid's flight): up and off
		_sat = false
		_release_seat()
	# D1: the last leg, door -> just inside, is the only one off the walkable
	# ground; corners are taken tight (0.9 m cut through house corners)
	var door_leg: bool = _route.size() == 1 and _enter_at != Vector3.ZERO
	if door_leg and to.length() > 3.0:
		# D6b: a door leg is a step or two. Far from the door (the waypoints
		# before it were given up as stuck) walk the street back to the door
		# first - once; then leave the house be rather than cut through walls
		_route.clear()
		if _door_out != Vector3.ZERO and _door_retry < 1:
			_door_retry += 1
			_route = town.call("route", global_position, _door_out)
			var end: Vector3 = _route.back() if not _route.is_empty() else global_position
			if Vector2(end.x - _door_out.x, end.z - _door_out.z).length() <= 1.0:
				_route.append(_enter_at)
				return
			_route.clear()
		_enter_at = Vector3.ZERO
		_door_out = Vector3.ZERO
		_door_retry = 0
		_wait = randf_range(2.0, 5.0)
		return
	if to.length() < (0.9 if _route.size() == 1 else 0.45):
		_stuck_t = 0.0
		_best_d = INF
		_prog_t = 0.0
		_rerouted = 0
		_route.remove_at(0)
		if lod > 0 and not _route.is_empty():
			_lod_acc += delta       # D7: no step was taken - the far walker keeps the time
		if _route.is_empty():
			Rig.play(_anim, "Idle")
			_door_retry = 0
			if _seat_i >= 0:
				_sit()
				return
			if _enter_at != Vector3.ZERO:
				# through the door and gone: a while indoors
				inside = true
				visible = false
				var dwell: float = _linger if _linger > 0.0 else randf_range(18.0, 45.0)
				# D54: cap the DAYTIME stay so a pane following them does not lose
				# them for good; the night sleep (a long _linger set in _next_trip)
				# is left alone - the town is meant to be abed then.
				var eco2 = town.get("economy") if town else null
				var night: bool = eco2 != null and eco2.has_method("is_night") and bool(eco2.call("is_night"))
				if not night:
					dwell = minf(dwell, randf_range(INDOOR_MIN, INDOOR_MAX))
				_wait = dwell
			else:
				_wait = _linger if _linger > 0.0 else randf_range(5.0, 14.0)
				if not _at_job:
					_maybe_sit()
		return
	var dir: Vector3 = to.normalized()
	_wobble += delta * 1.7
	dir = (dir + Vector3(sin(_wobble), 0.0, cos(_wobble * 0.8)) * sway).normalized()
	var was := global_position
	# never past the waypoint: a far body steps seldom and long, and overshooting sent it back and
	# forth over the same spot for ever (the fleeing crowd shaking during raids)
	var p: Vector3 = global_position + dir * minf(_step_v() * delta, to.length())
	# (D17c: the last step onto a seat is off the walkable ground too)
	var seat_leg: bool = _route.size() == 1 and _seat_i >= 0
	var ghost_leg: bool = _ghost_last != Vector3.INF and _route.has(_ghost_last)
	if door_leg or seat_leg or ghost_leg:
		# (D14: brushing out of a pocket between props - see _escape_route)
		p.y = float(town.call("height_at", p.x, p.z))
		_dbg_leg = 1 if door_leg else (2 if seat_leg else 3)
	else:
		_ghost_last = Vector3.INF
		_dbg_leg = 0
		# room for each other, and never a foot inside anything solid
		# (D16a: crowd_push is a velocity - separation plus a sidestep to
		# pass whoever is in the way ahead)
		# never shoved harder than they walk, or the step reverses tick after tick (the jitter)
		p += ((town.call("crowd_push", self, dir) as Vector3) * delta).limit_length(_step_v() * minf(delta, 0.05) * 0.9)
		var want := p
		p = town.call("keep_walkable", p)
		if Vector2(p.x - want.x, p.z - want.z).length() > 0.005:
			# D14: pressed against a prop (a crate, a bench, a fence end) the
			# push-out only hands the foot back - step round it instead
			if to.length() <= maxf(_step_v() * delta, 0.6) + 0.3:
				# the waypoint itself is against the wall and within this step: this is as near as feet
				# get. A slide here threw them past it and back, over and over (the fleeing crowd shaking)
				_route[0] = p
			else:
				p = _slide_round(was, dir, _step_v() * delta, p)
	# D44b: never COMMIT a foot the walk audit (_solid_footprints: props +
	# houses) would read as inside one. keep_walkable + _slide_round can fail to
	# clear the dense south-market overlap, and a ghost brush or crowd nudge can
	# cut a footprint corner; carrying that inside foot frame-to-frame via `was`
	# is what left a stray 1/17k. Snap instead to the navmesh - it is baked by
	# carving the SAME footprints, so its nearest point is walkable by
	# construction. The door/seat legs legitimately end inside a house/at a seat
	# (the audit skips them by endpoint), so exclude those; hold at the last
	# spot only if the nav map is not ready yet.
	if not door_leg and not seat_leg and not (town.call("solid_at", p, 0.0) as Array).is_empty():
		var nav2 = town.get("nav")
		if nav2 != null and nav2.ready_ok:
			var q2: Vector3 = nav2.closest(p)
			p = q2 if (town.call("solid_at", q2, 0.0) as Array).is_empty() else was
		else:
			p = was
	global_position = p
	move_dir = dir
	# turn over a few frames: a heading that changes every tick no longer shakes the body
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-12.0 * delta))
	Rig.play(_anim, "Walking_A")
	# D16b: on a route but the feet went under WD_MIN in WD_WINDOW s (pinned
	# in a crowd, wedged on a prop, or the skip / re-route below going round
	# in a circle): close enough is there, else re-path, else step aside
	if not watchdog:
		pass
	elif _wd_at == Vector3.INF:
		_wd_at = p
		_wd_t = 0.0
	else:
		_wd_t += delta
		if _wd_t >= WD_WINDOW:
			var moved := Vector2(p.x - _wd_at.x, p.z - _wd_at.z).length()
			_wd_t = 0.0
			_wd_at = p
			if moved < WD_MIN:
				wd_fires += 1
				if _unstick(dir):
					return
			else:
				_wd_n = 0
	# a waypoint that cannot be reached (off the ground, behind a crowd):
	# after a moment give it up and take the next
	if Vector2(p.x - was.x, p.z - was.z).length() < _step_v() * delta * 0.3:
		_stuck_t += delta
		# a corner the walls will not let a foot onto: close enough is there
		if to.length() < 1.2 and _route.size() > 1:
			_stuck_t = 0.0
			_route.remove_at(0)
		elif _stuck_t > 1.2:
			# D14: not just skip the waypoint (the next one lies past the same
			# prop) - hand it to the re-route below
			_stuck_t = 0.0
			_prog_t = 3.0
	else:
		_stuck_t = maxf(_stuck_t - delta, 0.0)
	# D14: feet that move but get no nearer (a prop's push-out and the step
	# cancelling each other) are stuck too: re-route once, then skip it
	var d_now := Vector2(tgt.x - p.x, tgt.z - p.z).length()
	if tgt != _best_tgt:
		_best_tgt = tgt
		_best_d = d_now
		_prog_t = 0.0
	elif d_now < _best_d - 0.2:
		_best_d = d_now
		_prog_t = 0.0
		_slide_side = 0.0
	else:
		_prog_t += delta
		if _prog_t > 2.5 and not _route.is_empty():
			_prog_t = 0.0
			_best_d = INF
			# D44c: the LAST leg of an open-ground trip, already within a body or
			# two of the spot and getting no nearer (someone stands on it and the
			# crowd push holds this walker off). Re-routing to the same spot only
			# brings it back here - the escape route's first step resets the
			# re-route count, so it looped for good (the townwalk STUCK_EX at
			# (74,-63.5)). Near enough is there, as the watchdog's close branch.
			if _route.size() == 1 and _enter_at == Vector3.ZERO and _seat_i < 0 and d_now < ARRIVE_CROWDED:
				wd_close += 1
				crowd_arrivals += 1
				_route.clear()
				_rerouted = 0
				Rig.play(_anim, "Idle")
				_wait = _linger if _linger > 0.0 else randf_range(5.0, 14.0)
				return
			_slide_side = -_slide_side if _slide_side != 0.0 else 1.0
			if _rerouted < 1 and _enter_at == Vector3.ZERO:
				_rerouted += 1
				reroutes += 1
				var goal: Vector3 = _route.back()
				var nr: Array = _escape_route(goal)
				if nr.is_empty():
					nr = town.call("route", global_position, goal)
				if not nr.is_empty():
					_route = nr
					return
			_rerouted = 0
			_route.remove_at(0)

func _nav_unsynced() -> bool:
	if town == null:
		return false
	var n = town.get("nav")
	return n != null and not bool(n.call("synced"))

## D16d: the navmesh is in the map now - walk the same trip on it instead of the
## pre-sync road-hex route (a door trip keeps its last step indoors)
func _resync_route() -> void:
	if _nav_unsynced():
		return
	_route_presync = false
	if _route.is_empty():
		return
	var door := _enter_at != Vector3.ZERO and _door_out != Vector3.ZERO
	var goal: Vector3 = _door_out if door else _route.back()
	var nr: Array = town.call("route", global_position, goal)
	if nr.is_empty():
		return
	if door:
		var end: Vector3 = nr.back()
		if Vector2(end.x - goal.x, end.z - goal.z).length() > 1.0:
			return
		nr.append(_enter_at)
	_route = nr
	presync_reroutes += 1
	_best_tgt = Vector3.INF
	_prog_t = 0.0
	_stuck_t = 0.0

## D16b: what the watchdog does with a walker that has not moved in
## WD_WINDOW s. True when the route changed (the caller stops this step).
func _unstick(dir: Vector3) -> bool:
	_wd_n += 1
	var here := global_position
	var door := _enter_at != Vector3.ZERO
	var goal: Vector3 = _route.back()
	var end_at: Vector3 = _door_out if door and _door_out != Vector3.ZERO else goal
	var to_end := Vector2(end_at.x - here.x, end_at.z - here.z).length()
	_best_tgt = Vector3.INF
	_prog_t = 0.0
	_stuck_t = 0.0
	# someone is standing on the very spot: near enough is there
	if to_end < (1.5 if door else 2.5):
		wd_close += 1
		if door:
			_route = [_enter_at]
			return true
		_route.clear()
		Rig.play(_anim, "Idle")
		_door_retry = 0
		_wait = _linger if _linger > 0.0 else randf_range(5.0, 14.0)
		return true
	if _wd_n == 2:
		# step aside (a body's width off the line, either hand, or back the
		# way it came) onto free walkable ground, then on along the route
		var side := Vector3(-dir.z, 0.0, dir.x)
		if _slide_side < 0.0:
			side = -side
		# (either hand first, then round the clock; a body's width, then half)
		for k in 16:
			var ang: float = [PI * 0.5, -PI * 0.5, PI * 0.75, -PI * 0.75, PI * 0.25, -PI * 0.25, PI, 0.0][k % 8]
			var c: Vector3 = here + side.rotated(Vector3.UP, ang - PI * 0.5) * (0.8 if k < 8 else 0.45)
			var kw: Vector3 = town.call("keep_walkable", c)
			if Vector2(kw.x - c.x, kw.z - c.z).length() > 0.05:
				continue
			if not (town.call("solid_at", c, 0.17) as Array).is_empty():
				continue
			c.y = float(town.call("height_at", c.x, c.z))
			wd_nudges += 1
			_route.push_front(c)
			return true
		# nowhere free to step: brush out past the props' edges to the mesh
		if not door:
			var gr := _flood_out(end_at, 0.02)
			if not gr.is_empty():
				_ghost_last = gr[_ghost_n_of]
				wd_nudges += 1
				_route = gr
				return true
	if _wd_n >= 3 and rank < 0 and role != "caravan":
		# three tries and still pinned: let this trip go, try another later
		# (a hero on an errand and a caravan, whose trip IS the errand, keep on)
		wd_giveups += 1
		_route.clear()
		_enter_at = Vector3.ZERO
		_door_out = Vector3.ZERO
		_door_retry = 0
		Rig.play(_anim, "Idle")
		_wait = randf_range(2.0, 5.0)
		return true
	# a fresh path from where the feet are (out of a prop pocket first)
	var nr: Array = []
	if not door:
		nr = _escape_route(end_at)
	if nr.is_empty():
		nr = town.call("route", here, end_at)
	if nr.is_empty():
		return false
	if door:
		nr.append(_enter_at)
	wd_repaths += 1
	if _wd_n >= 3:
		_wd_n = 1           # a hero on an errand keeps trying
	_route = nr
	return true

## D14: a walker caught in a pocket between props (a yard's fence and its
## tables) is off the navmesh, and a path from there starts at the nearest
## walkable point - often across the fence. Find the nearest walkable point
## a straight step can reach, and go from there.
func _escape_route(goal: Vector3) -> Array:
	# first a foot's width clear of every solid; failing that (wedged between
	# a fence and a stool) brush past the props' edges for that short stretch
	var r := _flood_out(goal, 0.17)
	if r.is_empty():
		r = _flood_out(goal, 0.02)
		if not r.is_empty():
			_ghost_last = r[_ghost_n_of]
	return r

var _ghost_last := Vector3.INF

var _dbg_leg := 0
var _ghost_n_of := 0

func _flood_out(goal: Vector3, margin: float) -> Array:
	var nav = town.get("nav")
	if nav == null or not nav.ready_ok:
		return []
	var here := global_position
	var c0: Vector3 = nav.closest(here)
	if Vector2(c0.x - here.x, c0.z - here.z).length() < 0.4 and bool(town.call("_clear_line", here, c0)):
		return []
	# a small flood over free ground (a foot's width clear of every solid),
	# 0.35 m steps, out to the first cell that is on the walkable mesh
	const STEP := 0.35
	var start := Vector2i(0, 0)
	var prev := {start: start}
	var q: Array[Vector2i] = [start]
	var found := Vector2i(9999, 9999)
	var head := 0
	while head < q.size() and head < 2500:
		var c: Vector2i = q[head]
		head += 1
		var w := here + Vector3(c.x * STEP, 0.0, c.y * STEP)
		if c != start:
			var nc: Vector3 = nav.closest(w)
			if Vector2(nc.x - w.x, nc.z - w.z).length() < 0.2:
				found = c
				break
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var nn: Vector2i = c + n
			if prev.has(nn) or absi(nn.x) > 30 or absi(nn.y) > 30:
				continue
			var wp := here + Vector3(nn.x * STEP, 0.0, nn.y * STEP)
			if not (town.call("solid_at", wp, margin) as Array).is_empty():
				continue
			prev[nn] = c
			q.append(nn)
	if found.x == 9999:
		return []
	var chain: Array = []
	var cur := found
	while cur != start:
		var wp2 := here + Vector3(cur.x * STEP, 0.0, cur.y * STEP)
		wp2.y = float(town.call("height_at", wp2.x, wp2.z))
		chain.push_front(wp2)
		cur = prev[cur]
	var r: Array = town.call("route", chain.back(), goal)
	if r.is_empty():
		return []
	_ghost_n_of = chain.size() - 1
	return chain + r

## D14: the first free step round whatever the foot met, turning a little
## more each try, on the side chosen last time (toward the target first)
func _slide_round(was: Vector3, dir: Vector3, step: float, fallback: Vector3) -> Vector3:
	step = maxf(step, 0.02)
	if _slide_side == 0.0:
		var r: Array = town.call("solid_at", fallback, 0.6)
		var side := 1.0
		if not r.is_empty():
			var c: Vector2 = r[0]
			var off := Vector2(was.x - c.x, was.z - c.y)
			# turn away from the prop's middle
			side = 1.0 if (dir.x * off.y - dir.z * off.x) < 0.0 else -1.0
		_slide_side = side
	slides += 1
	for a in [0.6, 1.0, 1.4, 1.8, 2.3]:
		for sgn in [_slide_side, -_slide_side]:
			var c2: Vector3 = was + dir.rotated(Vector3.UP, a * sgn) * step
			if (town.call("solid_at", c2, 0.155) as Array).is_empty():
				if sgn != _slide_side:
					_slide_side = sgn
				c2.y = float(town.call("height_at", c2.x, c2.z))
				return c2
	return fallback

## ---- HD: somebody at a post is not a statue. Guards shift their weight,
## look up and down the street and pace a step or two; stallholders reach for
## their wares and turn to passers-by. All of it stays on their own spot and
## off anything solid (the town's navmesh says where a step may land).
const POST_GESTURES := ["Interact", "Use_Item", "PickUp", "Idle_B", "Interact", "Interact"]
var _post_at := Vector3.INF
var _post_t := randf_range(2.0, 9.0)
var _gest_t := 0.0
var _pace: Array = []
var _look := 0.0

func _posted(delta: float) -> void:
	if inside or not visible:
		return
	# a fisher on a dock stays put: a pace there walked them off the planks
	for c in get_children():
		if c is Angler:
			return
	# only in Bellmire itself: underground (and in raids) the fight owns the body
	if town.get("nav") == null or (town.get("raids") != null and bool(town.get("raids").get("_live"))):
		return
	if _post_at == Vector3.INF:
		_post_at = global_position
		_look = face_yaw
	if not _pace.is_empty():
		var tgt: Vector3 = _pace[0]
		var to := tgt - global_position
		to.y = 0.0
		if to.length() < 0.12:
			_pace.remove_at(0)
			if _pace.is_empty():
				Rig.play(_anim, "Idle")
			return
		var p := global_position + to.normalized() * minf(to.length(), speed * pace * 0.55 * delta)
		p.y = float(town.call("height_at", p.x, p.z))
		global_position = p
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(delta * 8.0, 1.0))
		Rig.play(_anim, "Walking_A")
		return
	rotation.y = lerp_angle(rotation.y, _look, minf(delta * 2.5, 1.0))
	if _gest_t > 0.0:
		_gest_t -= delta
		if _gest_t <= 0.0:
			Rig.play(_anim, "Idle")
		return
	_post_t -= delta
	if _post_t > 0.0:
		return
	_post_t = randf_range(5.0, 13.0)
	var roll := randf()
	if JOB_ANIMS.has(role):
		# D17c: a keeper at the job works it - mostly the trade's own motions,
		# now and then a look along the street; seldom a pace
		# round three: the next motion follows the last - they stood still two thirds of the time
		_post_t = randf_range(0.15, 0.7)
		roll = 0.8 if roll < 0.85 else 0.5
		# whoever keeps a stall or a counter talks to the one in front of it
		if role in KEEPERS and randf() < 0.35:
			var near := _neighbour(3.2)
			if near != null:
				var d := near.global_position - global_position
				_look = atan2(d.x, d.z)
				Rig.play(_anim, "Idle_Talk")
				_gest_t = randf_range(3.0, 6.0)
				acts["chat"] = int(acts.get("chat", 0)) + 1
				return
	var reach := 1.6
	var pace_p := 0.35
	if role == "guard":          # a watchman walks his beat
		reach = 4.5
		pace_p = 0.75
		_post_t = randf_range(1.0, 3.5)
	if roll < pace_p:
		# a step or two along the post and back
		var side := Vector3(cos(face_yaw), 0.0, -sin(face_yaw)) * randf_range(-reach, reach)
		var tgt := _post_at + side
		var nv = town.get("nav")
		if nv == null or (nv.closest(tgt) as Vector3).distance_to(Vector3(tgt.x, 0, tgt.z)) < 0.25:
			_pace = [tgt, _post_at]
			_look = face_yaw
			return
	if roll < 0.7:
		# look along the street, or at whoever is passing
		_look = face_yaw + randf_range(-1.1, 1.1)
		return
	var gl: Array = JOB_ANIMS.get(role, POST_GESTURES)
	var g: String = gl[randi() % gl.size()]
	if _anim and _anim.has_animation(g):
		Rig.play(_anim, g)
		_gest_t = randf_range(3.5, 7.0) if Rig.loops(g) else minf(_anim.get_animation(g).length, 3.5)
		if gl != POST_GESTURES:
			acts["job"] = int(acts.get("job", 0)) + 1

## D6: name this body as one of Bellmire's own (works before or after _ready).
## Mr. E's rule: a notable's name is BOLD and legible from the stream cam - the same
## tier of visibility as viewer heroes / NPC adventurers, but in a warm cream colour
## so they read as named townsfolk (E3PO, the chief, shopkeepers) distinct from heroes.
func make_notable(nm: String, title: String) -> void:
	person_name = nm
	notable_title = title
	if _tag != null:
		_tag.text = "%s\n%s" % [nm, title]
		_tag.modulate = Color(1.0, 0.90, 0.60)
		_tag.outline_modulate = Color(0.0, 0.0, 0.0, 1.0)
		_tag.outline_size = 16
		_tag.font_size = 68
		_tag.pixel_size = 0.010
		_tag.visible = true
		_tag.visibility_range_end = 0.0           # always on, Mr. E wants them seen

## ---- D17c: STATE COVERAGE. What a body does where it stands. A worker at
## the job (posted keepers, and walkers who work their yard out of doors) works
## it in the trade's own motions: the smith at the hammer, a farmer at the hoe
## and the baskets, woodcutters and miners swinging, the stall's keeper with
## the wares and the customers. Folk lingering on the square haggle; of an
## evening at the tavern they drink and eat (KayKit has no seated eating clip:
## a mug or a bite is Use_Item, stood at the tavern's tables). A free bench,
## stool or chair near where someone stopped is sat on - often of an evening,
## now and then by day - Sit_Chair_Down into Sit_Chair_Idle, up again with
## Sit_Chair_StandUp. `job_out = 0` / `sit_ok = false` give the old town.
const JOB_ANIMS := {
	"smith": ["Hammering", "Hammering", "Hammer", "Working_A", "PickUp"],
	"blacksmith": ["Hammering", "Hammering", "Hammer", "Working_A", "PickUp"],
	"armorer": ["Hammering", "Working_B", "Work_B", "Interact"],
	"farmer": ["Digging", "Dig", "PickUp", "Digging", "Use_Item"],
	"miller": ["PickUp", "Working_C", "Work_C", "Interact"],
	"lumberjack": ["Chopping", "Chopping", "Chop", "Sawing", "PickUp"],
	"miner": ["Pickaxing", "Pickaxing", "Pickaxe", "Digging", "PickUp"],
	"fletcher": ["Working_C", "Use_Item", "1H_Ranged_Reload", "Holding_B"],
	"merchant": ["Interact", "Holding_A", "Use_Item", "PickUp"],
	"trader": ["Interact", "Holding_B", "Use_Item", "PickUp"],
	"store": ["Interact", "Holding_A", "PickUp", "Use_Item"],
	"apothecary": ["Working_B", "Use_Item", "Interact", "Holding_C"],
	"tavern": ["Use_Item", "Interact", "Working_A"],
	"innkeeper": ["Use_Item", "Interact", "Working_A"],
	"baker": ["Working_A", "Working_C", "Use_Item", "Interact"],
	"washer": ["Work_B", "PickUp", "Working_B", "PickUp"],
}
const KEEPERS := ["merchant", "trader", "store", "apothecary", "tavern", "innkeeper", "baker", "fletcher"]
const NO_SIT := ["caravan", "carter", "bandit", "guard", "watch", "crier", "priest"]
static var job_out := 0.5
static var market_off := false     # D20a: tools/_d20a_test.gd --old turns the errands off
static var sit_ok := true
static var acts := {}                 # kind -> count (tools/_d17c_test.gd)
var _at_job := false
## (a day here is 90 s: a walk across town is hours, so an evening's errand
## is remembered by why it was made, not by the clock on arrival)
var _eve_drink := false
var _market_errand := false     # D20a: on a midday errand to the market
var _mkt_done := false          # D20a: already shopped today (reset each night)
var _tav_done := false          # D20a: already took the evening tavern today
var _mkt_at := randf_range(10.5, 14.5)   # D20a: this body's own market hour
var _tav_at := randf_range(15.0, 17.0)   # D20a: this body's own tavern hour (after the shift)
var _seat_i := -1
var _sat := false
# D20b: a body fleeing a raid for cover, and a body gone to the festival. The
# flee runs (the D17b gait picks the run clip from the real speed via _flee_k).
var _fleeing := false
## D44c: where the flight's route ends (the nav point by the refuge door; INF = none)
var _flee_end := Vector3.INF
var _at_fest := false
## D63.3: a festival act per body, and the clips that play it (all KayKit adventurer clips)
var _fest_act := ""
const FEST_ACTS := {
	"dance": ["Jump_Full_Short", "Cheer", "Jump_Full_Short", "Spellcast_Raise", "Jump_Full_Short"],
	"drink": ["Use_Item", "Use_Item", "Cheer", "Spellcast_Raise"],
	"haggle": ["Interact", "PickUp", "Interact", "Use_Item"],
	"cheer": ["Cheer", "Spellcast_Raise", "Cheer", "Interact"],
}
func _pick_fest_act() -> String:
	var r := randf()
	if r < 0.30:
		return "dance"
	if r < 0.55:
		return "drink"
	if r < 0.75:
		return "haggle"
	return "cheer"
var _flee_k := 1.0
static var fled := 0             # tools/_d20b_test.gd
static var gathered := 0
var _seat_for := 0.0
var _act_t := randf_range(2.0, 6.0)

func _maybe_sit() -> void:
	if not sit_ok or rank >= 0 or role in NO_SIT or leader != null or cart != null \
			or not shout_lines.is_empty() or not town.has_method("free_seat"):
		return
	var eco = town.get("economy")
	var h: float = eco.hour() if eco != null else 12.0
	var eve := h >= 17.0 or h < 1.0 or _eve_drink
	if randf() > (0.55 if eve else 0.2):
		return
	var i: int = town.call("free_seat", global_position, 16.0 if eve else 9.0)
	if i < 0:
		return
	var s: Dictionary = (town.get("seats") as Array)[i]
	var sp: Vector3 = s["p"]
	var app: Vector3 = sp + (s["f"] as Vector3) * 0.75
	var r: Array = town.call("route", global_position, app)
	if r.is_empty():
		return
	var end: Vector3 = r.back()
	if Vector2(end.x - app.x, end.z - app.z).length() > 1.0:
		return
	s["by"] = get_instance_id()
	_seat_i = i
	_seat_for = maxf(_wait, randf_range(20.0, 45.0) if eve else randf_range(10.0, 22.0))
	r.append(sp)
	_route = r

func _sit() -> void:
	var seats: Array = town.get("seats")
	if _seat_i < 0 or _seat_i >= seats.size():
		_seat_i = -1
		return
	var s: Dictionary = seats[_seat_i]
	var sp: Vector3 = s["p"]
	if Vector2(sp.x - global_position.x, sp.z - global_position.z).length() > 1.3:
		_release_seat()           # sent somewhere else on the way (a flight)
		_wait = randf_range(2.0, 5.0)
		return
	var f: Vector3 = s["f"]
	# the KayKit sit puts the hips 0.35 m behind the feet: the root goes that
	# far forward of the seat so the hips land on the plank (tools/_d17c_fit.gd)
	global_position = sp + f * 0.35
	rotation.y = atan2(f.x, f.z)
	_sat = true
	_wait = _seat_for
	if _anim:
		_anim.set_meta("rig_move", false)
		_anim.set_meta("rig_loop", "Sit_Chair_Idle")
		Rig.play(_anim, "Sit_Chair_Down", 0.25)
	acts["sit"] = int(acts.get("sit", 0)) + 1

func _release_seat() -> void:
	var seats: Array = town.get("seats") if town != null else []
	if _seat_i >= 0 and _seat_i < seats.size() and int(seats[_seat_i]["by"]) == get_instance_id():
		seats[_seat_i]["by"] = 0
	_seat_i = -1

## sitting: true while this frame is the getting-up (the next trip waits on it)
func _seated(delta: float) -> bool:
	if _seat_i >= 0 and not _sat:
		_release_seat()           # the walk there ended some other way
	if not _sat:
		return false
	if _wait > delta:
		return false
	_sat = false
	_release_seat()
	if _anim:
		_anim.set_meta("rig_loop", Rig.idle_of(_anim))
		Rig.play(_anim, "Sit_Chair_StandUp", 0.15)
	_wait = 1.6
	return true

## lingering out of doors: the job's motions, haggling at the market, a mug
## or a bite at the tavern of an evening
func _neighbour(reach: float) -> Node3D:
	for o in town.people:
		if o != self and is_instance_valid(o) and o.visible and not o.inside and o._route.is_empty() \
				and global_position.distance_squared_to(o.global_position) < reach * reach:
			return o
	return null

func _idle_acts(delta: float) -> void:
	if _sat or _seat_i >= 0 or rank >= 0 or leader != null or not shout_lines.is_empty() \
			or _anim == null or _wait < 1.0:
		return
	_act_t -= delta
	if _act_t > 0.0:
		return
	var cur := String(_anim.current_animation)
	if cur != "" and not Rig.loops(cur):
		_act_t = 0.5                  # a gesture still playing out
		return
	var list: Array = []
	var kind := ""
	if _at_job and JOB_ANIMS.has(role):
		list = JOB_ANIMS[role]
		kind = "job"
		_act_t = randf_range(1.0, 3.0)
	else:
		_act_t = randf_range(4.0, 9.0)
		var eco = town.get("economy")
		var h: float = eco.hour() if eco != null else 12.0
		var tv = town.get("tavern_at")
		var mk = town.get("_market_pos")
		var p := global_position
		if _at_fest and bool(town.get("festival")):
			# D63.3: what this body came to the festival to do (FEST_ACTS)
			if _fest_act == "":
				_fest_act = _pick_fest_act()
			list = FEST_ACTS.get(_fest_act, FEST_ACTS["cheer"])
			kind = "fest_" + _fest_act
			if _fest_act == "dance":
				_act_t = randf_range(1.2, 2.4)          # a dance keeps moving
		elif (h >= 17.0 or h < 1.0 or _eve_drink) and tv is Vector3 and tv != Vector3.INF \
				and Vector2(p.x - tv.x, p.z - tv.z).length() < 16.0:
			list = ["Use_Item", "Use_Item", "Cheer"]
			kind = "eat"
		elif mk is Vector3 and mk != Vector3.ZERO and Vector2(p.x - mk.x, p.z - mk.z).length() < 20.0 \
				and (_market_errand or randf() < 0.6):
			list = ["Interact", "PickUp", "Interact"]
			kind = "haggle"
		else:
			# D50: a body idling away from the market/tavern/job used to stand in a
			# dead Idle pose - "all these people just hanging out not doing anything".
			# Give it an occasional calm gesture so a standing townsperson reads alive.
			list = POST_GESTURES
			kind = "idle"
			_act_t = randf_range(5.0, 11.0)
	var g: String = list[randi() % list.size()]
	# round two: somebody standing by is someone to talk (or argue) with
	if kind == "idle" and town != null and randf() < 0.45:
		var near := _neighbour(2.6)
		if near != null:
			var d := near.global_position - global_position
			rotation.y = atan2(d.x, d.z)
			g = "Arguing" if randf() < 0.25 else "Idle_Talk"
			kind = "chat"
			_act_t = randf_range(3.0, 7.0)
	Rig.play(_anim, g)
	acts[kind] = int(acts.get(kind, 0)) + 1

## SV-207-D: safety-net hold-cap for townsfolk / hero flash. Monster has its
## own held-cap in monster.gd._tick_flash (SV-205-C / SV-207-D); townsfolk
## had none, so a hero taking back-to-back hits during a bits_summon raid
## re-armed the 0.12 s emission indefinitely and read as a glowing white
## body on stream. 0.15 s matches the Monster cap.
var _ts_flash_held_t := 0.0
const TS_FLASH_HOLD_MAX := 0.15

## D21b: parity with Monster._flash/_number so a defender hit shows at
## stream distance (a townsfolk/hero taking damage from a raider).
func _flash() -> void:
	if _mdl == null or not is_instance_valid(_mdl):
		return
	# SV-207-D: hold-cap. If we've been continuously flashing for > 0.15 s,
	# refuse to re-arm; the active _arm_flash_end timer will release the
	# emission on schedule and _ts_flash_held_t resets on _tick_flash's
	# idle branch.
	if _ts_flash_held_t >= TS_FLASH_HOLD_MAX:
		return
	# S311: hurt cry on raid hits — dormant voice files now wired
	var _now := Time.get_ticks_msec()
	if randf() < 0.4 and _now - _voice_last >= VOICE_GAP:
		_voice_last = _now
		var vk := voice_sex() + "_hurt"
		voices[vk] = int(voices.get(vk, 0)) + 1
		Sfx.at(vk, global_position + Vector3(0, 1.7, 0), -6.0)
	# D21b: in --headless the dummy renderer logs "Parameter 'material' is null"
	# when we duplicate a StandardMaterial3D with external texture refs; skip
	# the material surgery there (the flash is invisible anyway).
	if DisplayServer.get_name() == "headless":
		_flash_t = 0.12
		return
	if _flash_overlay(Color(1, 1, 1), 1.6):
		_flash_red = false
		_flash_t = 0.12
		_arm_flash_end(_flash_t)
		return
	if _flash_mats.is_empty():
		var st: Array = [_mdl]
		while not st.is_empty():
			var c: Node = st.pop_back()
			if c is MeshInstance3D and (c as MeshInstance3D).visible and not String(c.name).begins_with("eq_"):
				var mi: MeshInstance3D = c
				if mi.mesh == null:
					continue
				for i in range(mi.mesh.get_surface_count()):
					var src: Material = mi.get_active_material(i)
					if src is StandardMaterial3D:
						var d: StandardMaterial3D = src.duplicate()
						mi.set_surface_override_material(i, d)
						_flash_mats.append(d)
			for g in c.get_children():
				if not String(g.name).begins_with("eq_"):
					st.append(g)
	_flash_red = false
	for d in _flash_mats:
		var mm: StandardMaterial3D = d
		mm.emission_enabled = true
		mm.emission = Color(1, 1, 1)
		mm.emission_energy_multiplier = 1.6
	_flash_t = 0.12
	_arm_flash_end(_flash_t)

func _tick_flash(delta: float) -> void:
	if _flash_t <= 0.0:
		_ts_flash_held_t = 0.0        # SV-207-D: clear the hold-cap when flash is down
		return
	_flash_t -= delta
	_ts_flash_held_t += delta         # SV-207-D: running total across re-arms
	if _flash_t <= 0.0 or _ts_flash_held_t >= TS_FLASH_HOLD_MAX:
		_ts_flash_held_t = 0.0
		_end_flash()

## D84 "the white figures": HeroBody and Cavalry override _process without
## calling _tick_flash, so a hero or a rider hit once in a raid kept the white
## hit-flash emission (1.6, unshaded-looking) for the rest of the night - the
## "GLOWING" knight. The flash now ends on a SceneTree timer as well, which no
## subclass override, LOD skip or disabled process_mode can starve.
func _arm_flash_end(t: float) -> void:
	_flash_gen += 1
	if is_inside_tree():
		get_tree().create_timer(t + 0.05, false).timeout.connect(_flash_timeout.bind(_flash_gen))

func _flash_timeout(gen: int) -> void:
	if gen == _flash_gen and _flash_t > 0.0:
		_end_flash()

## a welded body is flashed by an overlay on its one mesh: its materials are shared with other people
var _flash_on: Array = []
func _flash_overlay(col: Color, energy: float) -> bool:
	if _mdl == null:
		return false
	var welded: Array = _mdl.find_children("Welded*", "MeshInstance3D", true, false)
	if welded.is_empty():
		return false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(col.r, col.g, col.b, clampf(energy * 0.35, 0.0, 1.0))
	for w: MeshInstance3D in welded:
		w.material_overlay = m
	_flash_on = welded
	return true

func _end_flash() -> void:
	_flash_t = 0.0
	for w in _flash_on:
		if is_instance_valid(w):
			(w as MeshInstance3D).material_overlay = null
	_flash_on = []
	for d in _flash_mats:
		var mm: StandardMaterial3D = d
		mm.emission_enabled = false
		mm.emission_energy_multiplier = 0.0

## D84 test hook: how many of this body's flash materials are still lit
func flash_lit() -> int:
	var n := 0
	for d in _flash_mats:
		if (d as StandardMaterial3D).emission_enabled:
			n += 1
	return n

func _number(amount: float, crit: bool) -> void:
	var lb := Label3D.new()
	lb.text = ("%d!" if crit else "%d") % int(round(amount))
	lb.font_size = 96 if crit else 64
	lb.pixel_size = 0.006 if Spotlight.mode != "off" else 0.01
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.outline_size = 20
	lb.outline_modulate = Color(0, 0, 0, 0.9)
	lb.modulate = Color(1.0, 0.85, 0.2) if crit else Color(1.0, 0.95, 0.9)
	lb.top_level = true
	add_child(lb)
	var p := global_position + Vector3(randf_range(-0.4, 0.4), 2.0, randf_range(-0.4, 0.4))
	lb.global_position = p
	var tw := lb.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "global_position", p + Vector3(0, 1.4, 0), 0.9).set_ease(Tween.EASE_OUT)
	tw.tween_property(lb, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(lb.queue_free)

## SV-207-G: dead-body freeze flag - gated at _physics_process top so a
## felled bandit / townsfolk / hero can't be dragged by residual _route
## waypoints or a shared crowd push. Latched by _death_fx(), unlocked only
## when the 25 s cleanup timer frees the node.
var _dead_body := false

## FX-5: shopkeepers, landmark NPCs and named notables cannot be killed - a raid or contract that
## would fell one knocks them senseless instead (raids._defender_falls). Everyone else is mortal:
## Town.bury() removes them for good and the settler drip fills the slot with a NEW person.
const IMMORTAL_ROLES := ["blacksmith", "armorer", "apothecary", "store", "tavern", "innkeeper",
	"baker", "fletcher", "miller", "chief", "priest", "healer", "smith"]
static func is_immortal(v: Townsfolk) -> bool:
	if v == null or not is_instance_valid(v):
		return false
	return v.notable_title != "" or IMMORTAL_ROLES.has(String(v.role))

## D21b.2: a defender's death reads at stream distance - a longer red flash and a
## FELLED! banner that rises and fades. Called from raids._defender_falls at the
## one real death point (after CON save / grace / KO have had their say), so a
## knock-out does not spawn one. Headless-safe: skips the material surgery in
## the dummy renderer, same as _flash.
func _death_fx() -> void:
	if _mdl == null or not is_instance_valid(_mdl):
		return
	# SV-207-G: freeze the body. Clear the route, stop wandering, zero
	# move_dir, kill any residual tow/follow. _physics_process bails on
	# _dead_body so nothing slides the corpse.
	_dead_body = true
	_route = []
	stay = true
	move_dir = Vector3.ZERO
	tow_hold = 0.0
	leader = null
	# S309: death cry on raid kills — dormant voice files now wired
	var _now := Time.get_ticks_msec()
	if _now - _voice_last >= VOICE_GAP:
		_voice_last = _now
		var vk := voice_sex() + "_death"
		voices[vk] = int(voices.get(vk, 0)) + 1
		Sfx.at(vk, global_position + Vector3(0, 1.7, 0), -4.0)
	if DisplayServer.get_name() == "headless":
		_flash_red = true
		_flash_t = 0.5
		return
	if _flash_overlay(Color(1.0, 0.12, 0.08), 2.0):
		_flash_red = true
		_flash_t = 0.5
		_arm_flash_end(_flash_t)
		return
	if _flash_mats.is_empty():
		var st: Array = [_mdl]
		while not st.is_empty():
			var c: Node = st.pop_back()
			if c is MeshInstance3D and (c as MeshInstance3D).visible and not String(c.name).begins_with("eq_"):
				var mi: MeshInstance3D = c
				if mi.mesh == null:
					continue
				for i in range(mi.mesh.get_surface_count()):
					var src: Material = mi.get_active_material(i)
					if src is StandardMaterial3D:
						var d: StandardMaterial3D = src.duplicate()
						mi.set_surface_override_material(i, d)
						_flash_mats.append(d)
			for g in c.get_children():
				if not String(g.name).begins_with("eq_"):
					st.append(g)
	_flash_red = true
	for d in _flash_mats:
		var mm: StandardMaterial3D = d
		mm.emission_enabled = true
		mm.emission = Color(1.0, 0.12, 0.08)
		mm.emission_energy_multiplier = 2.0
	_flash_t = 0.5
	_arm_flash_end(_flash_t)
	_death_label()

## The FELLED! banner. Shape mirrors _number() so the stream reads them as one
## family; bigger, red-on-black outline so it carries at pane distance.
func _death_label() -> void:
	var lb := Label3D.new()
	lb.text = "FELLED!"
	lb.font_size = 112
	lb.pixel_size = 0.006 if Spotlight.mode != "off" else 0.01
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.outline_size = 24
	lb.outline_modulate = Color(0, 0, 0, 0.95)
	lb.modulate = Color(1.0, 0.25, 0.18)
	lb.top_level = true
	add_child(lb)
	var p := global_position + Vector3(randf_range(-0.3, 0.3), 2.2, randf_range(-0.3, 0.3))
	lb.global_position = p
	var tw := lb.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "global_position", p + Vector3(0, 1.8, 0), 1.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(lb, "modulate:a", 0.0, 1.6).set_delay(0.5)
	tw.chain().tween_callback(lb.queue_free)

## ---------------------------------------------------------------- SV-214-F: soft separation
# FX-2: was radius 0.75 / push 0.33 / every 20 ticks (3 Hz) - walkers re-overlapped between
# passes and crowds read as people inside each other. Now every 6 ticks (~10 Hz, phase-staggered
# per body), radius 0.9, push 0.5. The inner loop rejects on squared distance first so the
# extra passes stay cheap (physics time was the SV-208 FPS bottleneck).
const SOFT_SEP_EVERY := 6
const SOFT_SEP_RADIUS := 0.9           # anyone closer gets nudged apart
const SOFT_SEP_PUSH_FRAC := 0.5        # share of the overlap pushed per pass
const _SOFT_SEP_R2 := SOFT_SEP_RADIUS * SOFT_SEP_RADIUS
var _sv214_collision_check_logged := false
## FX-3: window counters for [COLLISION-SUMMARY] (printed every 15 s by Town._fx_diag)
static var _SEP_OVERLAPS_SEEN := 0
static var _SEP_PUSHES_APPLIED := 0
static var _SEP_PUSHES_BLOCKED := 0
var _sep_moved_this_tick := false
var _sep_vel := Vector3.ZERO           # the glide a separation nudge turns into

static func print_collision_summary() -> void:
	print("[COLLISION-SUMMARY] overlaps_seen=", _SEP_OVERLAPS_SEEN, " pushes_applied=", _SEP_PUSHES_APPLIED,
		" pushes_blocked=", _SEP_PUSHES_BLOCKED, " window=15s")
	_SEP_OVERLAPS_SEEN = 0
	_SEP_PUSHES_APPLIED = 0
	_SEP_PUSHES_BLOCKED = 0

func _soft_separation_pass() -> void:
	if town == null:
		return
	if global_position.y < -200.0:
		return        # FX-15 A: below the valley = a dungeon floor. Delve._hard_sep owns it; town keep_walkable maths blocked 93-100% of those pushes
	# `people` on town is the authoritative list of Townsfolk (incl. HeroBody).
	# Fetching the group each tick would be free, but town.get("people")
	# pointer is already walked in off_wagons - mirror that.
	# a hero below ground has the Delve node as `town`, which keeps no `people` list: read it untyped and bail
	var _pa = town.get("people")
	if typeof(_pa) != TYPE_ARRAY or (_pa as Array).is_empty():
		return
	var people_arr: Array = _pa
	var my_pos := global_position
	var moved_any := false
	for other_any in people_arr:
		if other_any == null or other_any == self:
			continue
		if not (other_any is Node3D):
			continue
		var other: Node3D = other_any
		if not is_instance_valid(other) or not other.visible:
			continue
		var d_vec := other.global_position - my_pos
		d_vec.y = 0.0                              # horizontal-only
		if d_vec.length_squared() >= _SOFT_SEP_R2:
			continue
		var d: float = d_vec.length()
		if d <= 0.001:
			# exactly stacked (spawned on the same spot): pick a stable per-body direction
			var ang: float = float(get_instance_id() % 628) * 0.01
			d_vec = Vector3(cos(ang), 0.0, sin(ang)) * 0.001
			d = 0.001
		# push THIS body backward by its share of the overlap
		var overlap: float = SOFT_SEP_RADIUS - d
		var push: Vector3 = -d_vec.normalized() * (overlap * SOFT_SEP_PUSH_FRAC)
		var newp: Vector3 = my_pos + push
		_SEP_OVERLAPS_SEEN += 1
		if town.has_method("keep_walkable"):
			newp = town.call("keep_walkable", newp)
			if newp.distance_to(my_pos) < 0.01:
				# FX-4-C: 40-80% of pushes were bounced straight back by keep_walkable (the push
				# ran into a footprint). Try sideways, then the opposite way, before giving up.
				for rot in [PI * 0.5, -PI * 0.5, PI]:
					var alt: Vector3 = my_pos + push.rotated(Vector3.UP, rot)
					alt = town.call("keep_walkable", alt)
					if alt.distance_to(my_pos) >= 0.01:
						newp = alt
						break
		if newp.distance_to(my_pos) < 0.01:
			_SEP_PUSHES_BLOCKED += 1          # every direction was solid
			# FX-19 C: "n" above is a GLOBAL counter (every body shares it), so n=200 never meant one stuck NPC.
			# Count per body; a body blocked 50 times inside a 12 s window abandons its route and picks again.
			var _nowms := Time.get_ticks_msec()
			if _nowms - _blk_last_ms > 12000:
				_blk_n = 0
			_blk_last_ms = _nowms
			_blk_n += 1
			if _blk_n >= 50:
				var _tgt: Vector3 = _route[_route.size() - 1] if not _route.is_empty() else Vector3.INF
				print("[PATH-ABANDON] npc=", name, " target=", _tgt, " reason=unreachable blocked=", _blk_n, " role=", role)
				_route.clear()
				_enter_at = Vector3.ZERO
				_blk_n = 0
				_wait = randf_range(2.0, 5.0)
				_best_d = INF
				_prog_t = 0.0
				# Mr E 14 Dec: the same few bodies were boxed into a pocket between stalls/props and stood
				# there forever. Step out to the nearest free walkable spot 4-10 m off.
				if role != "hero" and town != null and town.has_method("keep_walkable"):
					for _try in range(10):
						var _a := randf() * TAU
						var _cand: Vector3 = my_pos + Vector3(cos(_a), 0.0, sin(_a)) * randf_range(4.0, 10.0)
						var _w: Vector3 = town.call("keep_walkable", _cand)
						if _w.distance_to(_cand) < 0.5 and _w.distance_to(my_pos) > 2.0:
							global_position = Vector3(_w.x, float(town.call("height_at", _w.x, _w.z)), _w.z)
							my_pos = global_position
							break
			if _SEP_PUSHES_BLOCKED <= 5 or _SEP_PUSHES_BLOCKED % 200 == 0:
				print("[COLLISION-BLOCKED] ", name, " sep=soft reason=keep_walkable total=", _SEP_PUSHES_BLOCKED, " this_body=", _blk_n)
			continue
		_SEP_PUSHES_APPLIED += 1
		# Mr E 15 Dec: walking and idling people stuttered. The nudge used to be a teleport every pass; it is now a short
		# glide (a velocity that decays), so a crowd eases apart instead of jittering.
		_sep_vel += (newp - my_pos) * 7.0
		_sep_vel.y = 0.0
		moved_any = true
	_sep_moved_this_tick = moved_any


## FX-25 followup: shared cache for trade bark lines. Loaded from
## data/lore_lines.json → townsfolk.trades.<role>.bark once per role,
## then reused for every subsequent Townsfolk with that role. Returns
## an empty array if the role has no matching trade entry (then the
## Townsfolk stays silent, same as before this change).
static var _trade_bark_cache: Dictionary = {}
static var _trade_bark_loaded: bool = false

## FX-25 followup: map in-game roles to lore trades so every common role
## has bark content from the existing pool. Direct-match roles (farmer,
## smith, miller, innkeeper, apothecary) just return their own trade's
## barks; others fall back to the closest trade semantically.
## Hostile roles (bandit) and notable-handled roles (chief) stay empty.
const _ROLE_TO_TRADE := {
	"peasant": "farmer",         # common villager — farmer barks fit
	"lumberjack": "mason",       # hard outdoor physical labor
	"miner": "mason",            # stone / underground labor
	"fisher": "fishwife",        # direct semantic match
	"fishwife": "fishwife",
	"ferryman": "ferryman",
	"merchant": "guild_clerk",   # both commerce / ledgers
	"trader": "carter",          # moves goods
	"caravan": "carter",         # moves goods
	"guard": "guardsman",        # direct semantic match
	"gateguard": "guardsman",    # guard at the gate
	"lookout": "guardsman",      # guard on the wall
	"watch": "guardsman",        # night watch
	"blacksmith": "smith",       # direct synonym
	"healer": "apothecary",      # close vibe
	"fletcher": "cooper",        # both craftwork at a bench
	"guild_clerk": "guild_clerk",
	"baker": "baker",
	"brewer": "brewer",
	"chandler": "chandler",
	"weaver": "weaver",
	"chapel_keeper": "chapel_keeper",
	"gravedigger": "gravedigger",
	"apothecary": "apothecary",
	"mason": "mason",
	"cooper": "cooper",
	"tanner": "tanner",
	"stabler": "stabler",
	"scribe": "scribe",
	"glassblower": "glassblower",
	"wallwright": "wallwright",
	"bellkeeper": "bellkeeper",
	"herder": "herder",
	"well_keeper": "well_keeper",
	"reed_cutter": "reed_cutter",
	"farmer": "farmer",
	"smith": "smith",
	"miller": "miller",
	"innkeeper": "innkeeper",
	"carter": "carter",
	# intentionally empty — handled elsewhere or should stay silent:
	#   chief → notables (E3PO)
	#   bandit → hostile, shouldn't chatter
	#   crier → notables.gd _news loop
}

static func _trade_bark_for(role: String) -> Array:
	if not _trade_bark_loaded:
		_trade_bark_loaded = true
		var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				var tr: Variant = (parsed as Dictionary).get("townsfolk", {}).get("trades", {})
				if tr is Dictionary:
					for k in (tr as Dictionary).keys():
						var td = (tr as Dictionary)[k]
						if td is Dictionary and td.get("bark") is Array:
							_trade_bark_cache[String(k)] = (td["bark"] as Array).duplicate()
	# FX-25 followup: map the role through _ROLE_TO_TRADE first; fall back
	# to a direct role lookup (covers any new trade added to lore but not
	# yet in the map); empty array means this role stays silent.
	var _trade: String = String(_ROLE_TO_TRADE.get(role, role))
	return _trade_bark_cache.get(_trade, [])
