extends Node
## Playable mode: E talks to whoever is beside you, or uses the place you stand at: the shop yards, the
## bank and the job board. The work is done by the town's own roster, bank, inn and errand code, so prices
## and rules are the stream's. Play mode runs on a copy of the saves and writes nothing.

const UI := preload("res://scripts/player/ui.gd")
const Icon := preload("res://scripts/player/icon.gd")
const FACE := {"blacksmith": "weapon", "armorer": "armour", "apothecary": "potion", "store": "goods", "tavern": "room",
	"bank": "gold", "jobs": "job", "talk": "class_bard"}
const REACH := 4.0
const DOOR_REACH := 3.0
const TALK := 2.8
const TITLES := {"blacksmith": "the smithy", "armorer": "the armourer", "apothecary": "the apothecary",
	"store": "the store", "tavern": "the inn", "bank": "the bank", "jobs": "the job board"}
const WORK_RATE := 6.0          # your own work counts this much faster than a watched hero's

var arena: Node
var town: Node3D
var player: Node3D
var uid := ""
var places: Array = []          # [kind, position]
var open := ""                  # the place or "talk" whose panel is up
var _at := Vector3.ZERO
var _who: Townsfolk
var _options: Array = []        # [label, Callable]
var _prompt: Label
var _panel: PanelContainer
var _title: Label
var _text: Label
var _buttons: VBoxContainer
var _marker: Label3D
var _work_at := Vector3.ZERO
var _work_for := ""
var _paid := ""
var _sel := 0                   # the row a controller is on
var _shown_pad := false
var _plate: PanelContainer      # behind the "press E" line
var _face: Control
var _purse: Label
var _detail: Label
var _type: Tween

func setup(a: Node) -> void:
	arena = a
	town = a.town
	player = a.player
	uid = player.body.user_id
	for sh in town.shops:
		places.append([String(sh[0]), _ground((sh[1] as Vector3) + (sh[2] as Vector3) * 2.2)])
	for plot in town.plots:
		if TITLES.has(String(plot.get("shop", ""))) and plot.has("door"):
			places.append(["door", _ground(plot["door"]), String(plot["shop"])])
	var market: Vector3 = town._market_pos
	_post("bank", _ground(town._post_clear(market + Vector3(-9.0, 0.0, 5.0), 0.8)), "BANK")
	_post("jobs", _ground(town._post_clear(market + Vector3(10.0, 0.0, 5.0), 0.8)), "JOB BOARD")
	_marker = _sign("WORK HERE", Color(1.0, 0.85, 0.3))
	_marker.visible = false
	_build()

func _ground(p: Vector3) -> Vector3:
	p.y = town.height_at(p.x, p.z)
	return p

func _sign(text: String, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 72
	l.pixel_size = 0.004
	l.outline_size = 18
	l.modulate = col
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font = UI.title_font()
	town.add_child(l)
	return l

func _post(kind: String, at: Vector3, text: String) -> void:
	places.append([kind, at])
	var post := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.18, 2.2, 0.18)
	post.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.21, 0.12)
	post.material_override = mat
	town.add_child(post)
	post.global_position = at + Vector3(0, 1.1, 0)
	_sign(text, Color(1.0, 0.9, 0.55)).global_position = at + Vector3(0, 2.5, 0)

func _build() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 42
	add_child(layer)
	_plate = PanelContainer.new()
	_plate.theme = UI.theme()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_theme_stylebox_override("panel", UI.box("tip"))
	layer.add_child(_plate)
	_plate.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_plate.offset_top = -214
	_plate.offset_bottom = -214
	_plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt = UI.label(_plate, "", 22, Color(1.0, 0.92, 0.6))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plate.visible = false
	_panel = PanelContainer.new()
	_panel.theme = UI.theme()
	layer.add_child(_panel)
	_panel.add_child(UI.torchlight(0.11))
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(450, 0)
	v.add_theme_constant_override("separation", 9)
	_panel.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)
	_face = Icon.new("unknown", 64)
	top.add_child(_face)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(names)
	_title = UI.label(names, "", 24, UI.GOLD, true)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size = Vector2(370, 0)
	UI.shimmer(_title)
	_purse = UI.label(names, "", 17, UI.MUTED)
	var rule := ColorRect.new()
	rule.color = Color(UI.GOLD_DIM, 0.8)
	rule.custom_minimum_size = Vector2(0, 2)
	v.add_child(rule)
	_text = UI.label(v, "", 20)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(450, 0)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 6)
	v.add_child(_buttons)
	_detail = UI.label(v, "", 17, UI.MUTED)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(450, 0)
	_panel.visible = false

