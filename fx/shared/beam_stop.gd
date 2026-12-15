extends "res://fx/shared/beam.gd"
## beam.gd plus layers that play on stop() instead of on play() (a shock ring as the beam shuts off).
## Use it like beam.gd. metadata/on_stop = <seconds> on a direct child works exactly as fx_stop.gd describes;
## such a layer can have metadata/beam too (an "end" layer plays where the beam hits when it stops).

const FxStop := preload("res://fx/shared/fx_stop.gd")

var _late: Array[Tween] = []  # see fx_stop.gd
var _live := false


func play() -> void:
	super()
	_live = true
	FxStop.arm(self)


func stop() -> void:
	if not _live:
		super()
		return
	_live = false
	var auto := auto_free
	auto_free = false
	super()
	auto_free = auto
	FxStop.fire(self, auto)
