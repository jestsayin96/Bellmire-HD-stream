extends RefCounted
## PHASE A fit test (master prompt 2, 18 Dec). Run through the capture harness (tools/_audit.gd) in the test folder.
## Geometry is measured, not eyeballed: every piece of gear on the male and female realistic body, posed in nine clips.
##   poke   body skin standing outside the gear that should cover it (m, worst vertex)
##   gap    closest distance from a piece to the body - a floating piece has none near (m)
##   grip   closest weapon vertex to the middle of the closed fist (m)
##   axis   angle between the weapon's long axis and the fist's grip axis (deg)
##   stretch worst edge of a skinned piece, posed length / rest length
## Writes user://fit_results.json and prints one [FIT] line per piece/body with PASS or FAIL.
## ALL LIMITS ARE FIRST GUESSES until the sheets have been looked at.

const LIMIT := {"poke": 0.015, "gap": 0.04, "grip": 0.05, "axis": 35.0, "stretch": 2.6}
## the body parts each plate is there to cover: only their skin and cloth can "show through" it
const COVERS := {"Breast": ["spine_01", "spine_02", "spine_03"], "Fauld": ["pelvis"], "Cuisse": ["thigh_l", "thigh_r"],
		"Greave": ["calf_l", "calf_r"], "Rerebrace": ["upperarm_l", "upperarm_r"]}
const POSES := {"idle": "Idle", "walk": "Walking_A", "run": "Running_B", "swing": "1H_Melee_Attack_Chop",
		"cast": "Spellcast_Shoot", "sit": "Sit_Chair_Idle", "fish": "Holding_A", "mine": "Pickaxing", "carry": "Walking_C", "sprint": "Running_A", "block": "Block", "hit": "Hit_A"}

var t: Node
var out := {}

func run(h) -> void:
	t = h.town
	await h.wait(4.0)
	var stage := _studio()
	var only := OS.get_environment("JESTS_FIT_ONLY")     # a case-name fragment, to iterate on one piece
	var part := OS.get_environment("JESTS_FIT_PART")     # "0/2": that share of the cases, to stay under a time limit
	var n := -1
	for c: Dictionary in _cases():
		n += 1
		if part != "" and n % int(part.get_slice("/", 1)) != int(part.get_slice("/", 0)):
			continue
		if only != "" and not Array(only.split(",")).any(func(w): return String(c["name"]).contains(w)):
			continue
		for female in [false, true]:
			await _measure(h, stage, c, female)
	var f := FileAccess.open("user://fit_results.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	var fails := 0
	var verts := 0
	for k in out:
		verts += int(out[k].get("verts", 0))
		if not bool(out[k]["pass"]):
			fails += 1
	print("[FIT] done cases=", out.size(), " fail=", fails, " poking_points=", verts)
	h.get_tree().quit()

## a plain grey room of its own: the town's four stream panes and HUD cover anything drawn in the main view
var _vp: SubViewport
var _cam: Camera3D

func _studio() -> Node3D:
	_vp = SubViewport.new()
	_vp.size = Vector2i(480, 640)
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	t.add_child(_vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.45, 0.50)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.76, 0.80)
	env.environment.ambient_light_energy = 0.55
	_vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	_vp.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_vp.add_child(_cam)
	var stage := Node3D.new()
	_vp.add_child(stage)
	return stage