# ---------------------------------------------------------------- what is in reach

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## [kind, position, townsperson or null], or [] when nothing is near
func near() -> Array:
	var me: Vector3 = player.body.global_position
	var best: Array = []
	if arena.below != null:
		if arena.below.active():
			return arena.below.near()
		if arena.below.enabled() and town._scar_info.has("mouth") and _flat(me, town._scar_info["mouth"]) < 6.0:
			return ["scar", town._scar_info["mouth"], null]
	if player.room != null:       # indoors: only the way out and the bar
		if _flat(me, player.room.door_spot()) < 1.8:
			return ["exit", player.room.door_spot(), null]
		if _flat(me, player.room.bar_spot()) < 2.6:
			return [player.room.kind, player.room.bar_spot(), null]
		return []
	var bd := REACH
	for p in places:
		var d := _flat(me, p[1])
		if d < bd and (p[0] != "door" or d < DOOR_REACH):
			bd = d
			best = [p[0], p[1], null, p[2] if p.size() > 2 else ""]
	if not best.is_empty() and best[0] == "door":
		return best                # a door beats whoever is loitering by it
	var td := minf(TALK, bd)
	for v in town.people:
		if not is_instance_valid(v) or v == player.body or not (v as Node3D).is_visible_in_tree():
			continue
		var d2 := _flat(me, (v as Node3D).global_position)
		if d2 < td and not TITLES.has(String(v.role)):
			td = d2
			best = ["talk", (v as Node3D).global_position, v]
	return best

func interact() -> void:
	if open != "":
		close()
		return
	if arena.below != null and arena.below.active():
		arena.below.interact()
		return
	var n := near()
	if n.is_empty():
		return
	if n[0] == "scar":
		arena.below.go_down()
		return
	if n[0] == "door":
		# out again to a spot clear of the wall
		player.enter(_ground(town._post_clear(n[1], 0.4)), String(n[3]))
		return
	if n[0] == "exit":
		player.leave()
		return
	open = String(n[0])
	_at = n[1]
	_who = n[2]
	if open == "talk":
		var line := _line(_who)
		_who.rotation.y = atan2(player.body.global_position.x - _who.global_position.x, player.body.global_position.z - _who.global_position.z)
		_show("%s, %s" % [_who.person_name, String(_who.role).replace("_", " ")], "\"%s\"" % line)
	else:
		_show(String(TITLES.get(open, open)).capitalize(), "What will it be?")

func close() -> void:
	open = ""
	_sel = 0
	_who = null
	if _panel.visible:
		UI.sfx(self, "close")
	_panel.visible = false

func _line(v: Townsfolk) -> String:
	var lines: Array = v.shout_lines if not v.shout_lines.is_empty() else Townsfolk._trade_bark_for(v.role)
	if lines.is_empty():
		lines = (LorePool._lore.get("town_life", {}) as Dictionary).get("market", [])
	if lines.is_empty():
		return "Good day to you."
	return String(lines[randi() % lines.size()]).replace("{name}", String(arena.me["h"]["name"]))

# ---------------------------------------------------------------- the panel

