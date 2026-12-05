extends SceneTree
## U236 (L74, tagged): is a LEVEL UP line still PAINTED after a newer routine line is admitted, at 150%? Windowed.
var _t: Node3D
var _f := 0
var _fails := 0
var _sc := 1.5
var _tag := "LEVEL UP! Bellmire reaches a new tier 9"
const OUT := "res://renders/cycles/20261128_u236"
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.is_valid_float():
			_sc = float(a)
	root.size = Vector2i(1920, 1080)
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	_t.set("market_tier_on", true)
	root.add_child(_t)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
func _fh() -> FeedHUD:
	for n in root.find_children("*", "", true, false):
		if n is FeedHUD:
			return n
	return null
func _texts(fh: FeedHUD) -> Array:
	var r := []
	for c in fh._box.get_children():
		if not c.is_queued_for_deletion() and c is Label:
			r.append((c as Label).text)
	return r
func _process(_dt: float) -> bool:
	_f += 1
	if _f == 20:
		var eye := RtsCamera.new()
		_t.add_child(eye)
		eye.setup(_t)
	var fh := _fh()
	if _f < 60 or fh == null:
		return false
	var k := _f - 60
	if k > 5:
		var keep := []
		for x in fh.source:
			if str(x).ends_with(" 9") or str(x).ends_with(" 3") or str(x).begins_with("The Inn of the Bell"):
				keep.append(x)
		fh.source = keep
		for i in range(fh._pending.size() - 1, -1, -1):
			var tx0 := String(fh._pending[i]["text"])
			if not (tx0.contains("LEVEL UP") or tx0.begins_with("The Inn of the Bell") or tx0.contains("fence") or tx0.contains("swept")):
				fh._pending.remove_at(i)
	if k == 1:
		UiTheme.set_scale(_sc)
		_t.call("show_level", 12, true)
		print("U236_MARKET on=%s level_call=12" % _t.get("market_tier_on"))
	elif k == 5:
		fh.source.clear()
		fh._shown.clear()
		fh._pending.clear()
		fh.set_process(true)
		print("U236_CARD card_showing=%s (must be false: card() is a no-op since U126)" % fh.card_showing())
	elif k == 120:
		_t.feed_tags[_tag] = {"kind": "town"}
		fh.source.append(_tag)
	elif k > 120 and k < 199:
		pass
	elif k == 200:
		print("U236_A shown=%d cap=%d painted=%s" % [fh._shown.size(), fh._cap(), _texts(fh)])
		fh.source.append("Odo mended a fence 3")
		fh.source.append("Mara swept the square 3")
	elif k == 300:
		fh.source.append("The Inn of the Bell has a cellar, a cook and a stable boy. The bell over the door is polished. The door does not shut before dawn.")
	elif k == 420:
		var tx := _texts(fh)
		var lv := false
		for s in tx:
			if String(s).contains("LEVEL UP"):
				lv = true
		var inshown := false
		for e in fh._shown:
			if String(e["text"]).contains("LEVEL UP"):
				inshown = true
		print("U236_B shown=%d cap=%d painted=%s levelup_painted=%s levelup_in_shown=%s" % [fh._shown.size(), fh._cap(), tx, lv, inshown])
		var pcls := []
		for e in fh._shown:
			pcls.append(int(e["pri"]))
		print("U236_SC scale=%s crier_painted=%s" % [_sc, tx.any(func(q): return String(q).begins_with("The Inn"))])
		print("U236_PRI shown_pri=%s chrome=%s budget=%s" % [fh._shown.map(func(e): return e["pri"]), fh._chrome, fh._chrome_h() if fh._chrome else -1])
		print("U236_C pending=%d shown_texts=%s" % [fh._pending.size(), fh._shown.map(func(e): return e["text"])])
		if not inshown or not lv:
			_fails += 1
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/s%d.png" % int(_sc * 100)))
		print("U236_DONE fails=%d market_path=%s" % [_fails, String(_t.get("_market_path"))])
		return true
	return false
