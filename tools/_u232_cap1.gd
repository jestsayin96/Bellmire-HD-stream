extends SceneTree
## U229 (L74): is a LEVEL UP line still PAINTED after a newer routine line is admitted, at 150%? Windowed.
var _t: Node3D
var _f := 0
var _fails := 0
const OUT := "res://renders/cycles/20261128_u232b"
func _initialize() -> void:
	root.size = Vector2i(1920, 1080)
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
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
			if str(x).ends_with(" 9") or str(x).ends_with(" 3"):
				keep.append(x)
		fh.source = keep
		for i in range(fh._pending.size() - 1, -1, -1):
			var tx0 := String(fh._pending[i]["text"])
			if not (tx0.contains("LEVEL UP") or tx0.contains("fence")):
				fh._pending.remove_at(i)
	if k > 5 and k < 1200 and fh._card != null and not fh.card_showing():
		fh._card.visible = true
	if k == 1:
		UiTheme.set_scale(1.5)
	elif k == 5:
		fh.source.clear()
		fh._shown.clear()
		fh._pending.clear()
		fh.set_process(true)
		if fh._card != null:
			fh._card.visible = true
		print("U232_CARD card_showing=%s" % fh.card_showing())
	elif k == 600:
		fh.source.append("LEVEL UP! Bellmire reaches a new tier 9")
	elif k > 600 and k < 699:
		pass
	elif k == 700:
		print("U232_A shown=%d cap=%d painted=%s" % [fh._shown.size(), fh._cap(), _texts(fh)])
		fh.source.append("Odo mended a fence 3")
	elif k == 1100:
		var tx := _texts(fh)
		var lv := false
		for s in tx:
			if String(s).contains("LEVEL UP"):
				lv = true
		var inshown := false
		for e in fh._shown:
			if String(e["text"]).contains("LEVEL UP"):
				inshown = true
		print("U232_B shown=%d cap=%d painted=%s levelup_painted=%s levelup_in_shown=%s" % [fh._shown.size(), fh._cap(), tx, lv, inshown])
		print("U232_PRI shown_pri=%s chrome=%s budget=%s" % [fh._shown.map(func(e): return e["pri"]), fh._chrome, fh._chrome_h() if fh._chrome else -1])
		print("U232_C pending=%d shown_texts=%s" % [fh._pending.size(), fh._shown.map(func(e): return e["text"])])
		if inshown and not lv:
			_fails += 1
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/s150.png"))
		print("U232_DONE fails=%d" % _fails)
		return true
	return false
