extends SceneTree
## Retargets the Mixamo FBX files you downloaded yourself, and the KayKit tool clips, onto the Universal rig and
## saves one AnimationLibrary the game loads. Neither the FBX files nor the result go in git.
## run: godot --headless --path . --script res://tools/bake_mixamo.gd [-- --in "D:/folder with the fbx files"]
const OUT := "res://assets/animation/mixamo_baked/ubc_moves.res"
const DST := "res://assets/local_only/ubc/outfits/Male_Ranger.gltf"
const MIX_DEFAULT := "C:/hd adventure/mixamo_in"
const KAY := "res://assets/characters/kaykit_adv2/"
const FPS := 30.0

## our clip name -> [file, seconds to fit into (0 = as made), loops, lock the ground position]
const MIXAMO := {
	"2H_Ranged_Shoot": ["Standing Aim Recoil", 0.7, false], "1H_Ranged_Shoot": ["Standing Aim Recoil", 0.7, false],
	"2H_Ranged_Aiming": ["Standing Aim Overdraw", 2.4, true], "1H_Ranged_Aiming": ["Standing Aim Overdraw", 2.4, true],
	"2H_Ranged_Reload": ["Standing Draw Arrow", 0.9, false], "1H_Ranged_Reload": ["Standing Draw Arrow", 0.9, false],
	"2H_Melee_Attack_Chop": ["Great Sword Attack", 1.2, false], "2H_Melee_Attack_Slice": ["Great Sword Slash", 1.6, false],
	"2H_Melee_Attack_Spin": ["Great Sword Slash", 1.6, false], "2H_Melee_Idle": ["Great Sword Idle", 0.0, true],
	"1H_Melee_Attack_Chop": ["Sword And Shield Slash", 1.2, false],
	"1H_Melee_Attack_Slice_Diagonal": ["Sword And Shield Attack", 1.1, false],
	"1H_Melee_Attack_Slice_Horizontal": ["Stable Sword Inward Slash", 1.3, false],
	"Dual_Attack": ["Dual Weapon Combo", 1.6, false],
	"Block": ["Sword And Shield Block", 0.0, false], "Block_Hit": ["Sword And Shield Block", 0.0, false],
	"Blocking": ["Sword And Shield Block", 1.4, true], "Idle_Combat": ["Sword And Shield Idle", 0.0, true],
	"Spellcast_Shoot": ["Standing 1H Magic Attack 01", 1.3, false], "Spellcast_Raise": ["Standing 2H Cast Spell 01", 1.4, false],
	"Spellcasting": ["Standing 2H Magic Area Attack 02", 0.0, true], "Spellcast_Long": ["Standing 2H Magic Area Attack 02", 0.0, true],
	"Death_A": ["Falling Back Death", 2.0, false], "Death_B": ["Falling Forward Death", 2.0, false], "Death_C": ["Dying", 2.6, false],
	"Hit_Heavy_L": ["Hit Reaction", 1.0, false],
	"Cheer": ["Victory", 2.8, false], "Arguing": ["Standing Arguing", 0.0, true], "Sit_Talk": ["Talking", 0.0, true],      # a seated clip: standing talk stays the Universal one
	"Waving": ["Waving", 1.0, false], "Sit_Chair_Idle": ["Sitting Idle", 0.0, true], "Sit_Chair_Down": ["Stand To Sit", 1.6, false],
	"Sit_Chair_StandUp": ["Sit To Stand", 1.6, false], "Idle_B": ["Standing Idle 02", 0.0, true], "Idle_C": ["Standing Idle 03", 0.0, true],
	"Digging": ["Digging", 0.0, true], "Dig": ["Digging", 0.0, true], "Carrying": ["Carrying", 0.0, true],
	"Pickaxing": ["Great Sword Attack", 1.7, true], "Pickaxe": ["Great Sword Attack", 1.7, true],     # KayKit's reads as a tap on a full-size body
	"Fishing_Cast": ["Fishing Cast", 2.4, false], "Fishing_Idle": ["Fishing Idle", 0.0, true]}
## the trades the KayKit set has and Mixamo does not
const KAYKIT := {"Rig_Medium_Tools": {"Hammering": true, "Hammer": true,
	"Sawing": true, "Fishing_Reeling": true, "Fishing_Catch": false, "Fishing_Tug": true, "Fishing_Struggling": true}}

const MIX_MAP := {"Hips": "pelvis", "Spine": "spine_01", "Spine1": "spine_02", "Spine2": "spine_03", "Neck": "neck_01", "Head": "Head",
	"LeftShoulder": "clavicle_l", "LeftArm": "upperarm_l", "LeftForeArm": "lowerarm_l", "LeftHand": "hand_l",
	"LeftUpLeg": "thigh_l", "LeftLeg": "calf_l", "LeftFoot": "foot_l", "LeftToeBase": "ball_l",
	"RightShoulder": "clavicle_r", "RightArm": "upperarm_r", "RightForeArm": "lowerarm_r", "RightHand": "hand_r",
	"RightUpLeg": "thigh_r", "RightLeg": "calf_r", "RightFoot": "foot_r", "RightToeBase": "ball_r"}
