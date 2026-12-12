extends Node
## SV-199: music autoload. Thin companion to the existing Sfx mood system
## in sfx.gd. This autoload exists so AudioBank.play_music can delegate to
## one owner without forcing Sfx's state machine to expand.
##
## Scope: ONE-SHOT stingers (victory, defeat) and future loop-swap hooks
## that Mr E can wire. The intent is non-invasive: Sfx continues to own
## mood beds (day/night/raid/delve); Music one-shots a stinger that ducks
## the master bus, nothing more. That avoids two beds fighting.

const DUCK_DB := -6.0
const DUCK_HOLD_S := 6.0

var _one_shot: AudioStreamPlayer
var _bed: AudioStreamPlayer
var _bed_path: String = ""
var _duck_tween: Tween

func _ready() -> void:
	_one_shot = AudioStreamPlayer.new()
	_one_shot.name = "OneShot"
	add_child(_one_shot)
	_bed = AudioStreamPlayer.new()
	_bed.name = "Bed"
	_bed.volume_db = -14.0
	add_child(_bed)

## one_shot: play a stinger (victory / defeat). Ducks any current bed for
## DUCK_HOLD_S then eases back. Safe on a missing resource (no-op).
func one_shot(path: String, _fade_s: float = 2.0) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var stream := ResourceLoader.load(path) as AudioStream
	if stream == null:
		return
	_one_shot.stream = stream
	_one_shot.volume_db = -2.0
	_one_shot.play()
	# Duck the bed.
	if _bed.playing:
		if _duck_tween != null and _duck_tween.is_valid():
			_duck_tween.kill()
		_duck_tween = create_tween()
		_duck_tween.tween_property(_bed, "volume_db", DUCK_DB, 0.3)
		_duck_tween.tween_interval(DUCK_HOLD_S)
		_duck_tween.tween_property(_bed, "volume_db", -14.0, 2.0)

## bed: start or crossfade into a looping music bed. Unused by default in
## SV-199 (Sfx already owns the mood beds). Reserved for SV-200+ when Mr E
## chooses to swap to these wavs.
func bed(path: String, fade_s: float = 2.0) -> void:
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if path == _bed_path and _bed.playing:
		return
	_bed_path = path
	var stream := ResourceLoader.load(path) as AudioStream
	if stream == null:
		return
	# Crossfade: fade down, swap, fade up.
	var t := create_tween()
	if _bed.playing:
		t.tween_property(_bed, "volume_db", -60.0, max(0.1, fade_s * 0.5))
	t.tween_callback(func() -> void:
		_bed.stream = stream
		_bed.volume_db = -60.0
		_bed.play())
	t.tween_property(_bed, "volume_db", -14.0, max(0.1, fade_s * 0.5))

func stop_bed(fade_s: float = 2.0) -> void:
	if not _bed.playing:
		return
	var t := create_tween()
	t.tween_property(_bed, "volume_db", -60.0, max(0.1, fade_s))
	t.tween_callback(_bed.stop)
	_bed_path = ""