## the choices at a place, each a [label, Callable returning the answer]
func options() -> Array:
	var r: Roster = town.roster
	var h: Dictionary = arena.me["h"]
	var out: Array = []
	match open:
		"talk":
			out.append(["Tell me more", func() -> String: return "\"%s\"" % _line(_who)])
		"blacksmith":
			var w := int(h.get("weapon", 0)) + 1
			if w < Roster.WEAPONS.size() and not bool(Roster.WEAPONS[w].get("found", false)):
				out.append(["Better weapon (%d gold or less)" % r.cost_for(h, int(Roster.WEAPONS[w]["cost"]), "smithy"),
					func() -> String: return r.buy_weapon(uid)])
		"armorer":
			var a := int(h.get("armour", 0)) + 1
			if a < Roster.ARMOUR.size() and not bool(Roster.ARMOUR[a].get("found", false)):
				out.append(["Better armour (%d gold or less)" % r.cost_for(h, int(Roster.ARMOUR[a]["cost"]), "smithy"),
					func() -> String: return r.buy_armour(uid)])
		"apothecary", "store":
			out.append(["A potion (%d gold or less)" % r.cost_for(h, Roster.POTION_COST, "chandler"), func() -> String: return r.buy_potion(uid)])
			if open == "store":
				out.append(["Lamp oil (%d gold or less)" % r.cost_for(h, Roster.OIL_COST, "chandler"), func() -> String: return r.buy_oil(uid)])
		"tavern":
			out.append(["Rest by the fire (full health)", func() -> String:
				arena.me["hp"] = arena.me["max"]
				return "You rest a while and feel whole again."])
			var tier := int(h.get("room_tier", 0))
			if tier == 0:
				out.append(["Rent a bunk (%d gold)" % int(Inn.TIERS["bunk"]["cost"]), func() -> String: return town.inn.rent(uid, "bunk")])
			elif tier < 4:
				out.append(["A better room", func() -> String: return town.inn.upgrade(uid)])
		"bank":
			out.append(["Deposit 10", func() -> String: return town.bank.deposit(uid, 10)])
			out.append(["Deposit all", func() -> String: return town.bank.deposit(uid, int(h.get("gold", 0))) if int(h.get("gold", 0)) > 0 else "Your purse is empty."])
			out.append(["Withdraw 10", func() -> String: return town.bank.withdraw(uid, 10)])
			out.append(["Withdraw all", func() -> String: return town.bank.withdraw(uid, town.bank.balance(uid)) if town.bank.balance(uid) > 0 else "You have nothing banked."])
		"jobs":
			if String(h.get("errand", "")) == "":
				for j: Dictionary in town.errand.posted():
					out.append(["%s, for %s (%d gold)" % [j.get("title", j.get("id")), j.get("giver", "the town"), town.errand._pay(int(j.get("pay_band", 1)))],
						func() -> String: return town.errand.accept(uid, String(j.get("id", "")))])
	return out

## what the choice under the cursor would give you, next to what you have
func _about(label: String) -> String:
	var h: Dictionary = arena.me["h"]
	if label.begins_with("Better weapon"):
		var w := int(h.get("weapon", 0))
		var now: Dictionary = Roster.WEAPONS[w]
		var then: Dictionary = Roster.WEAPONS[mini(w + 1, Roster.WEAPONS.size() - 1)]
		return "▲ Damage %dd%d → %dd%d\n▲ Attack +%d → +%d" % [now["dice"][0], now["dice"][1], then["dice"][0], then["dice"][1], now["atk"], then["atk"]]
	if label.begins_with("Better armour"):
		var i := int(h.get("armour", 0))
		var now: Dictionary = Roster.ARMOUR[i]
		var then: Dictionary = Roster.ARMOUR[mini(i + 1, Roster.ARMOUR.size() - 1)]
		return "▲ Health +%d → +%d\n▲ Armour +%d → +%d" % [now["hp"], then["hp"], now["ac"], then["ac"]]
	if label.begins_with("A potion"):
		return "Drink it in a fight for half your health back."
	if label.begins_with("Lamp oil"):
		return "Light for the floors below."
	if label.begins_with("Rest"):
		return "No charge."
	if label.begins_with("Rent") or label.begins_with("A better room"):
		return "A room of your own at the inn."
	return ""

