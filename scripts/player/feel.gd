extends CanvasLayer
## What a blow feels like, and the moments worth a clip: the view jolts and reddens when you are hit, your critical
## hits hold for a beat, and a level or a fallen lord gets a banner. Shake and hit pause are switches in Settings.

const Store := preload("res://scripts/player/store.gd")
const PAUSE := 0.06         # s of real time a critical hit holds the world

var arena: Node
var player: Node3D
var shakes := 0             # tests read these
var pauses := 0
var banners := 0
var _last_hp := -1.0
var _who := ""
var _level := 0
var _flash: ColorRect
var _banner: Label
var _sub: Label
var _banner_t := 0.0
var _boss: Monster
var _pausing := false
var _queue: Array = []      # banners waiting their turn

func setup(a: Node) -> void:
	arena = a
	player = a.player
	layer = 43
	_flash = ColorRect.new()
	_flash.color = Color(0.8, 0.0, 0.0, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_banner = _line(64, Color(1.0, 0.84, 0.3), 260)
	_sub = _line(28, Color(1.0, 0.95, 0.85), 340)
	Monster.on_hurt = _foe_hurt

func _line(size: int, col: Color, top: float) -> Label:
	var l: Label = arena.hud._label(self, size, col)
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.offset_left = -700
	l.offset_right = 700
	l.offset_top = top
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	return l

func _exit_tree() -> void:
	Monster.on_hurt = Callable()
	if _pausing:
		Engine.time_scale = 1.0

func banner(head: String, sub := "") -> void:
	banners += 1
	if _banner_t > 0.5:
		_queue.append([head, sub])
		return
	_show(head, sub)

func _show(head: String, sub: String) -> void:
	_banner.text = head
	_sub.text = sub
	_banner_t = 4.0
	Sfx.play("coin", -2.0)

func _foe_hurt(m: Monster, amount: float, crit: bool) -> void:
	if player.body == null or not is_instance_valid(player.body):
		return
	if arena.coop != null:
		arena.coop.on_hurt(m, amount, crit)
	if m.global_position.distance_to(player.body.global_position) > 26.0:
		return
	if bool(m.def.get("boss", false)):
		_boss = m
	if not crit:
		return
	player.nudge(0.05)
	if bool(Store.opt["hitstop"]) and not _pausing and is_equal_approx(Engine.time_scale, 1.0):
		_pausing = true
		pauses += 1
		Engine.time_scale = 0.05
		get_tree().create_timer(PAUSE, true, false, true).timeout.connect(func() -> void:
			Engine.time_scale = 1.0
			_pausing = false)

func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.001)
	_flash.color.a = maxf(0.0, _flash.color.a - real * 0.8)
	_banner_t -= real
	if _banner_t <= 0.5 and not _queue.is_empty():
		var next: Array = _queue.pop_front()
		_show(next[0], next[1])
	_banner.modulate.a = clampf(_banner_t, 0.0, 1.0)
	_sub.modulate.a = _banner.modulate.a
	if arena == null or arena.me.is_empty():
		return
	var me: Dictionary = arena.me
	var hp := float(me["hp"])
	var h: Dictionary = me["h"]
	var who := "below" if arena.below != null and arena.below.active() else "above"
	if who == _who and _last_hp >= 0.0 and hp < _last_hp - 0.5:
		var share := (_last_hp - hp) / maxf(1.0, float(me["max"]))
		shakes += 1
		player.nudge(clampf(share * 1.2, 0.03, 0.3))
		_flash.color.a = clampf(0.08 + share, 0.0, 0.4)
	_who = who
	_last_hp = hp
	var level := int(h.get("level", 1))
	if _level > 0 and level > _level:
		banner("LEVEL %d" % level, "%s grows stronger" % h["name"])
		if player.body != null:
			Spells.fx(player.town, "heal", player.body.global_position, 1.4)
	_level = level
	if _boss != null:
		if not is_instance_valid(_boss) or _boss.state == Monster.S.DEAD:
			var name := String(_boss.def.get("name", "The lord")) if is_instance_valid(_boss) else "The lord"
			banner("%s HAS FALLEN" % name.to_upper(), "Brought down by %s" % h["name"])
			_boss = null