const KAY_MAP := {"hips": "pelvis", "spine": "spine_01", "chest": "spine_03", "head": "Head",
	"upperarm.l": "upperarm_l", "lowerarm.l": "lowerarm_l", "hand.l": "hand_l", "upperarm.r": "upperarm_r", "lowerarm.r": "lowerarm_r",
	"hand.r": "hand_r", "upperleg.l": "thigh_l", "lowerleg.l": "calf_l", "foot.l": "foot_l", "toes.l": "ball_l",
	"upperleg.r": "thigh_r", "lowerleg.r": "calf_r", "foot.r": "foot_r", "toes.r": "ball_r"}
## limbs whose rest direction is matched before the movement is carried over (feet keep their own slope)
const AIM := {"clavicle": "upperarm", "upperarm": "lowerarm", "lowerarm": "hand", "hand": "middle_01", "thigh": "calf", "calf": "foot"}

var dst: Skeleton3D
var mix_dir := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var at := args.find("--in")
	mix_dir = (String(args[at + 1]) if at >= 0 and at + 1 < args.size() else MIX_DEFAULT).replace("\\", "/").trim_suffix("/") + "/"
	if not DirAccess.dir_exists_absolute(mix_dir) or not ResourceLoader.exists(DST):
		printerr("bake_mixamo: need the FBX folder (%s) and the Universal outfits (%s). Nothing written." % [mix_dir, DST])
		quit(1)
		return
	var missing: Array = []
	for nm: String in MIXAMO:
		var f: String = mix_dir + String(MIXAMO[nm][0]) + ".fbx"
		if not FileAccess.file_exists(f) and not missing.has(String(MIXAMO[nm][0])):
			missing.append(String(MIXAMO[nm][0]))
	if not missing.is_empty():
		print("BAKE these clips are not in the folder and are skipped: ", ", ".join(missing))
	var body := (load(DST) as PackedScene).instantiate()
	dst = body.find_children("*", "Skeleton3D", true, false)[0]
	var lib := AnimationLibrary.new()
	for nm: String in MIXAMO:
		var spec: Array = MIXAMO[nm]
		var doc := FBXDocument.new()
		var st := FBXState.new()
		if doc.append_from_file(mix_dir + spec[0] + ".fbx", st) != OK:
			print("BAKE missing ", spec[0])
			continue
		var scn := doc.generate_scene(st)
		var sk: Skeleton3D = scn.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = scn.find_children("*", "AnimationPlayer", true, false)[0]
		var map := {}
		for i in sk.get_bone_count():
			var bare := sk.get_bone_name(i).get_slice("_", 1) if sk.get_bone_name(i).begins_with("mixamorig") else sk.get_bone_name(i)
			if MIX_MAP.has(bare):
				map[MIX_MAP[bare]] = i
			for side in [["LeftHand", "_l"], ["RightHand", "_r"]]:
				for f in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
					for k in [1, 2, 3]:
						if bare == side[0] + f + str(k):
							map["%s_0%d%s" % [f.to_lower(), k, side[1]]] = i
		lib.add_animation(nm, _retarget(sk, ap.get_animation(ap.get_animation_list()[0]), map, float(spec[1]), bool(spec[2])))
		if nm == "Hit_Heavy_L":
			lib.add_animation("Hit_Heavy_R", _retarget(sk, ap.get_animation(ap.get_animation_list()[0]), map, float(spec[1]), bool(spec[2]), true))
		scn.free()
		print("BAKE ", nm, " <- ", spec[0])
	for file: String in KAYKIT:
		var scn := (load(KAY + file + ".glb") as PackedScene).instantiate()
		var sk: Skeleton3D = scn.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = scn.find_children("*", "AnimationPlayer", true, false)[0]
		var map := {}
		for i in sk.get_bone_count():
			if KAY_MAP.has(sk.get_bone_name(i)):
				map[KAY_MAP[sk.get_bone_name(i)]] = i
		for nm: String in KAYKIT[file]:
			if ap.has_animation(nm):
				lib.add_animation(nm, _retarget(sk, ap.get_animation(nm), map, 0.0, bool(KAYKIT[file][nm])))
				print("BAKE ", nm, " <- KayKit")
		scn.free()
	var hips := dst.get_bone_global_rest(dst.find_bone("pelvis")).origin.y
	lib.set_meta("pelvis", hips)
	DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
	print("BAKE saved ", ResourceSaver.save(lib, OUT, ResourceSaver.FLAG_COMPRESS), " clips=", lib.get_animation_list().size())
	quit()

func _side(n: String) -> String:
	return n.right(2) if n.ends_with("_l") or n.ends_with("_r") else ""