static func _icon_for(label: String) -> String:
	for pair: Array in [["Better weapon", "weapon"], ["Better armour", "armour"], ["A potion", "potion"], ["Lamp oil", "oil"],
			["Rest", "second_wind"], ["Rent", "room"], ["A better room", "room"], ["Deposit", "gold"], ["Withdraw", "gold"], ["Tell me", "class_bard"], ["Leave", "disengage"]]:
		if label.begins_with(pair[0]):
			return pair[1]
	return "job"

func _status() -> String:
	var h: Dictionary = arena.me["h"]
	var s := "Purse: %d gold" % int(h.get("gold", 0))
	if open == "bank":
		s += "   ·   Banked: %d" % town.bank.balance(uid)
	elif open in ["apothecary", "store"]:
		s += "   ·   Potions: %d" % int(h.get("potions", 0))
	elif open == "jobs" and String(h.get("errand", "")) != "":
		s += "\nYou are on a job: %s. Follow the WORK HERE sign." % h["errand"]
	return s

func _show(title: String, text: String) -> void:
	var fresh := not _panel.visible
	_title.text = title
	_text.text = text
	_face.call("show_id", FACE.get(open, "unknown"))
	_purse.text = "" if open == "talk" else _status()
	_options = options()
	for c in _buttons.get_children():
		_buttons.remove_child(c)
		c.queue_free()
	for i in range(_options.size()):
		_button(String(_options[i][0]), choose.bind(i))
	_button("Leave", close)
	_sel = clampi(_sel, 0, _options.size())
	_detail.text = ""
	_mark()
	_panel.visible = true
	_place.call_deferred()
	if fresh:
		UI.open_anim(_panel)
	# the words arrive as they are spoken
	if _type != null:
		_type.kill()
	if UI.fx() == "off":
		_text.visible_ratio = 1.0
	else:
		_text.visible_ratio = 0.0
		_type = _text.create_tween()
		_type.tween_property(_text, "visible_ratio", 1.0, clampf(text.length() / 70.0, 0.15, 1.6))

## down the left side, under your own frame, once the words have wrapped
func _place() -> void:
	_panel.reset_size()
	var tall := get_viewport().get_visible_rect().size.y
	_panel.position = Vector2(28.0, clampf((tall - _panel.size.y) * 0.5, 170.0, maxf(170.0, tall - _panel.size.y - 24.0)))

func _button(text: String, then: Callable) -> void:
	var b := UI.button(_buttons, "", then)
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 19)
	var icon: Control = Icon.new(_icon_for(text), 30)
	icon.position = Vector2(9, 7)
	icon.size = Vector2(30, 30)
	b.add_child(icon)
	var about := _about(text)
	b.mouse_entered.connect(func() -> void:
		_detail.text = about
		_place.call_deferred())
	b.mouse_exited.connect(func() -> void:
		_detail.text = ""
		_place.call_deferred())

## rows read "1 ..." for keys; on a controller the chosen row wears the arrow
func _mark() -> void:
	_shown_pad = player.pad
	var rows := _buttons.get_children()
	for i in range(rows.size()):
		var leave := i == _options.size()
		var label := "Leave" if leave else String(_options[i][0])
		var b := rows[i] as Button
		if player.pad:
			b.text = "              " + label + ("   (B)" if leave else "")
			b.add_theme_stylebox_override("normal", UI.box("button_hover" if i == _sel else "button"))
			if i == _sel:
				_detail.text = _about(label)
		else:
			b.text = "              %s   %s" % ["E" if leave else str(i + 1), label]
			b.add_theme_stylebox_override("normal", UI.box("button"))

func move_pick(by: int) -> void:
	if open != "":
		_sel = wrapi(_sel + by, 0, _options.size() + 1)
		_mark()

func take_pick() -> void:
	if open == "":
		return
	if _sel >= _options.size():
		close()
	else:
		choose(_sel)

