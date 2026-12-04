extends SceneTree
## U304: System 30 - prestige tier on the spotlight "Now watching" chip, WINDOWED 1920x1080 --script, scale 100/125/150.
## Worst case: a 39-char name + species + class + tier + a long reason. Logs the chip text and whether it sits inside the viewport.
var _t: Node3D
var _eye: RtsCamera
var _f := 0
var _step := 0
var _wait := 0
var _fails := 0
const OUT := "res://renders/cycles/20261204_u304"
const CREW := {"7101": ["Bartholomew-Wigglesworth-of-Thistledown", "knight", 1200], "7102": ["Brelda", "mage", 250], "7103": ["Corin", "rogue", 60], "7104": ["Dax", "ranger", 0]}
func _initialize() -> void:
	root.size = Vector2i(1920, 1080)
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
func _say(uid: String, nm: String, msg: String) -> void:
	(_t.get("chat") as ChatCmd)._last.erase(uid)
	_t.call("chat_line", uid, nm, msg)
func _process(_d: float) -> bool:
	_f += 1
	if _f == 20:
		_eye = RtsCamera.new(); _t.add_child(_eye); _eye.setup(_t)
		(_t.get("raids") as Raids).set("_raid_t", 99999.0)
		for uid in CREW: _say(uid, CREW[uid][0], "!enlist " + CREW[uid][1])
		return false
	if _f < 80: return false
	if _f == 80:
		var r := _t.get("roster") as Roster
		for uid in CREW:
			var h: Dictionary = r.get_hero(uid)
			if h.is_empty(): print("U304 NO HERO ", uid); continue
			h["prestige"] = int(CREW[uid][2])
		var sp := Spotlight.of(_t)
		sp.put("7101", "bits", 300.0, "cheered 1000 bits for the whole market to see")
		sp.put("7102", "subs", 300.0, "subscribed")
		sp.put("7103", "points", 300.0, "redeemed a look")
		_eye.director._set_on(true)
		_wait = 60
		return false
	if _wait > 0:
		_wait -= 1; return false
	if _step >= 3:
		print("U304 ", "OK" if _fails == 0 else "FAIL", " fails=", _fails); quit(1 if _fails > 0 else 0); return true
	var sc := [1.0, 1.25, 1.5]
	var pct := int(sc[_step] * 100.0)
	if _wait == 0 and _f % 2 == 0 and not has_meta("set%d" % _step):
		set_meta("set%d" % _step, true)
		UiTheme.set_scale(sc[_step]); Spotlight.of(_t)._relayout(true); _wait = 40
		return false
	var sp2 := Spotlight.of(_t)
	for k in ["bits", "subs", "points", "director"]:
		var lb: Label = (sp2._panes[k] as Dictionary)["label"]
		var rc := lb.get_global_rect()
		var inside := rc.position.x >= -1.0 and rc.position.y >= -1.0 and rc.end.x <= 1921.0 and rc.end.y <= 1081.0
		print("U304 %d%% %s vis=%s inside=%s text=[%s] rect=%s" % [pct, k, lb.visible, inside, lb.text, rc])
		if lb.visible and not inside: _fails += 1
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/u304_s%d.png" % pct))
	_step += 1
	_wait = 1
	return false