## one case per SHAPE: items that share a shape share its verdict (the item -> shape map is written beside the results)
func _cases() -> Array:
	var list: Array = []
	var items: Dictionary = Roster.items()
	for cls: String in UniversalBody.HEROES:
		list.append({"name": "calling/%s" % cls, "class": cls, "hero": {}})
	for tier in range(0, Gear.ARMOUR_LOOK.size()):
		for cls: String in UniversalBody.HEROES:
			list.append({"name": "armour/t%d/%s" % [tier, cls], "class": cls, "hero": {"armour": tier},
					"only": "Breast,Fauld,Cuisse,Greave,Rerebrace,helm,eq_ov_skirt"})
	for kind: String in Gear.KINDS:
		if bool(Gear.KINDS[kind].get("bare", false)):
			continue
		var seen := {}
		for tier in range(1, 6):
			var p := Gear.kind_path(kind, tier)
			if p == "" or seen.has(p):
				continue
			seen[p] = true
			list.append({"name": "weapon/%s/%s" % [kind, p.get_file().get_basename()], "class": "ranger", "hero": {}, "weapon": p, "only": "weapon"})
	for f: String in DirAccess.get_files_at(Gear.SHD):
		if f.get_extension() in ["fbx", "glb", "gltf"]:
			list.append({"name": "shield/" + f.get_basename(), "class": "ranger", "hero": {}, "offhand": Gear.SHD + f, "only": "offhand"})
	for w in [["tabard", "eq_tabard"], ["heraldry", "eq_heraldry"]]:
		for cls in ["ranger", "knight", "mage"]:
			list.append({"name": "%s/%s" % [w[0], cls], "class": cls, "hero": {}, "extra": w[0], "only": w[1]})
	var shapes := {}
	var map := {}
	for key: String in items.get("cosmetics", {}):
		var it = items["cosmetics"][key]
		if it is Dictionary and String(it.get("kind", "")) == "banner":      # one build for every banner
			map[key] = "banner/std"
			if not shapes.has("banner/std"):
				shapes["banner/std"] = true
				list.append({"name": "banner/std", "class": "ranger", "hero": {"cos": {"banner": key}}, "only": "banner"})
			continue
		if not (it is Dictionary) or String(it.get("kind", "")) != "hat":
			continue
		var sh := _shape_of_hat(key, it)
		map[key] = "hat/" + sh
		if not shapes.has("hat/" + sh):
			shapes["hat/" + sh] = true
			list.append({"name": "hat/" + sh, "class": "ranger", "hero": {"cos": {"hat": key}}, "only": "hat"})
	for key: String in items.get("accessories", {}):
		var it = items["accessories"][key]
		if not (it is Dictionary):
			continue
		var slot := String(it.get("slot", ""))
		var name := "%s/form%d" % [slot, Gear.acc_form(key)]
		map[key] = name
		if not shapes.has(name):
			shapes[name] = true
			list.append({"name": name, "class": "ranger" if slot != "cloak" else "bard", "hero": {"acc": {slot: key}},
					"only": {"ring": "ring", "amulet": "amulet", "gloves": "glove", "boots": "boot", "cloak": "cloak"}.get(slot, slot)})
	var f := FileAccess.open("user://fit_item_shapes.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(map, "  "))
	f.close()
	return list

func _shape_of_hat(key: String, it: Dictionary) -> String:
	if Gear.HAT_SHAPES.has(key):
		return key
	for w: String in Gear.HAT_BY_WORD:
		if key.contains(w):
			return String(Gear.HAT_BY_WORD[w])
	return "dome"      # the game's fallback for a key it has no shape for

func _measure(h, stage: Node3D, c: Dictionary, female: bool) -> void:
	var id := "%s|%s" % [c["name"], "female" if female else "male"]
	var body := UniversalBody.hero(String(c["class"]), female, 1)
	if body == null:
		out[id] = {"pass": false, "why": "no body"}
		return
	stage.add_child(body)
	var hero: Dictionary = (c["hero"] as Dictionary).duplicate(true)
	hero["class"] = c["class"]
	UniversalBody.dress(body, hero)
	Gear.dress_cosmetics(body, hero)
	var wardrobe := preload("res://scripts/wardrobe.gd")
	if String(c.get("extra", "")) == "tabard":
		wardrobe.tabard(body, 12)
	elif String(c.get("extra", "")) == "heraldry":
		wardrobe.heraldry(body, "blue", "moon")
	if c.has("weapon"):
		Gear.equip(body, String(c["weapon"]), "handslot.r", "weapon", 1.0)
	if c.has("offhand"):
		Gear.equip(body, String(c["offhand"]), "handslot.l", "offhand", Gear.offhand_scale(String(c["offhand"])))
	var sk := Gear.skeleton(body)
	var ap := body.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var worst := {"poke": 0.0, "gap": 0.0, "grip": 0.0, "axis": 0.0, "stretch": 1.0}
	var at := {}
	var who := {}
	var total_poke := 0
	for pose: String in POSES:
		if ap != null:
			var clip := _clip(ap, String(POSES[pose]))
			if clip == "":
				continue
			ap.play(clip)
			ap.seek(ap.get_animation(clip).length * 0.45, true)
			ap.pause()
		await h.wait(0.05)
		var m := _pose_numbers(body, sk, c)
		if pose != "swing":
			m["axis"] = 0.0
		total_poke += int(m.get("count", 0))
		m.erase("count")
		var w: Dictionary = m["who"]
		m.erase("who")
		for k: String in m:
			if float(m[k]) > float(worst[k]):
				worst[k] = m[k]
				at[k] = pose
				who[k] = w.get(k, "")
	var why: Array = []
	for k: String in LIMIT:
		if float(worst[k]) > float(LIMIT[k]):
			why.append("%s %.3f in %s (%s)" % [k, worst[k], at.get(k, "?"), who.get(k, "")])
	out[id] = {"pass": why.is_empty(), "why": ", ".join(why), "worst": worst, "at": at, "verts": total_poke}
	print("[FIT] ", "PASS " if why.is_empty() else "FAIL ", id, "  ", ", ".join(why))
	if OS.get_environment("JESTS_FIT_SHOT") != "":
		var pose := String(at.get("poke", "idle"))
		var clip := _clip(ap, String(POSES[pose])) if ap != null else ""
		if clip != "":
			ap.play(clip)
			ap.seek(ap.get_animation(clip).length * 0.45, true)
			ap.pause()
		var file := id.replace("/", "-").replace("|", "_")
		for view in [["front", 0.0, 3.6], ["back", PI, 3.6], ["far", 0.45, 14.0]]:     # far: about stream size
			_cam.position = Vector3(sin(view[1]) * view[2], 1.45 + view[2] * 0.12, cos(view[1]) * view[2])
			_cam.look_at(Vector3(0, 1.15, 0))
			await h.wait(0.15)
			await RenderingServer.frame_post_draw
			_vp.get_texture().get_image().save_png(h.out + "fit_%s_%s.png" % [file, view[0]])
	body.queue_free()
	await h.wait(0.02)

func _clip(ap: AnimationPlayer, want: String) -> String:
	if ap.has_animation(want):
		return want
	var mapped := String(UniversalBody.CLIPS.get(want, ""))
	for n in ap.get_animation_list():
		if String(n).ends_with("/" + want) or (mapped != "" and (String(n) == mapped or String(n).ends_with("/" + mapped))):
			return n
	return ""

## world-space triangles and vertex bone of a mesh as posed right now (CPU skinning for skinned meshes)
func _posed(mi: MeshInstance3D, sk: Skeleton3D) -> Dictionary:
	var verts := PackedVector3Array()
	var rest := PackedVector3Array()
	var bone := PackedInt32Array()
	var idx := PackedInt32Array()
	var mats: Array = []
	var binds: Array = []
	if mi.skin != null:
		for b in mi.skin.get_bind_count():
			var bn := mi.skin.get_bind_bone(b)
			if bn < 0:
				bn = sk.find_bone(mi.skin.get_bind_name(b))
			binds.append(bn)
			mats.append(sk.global_transform * sk.get_bone_global_pose(maxi(bn, 0)) * mi.skin.get_bind_pose(b))
	var mesh := mi.mesh
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var base := verts.size()
		var ids = arr[Mesh.ARRAY_INDEX]
		if ids == null or (ids as PackedInt32Array).is_empty():
			for i in v.size():
				idx.append(base + i)
		else:
			for i in (ids as PackedInt32Array):
				idx.append(base + i)
		var bones = arr[Mesh.ARRAY_BONES]
		var weights = arr[Mesh.ARRAY_WEIGHTS]
		var per := 0
		if mi.skin != null and bones != null and v.size() > 0:
			per = (bones as PackedInt32Array).size() / v.size()
		for i in v.size():
			if per == 0:
				verts.append(mi.global_transform * v[i])
				bone.append(-1)
			else:
				var p := Vector3.ZERO
				var best := 0.0
				var best_b := 0
				for j in per:
					var w: float = weights[i * per + j]
					if w <= 0.0:
						continue
					var b: int = bones[i * per + j]
					p += (mats[b] * v[i]) * w
					if w > best:
						best = w
						best_b = int(binds[b])
				verts.append(p)
				bone.append(best_b)
			rest.append(v[i])
	var used := PackedByteArray()
	used.resize(verts.size())
	for f in range(0, idx.size(), 3):
		if verts[idx[f]].distance_squared_to(verts[idx[f + 1]]) > 1e-10 or verts[idx[f]].distance_squared_to(verts[idx[f + 2]]) > 1e-10:
			used[idx[f]] = 1
			used[idx[f + 1]] = 1
			used[idx[f + 2]] = 1
	return {"v": verts, "rest": rest, "bone": bone, "i": idx, "used": used}

## the nearest point on the body's own axis: the segment from a bone to its first child
func _axis_point(sk: Skeleton3D, bone: int, p: Vector3) -> Vector3:
	var a := sk.global_transform * sk.get_bone_global_pose(bone).origin
	var kids := sk.get_bone_children(bone)
	if kids.is_empty():
		return a
	var b := sk.global_transform * sk.get_bone_global_pose(kids[0]).origin
	return Geometry3D.get_closest_point_to_segment(p, a, b)

func _is_gear(mi: MeshInstance3D, body: Node3D) -> bool:
	var n: Node = mi
	while n != null and n != body:
		if String(n.name).begins_with("eq_"):
			return true
		n = n.get_parent()
	return String(mi.get_meta("part", "")) in ["Breast", "Fauld", "Cuisse", "Greave", "Rerebrace", "Robe", "Mantle", "Hat"]

func _pose_numbers(body: Node3D, sk: Skeleton3D, c: Dictionary) -> Dictionary:
	var res := {"poke": 0.0, "gap": 0.0, "grip": 0.0, "axis": 0.0, "stretch": 1.0, "who": {}}
	var skin: Array = []          # posed body meshes (what may poke through)
	var gear: Array = []          # [mesh node, posed]
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		if _is_gear(mi, body):
			gear.append([mi, _posed(mi, sk)])
		else:
			var mn := String(mi.name)
			if mn.contains("Hair") and not mn.contains("Beard"):
				var hh := _posed(mi, sk)
				hh["name"] = mn
				hh["hair"] = true
				skin.append(hh)
				continue
			if mn.contains("Cape") or mn.contains("Pauldron") or mn.contains("Hood") or mn.contains("brow") or mn.contains("Eye"):
				continue
			var d := _posed(mi, sk)
			d["name"] = mn
			skin.append(d)
	var pieces := {}
	for g: Array in gear:
		var mi0: MeshInstance3D = g[0]
		var one: Dictionary = g[1]
		var tg := _slot_of(mi0, body)
		var asked := String(c.get("only", ""))
		if mi0.skin != null and (asked == "" or Array(asked.split(",")).any(func(w): return tg.contains(w))):
			_stretch(sk, one, tg, res)
		if not pieces.has(tg):
			pieces[tg] = {"v": PackedVector3Array(), "i": PackedInt32Array()}
		var into: Dictionary = pieces[tg]
		var base: int = (into["v"] as PackedVector3Array).size()
		var vv: PackedVector3Array = into["v"]
		var ii: PackedInt32Array = into["i"]
		vv.append_array(one["v"])
		for n in (one["i"] as PackedInt32Array):
			ii.append(base + n)
		into["v"] = vv
		into["i"] = ii
		var on: Dictionary = into.get("bones", {})
		var holds: Array = (one["bone"] as PackedInt32Array) if mi0.skin != null else []
		var up: Node = mi0
		while up != null and not (up is BoneAttachment3D) and up != body:
			up = up.get_parent()
		if up is BoneAttachment3D:
			holds = [sk.find_bone((up as BoneAttachment3D).bone_name)]
		for hb in holds:
			if hb >= 0:
				on[hb] = true
				for k in sk.get_bone_children(hb):
					on[k] = true
		into["bones"] = on
	for tag: String in pieces:
		var want := String(c.get("only", ""))
		if want != "" and not Array(want.split(",")).any(func(w): return tag.contains(w)):
			continue
		var gv: PackedVector3Array = pieces[tag]["v"]
		var gi: PackedInt32Array = pieces[tag]["i"]
		if gv.is_empty():
			continue
		var box := AABB(gv[0], Vector3.ZERO)
		for v in gv:
			box = box.expand(v)
		if tag == "weapon" or tag == "offhand":
			var wf := String(c.get("weapon", "")).get_file().to_lower()
			_weapon_numbers(sk, gv, gi, tag, ["sword", "axe", "dagger", "mace", "hammer", "blade"].any(func(w): return wf.contains(w)), res)
			continue
		var near := INF
		var covered := tag in ["helm", "plate", "Breast", "Cuisse", "Greave", "Rerebrace", "Robe", "eq_ov_skirt", "hat", "eq_hat", "eq_cboot_l", "eq_cboot_r", "eq_glove_l", "eq_glove_r"]
		var grown := box.grow(0.02)
		for bp: Dictionary in skin:
			var bv: PackedVector3Array = bp["v"]
			var bb: PackedInt32Array = bp["bone"]
			if (tag == "Breast" and String(bp["name"]).contains("Arms")) or (tag in ["Greave", "Cuisse"] and (String(bp["name"]).contains("Boots") or String(bp["name"]).contains("KneePads"))):
				continue
			for k in range(0, bv.size(), 3):            # every third vertex: enough to find a patch, three times faster
				if not (bp["used"] as PackedByteArray)[k]:
					continue
				var p := bv[k]
				if not grown.has_point(p):
					continue
				for j in range(0, gv.size(), maxi(1, gv.size() / 150)):
					near = minf(near, p.distance_to(gv[j]))
				if bp.has("hair") or not covered or bb[k] < 0 or not (sk.get_bone_name(bb[k]) in COVERS[tag] if COVERS.has(tag) else (pieces[tag]["bones"] as Dictionary).has(bb[k])):
					continue
				var axis := _axis_point(sk, bb[k], p)
				var r := p.distance_to(axis)
				if r < 0.005:
					continue
				var dir := (p - axis) / r
				var hit := -1.0
				for f in range(0, gi.size(), 3):
					var q = Geometry3D.ray_intersects_triangle(axis, dir, gv[gi[f]], gv[gi[f + 1]], gv[gi[f + 2]])
					if q != null:
						hit = maxf(hit, axis.distance_to(q))       # the outermost layer of the piece
				if hit >= 0.0 and r - hit > float(LIMIT["poke"]) and r - hit < 0.06:
					res["count"] = int(res.get("count", 0)) + 1
				if hit >= 0.0 and r - hit < 0.06 and r - hit > float(res["poke"]):
					res["poke"] = r - hit
					res["who"]["poke"] = "%s through %s at %s" % [bp["name"], tag, sk.get_bone_name(bb[k])]
		# a clasp on a mantle, a helm on a collar: resting on another piece is not floating
		for other: String in pieces:
			if other == tag or near <= float(LIMIT["gap"]):
				continue
			var ov: PackedVector3Array = pieces[other]["v"]
			for k in range(0, ov.size(), maxi(1, ov.size() / 400)):
				if not grown.grow(0.04).has_point(ov[k]):
					continue
				for j in range(0, gv.size(), maxi(1, gv.size() / 150)):
					near = minf(near, ov[k].distance_to(gv[j]))
		if near < INF and near > float(res["gap"]):
			res["gap"] = near
			res["who"]["gap"] = tag
	return res


## the worst 1% of edges, not the single worst: one sliver among thousands cannot be seen
func _stretch(sk: Skeleton3D, gp: Dictionary, tag: String, res: Dictionary) -> void:
	var gv: PackedVector3Array = gp["v"]
	var gi: PackedInt32Array = gp["i"]
	var rv: PackedVector3Array = gp["rest"]
	if rv.size() != gv.size():
		return
	var scale := sk.global_transform.basis.get_scale().x
	var all: Array = []
	for f in range(0, gi.size(), 3):
		var was := rv[gi[f]].distance_to(rv[gi[f + 1]])
		if was > 0.025:
			all.append(gv[gi[f]].distance_to(gv[gi[f + 1]]) / (was * scale))
	if all.is_empty():
		return
	all.sort()
	var sr: float = all[int(float(all.size() - 1) * 0.99)]
	if sr > float(res["stretch"]):
		res["stretch"] = sr
		res["who"]["stretch"] = tag

func _slot_of(mi: MeshInstance3D, body: Node3D) -> String:
	var n: Node = mi
	while n != null and n != body:
		var s := String(n.name)
		if s.begins_with("eq_"):
			if s in ["eq_weapon", "eq_offhand", "eq_helm", "eq_plate"]:
				return s.trim_prefix("eq_")
			return s
		n = n.get_parent()
	return String(mi.get_meta("part", ""))

func _to_triangle(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	var n := (b - a).cross(c - a)
	if n.length_squared() > 1e-12:
		n = n.normalized()
		var on := p - n * n.dot(p - a)
		if n.dot((b - a).cross(on - a)) >= 0.0 and n.dot((c - b).cross(on - b)) >= 0.0 and n.dot((a - c).cross(on - c)) >= 0.0:
			return p.distance_to(on)
	return minf(p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b)),
			minf(p.distance_to(Geometry3D.get_closest_point_to_segment(p, b, c)), p.distance_to(Geometry3D.get_closest_point_to_segment(p, c, a))))