func _retarget(src: Skeleton3D, an: Animation, map: Dictionary, fit: float, loop: bool, mirror := false) -> Animation:
	if mirror:
		var swapped := {}
		for name: String in map:
			var other := name
			if name.ends_with("_l"):
				other = name.trim_suffix("_l") + "_r"
			elif name.ends_with("_r"):
				other = name.trim_suffix("_r") + "_l"
			swapped[other] = map[name]
		map = swapped
	var rot := {}
	var pos := {}
	for t in an.get_track_count():
		var b := src.find_bone(String(an.track_get_path(t).get_concatenated_subnames()))
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			rot[b] = t
		elif an.track_get_type(t) == Animation.TYPE_POSITION_3D:
			pos[b] = t
	var out := Animation.new()
	var length := an.length
	var k := 1.0 if fit <= 0.0 else fit / length
	out.length = length * k
	out.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var src_rest: Array = []
	for i in src.get_bone_count():
		src_rest.append(src.get_bone_global_rest(i))
	var dst_rest: Array = []
	var align := {}
	for i in dst.get_bone_count():
		dst_rest.append(dst.get_bone_global_rest(i))
	for name: String in map:
		var d := dst.find_bone(name)
		if d < 0:
			continue
		var stem := name.trim_suffix(_side(name))
		if not AIM.has(stem):
			continue
		var child := String(AIM[stem]) + _side(name)
		if not map.has(child):
			continue
		var from: Vector3 = (dst_rest[dst.find_bone(child)].origin - dst_rest[d].origin).normalized()
		var to: Vector3 = (src_rest[map[child]].origin - src_rest[map[name]].origin).normalized()
		if mirror:
			to.x = -to.x
		align[d] = Quaternion(from, to)
	var tracks := {}
	for name: String in map:
		var d := dst.find_bone(name)
		if d >= 0:
			tracks[d] = out.add_track(Animation.TYPE_ROTATION_3D)
			out.track_set_path(tracks[d], NodePath("S:" + name))
	var pelvis := dst.find_bone("pelvis")
	var ptrack := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(ptrack, NodePath("S:pelvis"))
	var hips: int = map["pelvis"]
	var ratio: float = dst_rest[pelvis].origin.y / src_rest[hips].origin.y
	var frames := maxi(2, int(length * FPS) + 1)
	var drift_from := Vector3.ZERO
	var drift_to := Vector3.ZERO
	var path: Array = []
	for f in frames:
		var t := length * f / (frames - 1)
		var g: Array = []
		g.resize(src.get_bone_count())
		for i in src.get_bone_count():
			var local := src.get_bone_rest(i)
			var q := local.basis.get_rotation_quaternion()
			var o := local.origin
			if rot.has(i):
				q = an.rotation_track_interpolate(rot[i], t)
			if pos.has(i):
				o = an.position_track_interpolate(pos[i], t)
			var tr := Transform3D(Basis(q), o)
			g[i] = tr if src.get_bone_parent(i) < 0 else (g[src.get_bone_parent(i)] as Transform3D) * tr
		var dg: Array = []
		dg.resize(dst.get_bone_count())
		for i in dst.get_bone_count():
			var parent := dst.get_bone_parent(i)
			var pq: Quaternion = Quaternion.IDENTITY if parent < 0 else dg[parent]
			var name := dst.get_bone_name(i)
			var q: Quaternion
			if map.has(name):
				var s: int = map[name]
				var moved: Quaternion = (g[s] as Transform3D).basis.get_rotation_quaternion() \
						* (src_rest[s] as Transform3D).basis.get_rotation_quaternion().inverse()
				if mirror:
					moved = Quaternion(moved.x, -moved.y, -moved.z, moved.w)
				q = moved * (align.get(i, Quaternion.IDENTITY) as Quaternion) * (dst_rest[i] as Transform3D).basis.get_rotation_quaternion()
			else:
				q = pq * dst.get_bone_rest(i).basis.get_rotation_quaternion()
			dg[i] = q.normalized()
			if tracks.has(i):
				out.rotation_track_insert_key(tracks[i], t * k, (pq.inverse() * q).normalized())
		path.append((g[hips] as Transform3D).origin - (src_rest[hips] as Transform3D).origin)
	drift_from = path[0]
	drift_to = path[path.size() - 1]
	var parent_inv: Transform3D = (dst_rest[dst.get_bone_parent(pelvis)] as Transform3D).affine_inverse()
	for f in frames:
		var t := length * f / (frames - 1)
		var move: Vector3 = path[f]
		if loop:      # root motion off: a loop stays where it stands
			var line := drift_from.lerp(drift_to, float(f) / (frames - 1))
			move.x -= line.x
			move.z -= line.z
		else:
			move.x -= drift_from.x
			move.z -= drift_from.z
		if mirror:
			move.x = -move.x
		var at: Vector3 = (dst_rest[pelvis] as Transform3D).origin + move * ratio
		out.position_track_insert_key(ptrack, t * k, parent_inv * at)
	return out