func choose(i: int) -> void:
	if open == "" or i < 0 or i >= _options.size():
		return
	var label := String(_options[i][0])
	var gold := int(arena.me["h"].get("gold", 0))
	var answer := String((_options[i][1] as Callable).call())
	if int(arena.me["h"].get("gold", 0)) != gold:
		UI.sfx(self, "coin")
		if label.begins_with("Better"):
			UI.sfx(self, "equip")
	elif label.begins_with("Better") or label.begins_with("A potion") or label.begins_with("Lamp") or label.begins_with("Rent"):
		UI.sfx(self, "error")
	player.body.refresh()
	_show(_title.text, answer)

# ---------------------------------------------------------------- jobs, done with your own hands

func _process(delta: float) -> void:
	if arena == null or _panel == null:
		return
	if open != "" and _flat(player.body.global_position, _at) > REACH + 1.5:
		close()
	var n := near() if open == "" else []
	_plate.visible = _prompt.text != "" and open == ""
	_plate.reset_size()
	_prompt.text = ""
	if open != "" and player.pad != _shown_pad:
		_mark()
	var k: String = preload("res://scripts/player/store.gd").prompt("use", player.pad)
	if arena.below != null and arena.below.active():
		if not n.is_empty():
			_prompt.text = "%s   %s" % [k, arena.below.prompt(n)]
		return
	if not n.is_empty():
		match String(n[0]):
			"scar": _prompt.text = "%s   Go down into the scar" % k
			"talk": _prompt.text = "%s   Talk to %s" % [k, n[2].person_name]
			"door": _prompt.text = "%s   Go into %s" % [k, TITLES[n[3]]]
			"exit": _prompt.text = "%s   Step outside" % k
			_: _prompt.text = "%s   Use %s" % [k, TITLES.get(n[0], n[0])]
	_work(delta)

func _work(delta: float) -> void:
	var h: Dictionary = arena.me["h"]
	var job := String(h.get("errand", ""))
	if job == "":
		if _work_for != "":
			arena.say(_paid if _paid != "" else "Job done. The pay is in your purse.")
			_paid = ""
		_work_for = ""
		_marker.visible = false
		return
	var kind := String(h.get("errand_kind", ""))
	if _work_for != job:
		_work_for = job
		var spot: Vector3 = town.errand._work_spot(kind, player.body.global_position)
		if spot == Vector3.ZERO:
			spot = town._market_pos
		if kind in ["mine", "wood", "camp", "hunt"]:
			spot += Vector3(-spot.x, 0.0, -spot.z).normalized() * (15.0 if kind == "camp" else 3.0)
		_work_at = _ground(spot)
		_marker.visible = true
	var d := _flat(player.body.global_position, _work_at)
	_marker.global_position = _work_at + Vector3(0, 3.0, 0)
	_marker.text = "WORK HERE\n%d m" % int(d)
	_marker.pixel_size = 0.004 * clampf(d / 12.0, 1.0, 8.0)
	_marker.no_depth_test = true
	if d > 6.0 or not player.still() or player.frozen:
		return
	h["errand_worked"] = float(h.get("errand_worked", 0.0)) + delta * WORK_RATE
	var ap: AnimationPlayer = player.body._anim
	if ap != null and ap.current_animation != "Interact":
		Rig.play(ap, "Interact")
	var left: float = (town.errand.WORK_NEEDED - float(h["errand_worked"])) / WORK_RATE
	_prompt.text = "Working... %d s" % ceili(maxf(left, 0.0))
	if left <= 0.0:
		h["errand_at"] = Time.get_unix_time_from_system() - town.errand.DURATION
		var pay := int(h.get("errand_pay", 0))
		var before := int(h.get("gold", 0))
		town.errand._check_complete(h, uid)
		# the town takes gear upkeep on pay day, so the purse can end up lower than it was: say so
		var upkeep := before + pay - int(h.get("gold", 0))
		_paid = "Job done: %d gold%s." % [pay, (", less %d for gear upkeep" % upkeep) if upkeep > 0 else ""]