func _weapon_numbers(sk: Skeleton3D, gv: PackedVector3Array, gi: PackedInt32Array, tag: String, bladed: bool, res: Dictionary) -> void:
	var side := "r" if tag == "weapon" else "l"
	var hand := sk.find_bone("hand_" + side)
	if hand < 0:
		return
	var fist: Transform3D = sk.global_transform * sk.get_bone_global_pose(hand) * sk.get_bone_global_rest(hand).affine_inverse() \
			* sk.get_bone_global_rest(hand) * UniversalBody.hand_slot(sk, side)
	# to the SURFACE: a low-poly handle has corners only at its two ends, half a handle from the fist
	var near := INF
	for f in range(0, gi.size(), 3):
		near = minf(near, _to_triangle(fist.origin, gv[gi[f]], gv[gi[f + 1]], gv[gi[f + 2]]))
	if tag == "offhand":
		near = maxf(0.0, near - 0.07)       # a shield is carried on the forearm, a hand's width off the fist
	res["grip"] = maxf(res["grip"], near)
	if tag == "weapon" and bladed:
		# the long axis: from the grip to the farthest vertex
		var far := gv[0]
		for v in gv:
			if v.distance_to(fist.origin) > far.distance_to(fist.origin):
				far = v
		var along := (far - fist.origin).normalized()
		var deg := rad_to_deg(along.angle_to(fist.basis.y.normalized()))
		res["axis"] = maxf(res["axis"], minf(deg, 180.0 - deg))
