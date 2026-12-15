extends "res://fx/shared/fx.gd"
## fx.gd plus layers that play on stop() instead of on play(): a bolt's last puff of sparks, a ward
## blinking off, a shock ring as a shield drops. Use it like fx.gd. beam_stop.gd is the same for beams.
##
## metadata/on_stop = <seconds> on a direct child of the effect:
##   a one-shot particle layer   play() does not start it. It plays that many seconds after stop()
##                               (0 = as stop() is called).
##   a light whose metadata/light is {"energy", "fade"} (High and Extra High scenes)
##                               dark while the effect runs. It flashes that many seconds after stop().
## Don't give such a child metadata/delay too, and don't put on_stop on a looping layer or a flickering light.
##
## metadata/blink = {"times": [seconds, ...], "on": seconds, "length": seconds} on a light that stays on until stop()
## (its metadata/light is {"energy"} or {"energy", "flicker"}): the light is lit only for `on` seconds from each of
## those times, in a pattern `length` seconds long that repeats until stop(). Give it the times of the effect's
## loop sound and the light blinks on the beat. Don't give such a light metadata/delay or on_stop.
##
## stop() a second time, or before play(), plays none of them. play() after stop() (a pooled effect, auto_free
## off) hides them again and cancels the ones still waiting. With auto_free on, the node frees itself 1.5 s
## after the last layer has finished, the on-stop ones included. Their waits pause with the game, like fx.gd's.
## Only fx.gd's play(), stop() and auto_free are used, so this works on top of any version of fx.gd.

var _late: Array[Tween] = []  # on-stop layers still waiting, their lights' flashes, and the free after stop()
var _live := false  # play() was called and stop() not yet
var _blinks: Array[Tween] = []  # the patterns of the blinking lights


func play() -> void:
	super()
	_live = true
	arm(self)
	_blink()


func stop() -> void:
	for tween in _blinks:  # the lights stay as they are; fx.gd's stop() fades them out
		tween.kill()
	_blinks.clear()
	if not _live:
		super()
		return
	_live = false
	var auto := auto_free
	auto_free = false  # fx.gd would free the node 1.5 s after its longest lifetime: fire() counts the on-stop waits in
	super()
	auto_free = auto
	fire(self, auto)


func _blink() -> void:
	for tween in _blinks:
		tween.kill()
	_blinks.clear()
	for child in get_children():
		if child is Light3D and child.has_meta(&"blink"):
			var s: Dictionary = child.get_meta(&"blink")
			var length: float = s.get("length", 2.0)
			var tween := create_tween()
			tween.tween_method(_blink_at.bind(child, s, length), 0.0, 86400.0, 86400.0)  # one long run: nothing to drift at a loop's seam
			_blinks.append(tween)


static func _blink_at(at: float, light: Light3D, s: Dictionary, length: float) -> void:
	at = fmod(at, length)
	var on: float = s.get("on", 0.08)
	var lit := false
	for time: float in s.get("times", []):
		lit = lit or (at >= time and at < time + on)
	light.visible = lit  # only the visibility: the energy stays fx.gd's


## For play(): cancels what the last stop() left waiting and hides every on-stop child. `fx` is a node with this
## script or beam_stop.gd.
static func arm(fx) -> void:
	for tween: Tween in fx._late:
		tween.kill()
	fx._late.clear()
	for child in fx.get_children():
		if child.has_meta(&"on_stop"):
			child.hide()  # a hidden layer draws and simulates nothing, whatever play() has just done to it
			if child is CPUParticles3D or child is GPUParticles3D:
				child.emitting = false


## For stop(): starts every on-stop child after its wait and, if `then_free`, frees the node 1.5 s after the last layer.
static func fire(fx, then_free: bool) -> void:
	var longest := 0.0
	for child in fx.get_children():
		var wait: float = child.get_meta(&"on_stop", -1.0)
		if child is CPUParticles3D or child is GPUParticles3D:
			longest = maxf(longest, maxf(wait, 0.0) + child.lifetime)
			if wait >= 0.0:
				var tween: Tween = fx.create_tween()
				tween.tween_callback(_start.bind(child)).set_delay(wait)
				fx._late.append(tween)
		elif child is Light3D and wait >= 0.0:
			var s: Dictionary = child.get_meta(&"light", {})
			var fade: float = s.get("fade", 0.3)
			longest = maxf(longest, wait + fade)
			var tween: Tween = fx.create_tween()
			tween.tween_method(_flash.bind(child), s.get("energy", 1.0), 0.0, fade).set_delay(wait)
			tween.tween_callback(child.hide)
			fx._late.append(tween)
	if then_free:
		var tween: Tween = fx.create_tween()
		tween.tween_callback(fx.queue_free).set_delay(longest + 1.5)
		fx._late.append(tween)


static func _start(layer: Node3D) -> void:
	layer.show()
	layer.restart()


static func _flash(energy: float, light: Light3D) -> void:
	light.light_energy = energy
	light.show()  # every frame: fx.gd's stop() fades all lights out and hides them 0.3 s later, this one too
