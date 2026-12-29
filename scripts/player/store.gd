extends RefCounted
## Playable mode's own files, apart from the stream game's saves:
##   user://play_settings.cfg   volume, camera, keys, controller buttons
##   user://play_save.json      your own hero as you left them, and how far the guided start got
## The live roster is never written (playable mode blocks every roster write).

const SETTINGS := "user://play_settings.cfg"
const SAVE := "user://play_save.json"

const KEY_ORDER := ["fwd", "back", "left", "right", "walk", "target", "use", "slot1", "slot2", "slot3", "slot4", "slot5", "slot6", "slot7"]
const PAD_ORDER := ["target", "use", "slot1", "slot2", "slot3", "slot4"]
const NAMES := {"fwd": "Walk forward", "back": "Walk back", "left": "Walk left", "right": "Walk right", "walk": "Walk slowly (hold)",
	"target": "Next target", "use": "Talk / use", "slot1": "Ability 1", "slot2": "Ability 2", "slot3": "Ability 3", "slot4": "Ability 4",
	"slot5": "Second Wind", "slot6": "Sprint", "slot7": "Potion"}
const DEF_KEYS := {"fwd": KEY_W, "back": KEY_S, "left": KEY_A, "right": KEY_D, "walk": KEY_SHIFT, "target": KEY_TAB, "use": KEY_E,
	"slot1": KEY_1, "slot2": KEY_2, "slot3": KEY_3, "slot4": KEY_4, "slot5": KEY_5, "slot6": KEY_6, "slot7": KEY_7}
const DEF_PAD := {"target": JOY_BUTTON_LEFT_SHOULDER, "use": JOY_BUTTON_A, "slot1": JOY_BUTTON_X, "slot2": JOY_BUTTON_Y, "slot3": JOY_BUTTON_B, "slot4": JOY_BUTTON_RIGHT_SHOULDER}
const DEF_OPT := {"master": 1.0, "music": 0.8, "effects": 1.0, "ambience": 0.8, "mouse": 1.0, "stick": 1.0, "invert_y": false, "fov": 70.0, "guide": true, "clean": false, "shake": true, "hitstop": true, "camps": true, "chat": false, "ui_fx": "full"}
const PAD_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3"}

static var keys := DEF_KEYS.duplicate()
static var pad := DEF_PAD.duplicate()
static var opt := DEF_OPT.duplicate()

static func key_name(action: String) -> String:
	return OS.get_keycode_string(int(keys[action]))

static func pad_name(button: int) -> String:
	return String(PAD_NAMES.get(button, "button %d" % button))

## the word on a prompt for an action, for whichever device was touched last
static func prompt(action: String, on_pad: bool) -> String:
	if not on_pad:
		return key_name(action)
	if pad.has(action):
		return pad_name(int(pad[action]))
	return {"slot5": "LT+X", "slot6": "LT+Y", "slot7": "LT+B"}.get(action, "")

static func load_settings() -> void:
	keys = DEF_KEYS.duplicate()
	pad = DEF_PAD.duplicate()
	opt = DEF_OPT.duplicate()
	var c := ConfigFile.new()
	if c.load(SETTINGS) != OK:
		return
	for k in keys:
		keys[k] = int(c.get_value("keys", k, keys[k]))
	for k in pad:
		pad[k] = int(c.get_value("pad", k, pad[k]))
	for k in opt:
		var v = c.get_value("opt", k, opt[k])
		if typeof(v) == typeof(opt[k]):
			opt[k] = v

static func save_settings() -> void:
	var c := ConfigFile.new()
	for k in keys:
		c.set_value("keys", k, keys[k])
	for k in pad:
		c.set_value("pad", k, pad[k])
	for k in opt:
		c.set_value("opt", k, opt[k])
	c.save(SETTINGS)

## bind an action; whatever held that key or button takes the old one, so nothing is ever unbound
static func bind(table: Dictionary, action: String, code: int) -> void:
	for k in table:
		if k != action and int(table[k]) == code:
			table[k] = table[action]
	table[action] = code

static func apply_volume() -> void:
	for pair in [["Master", "master"], ["Music", "music"], ["Sfx", "effects"], ["Ambience", "ambience"]]:
		var i := AudioServer.get_bus_index(pair[0])
		if i >= 0:
			var v := float(opt[pair[1]])
			AudioServer.set_bus_mute(i, v <= 0.001)
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))

# ---------------------------------------------------------------- the play save

static func read_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	return d if typeof(d) == TYPE_DICTIONARY else {}

## written beside and then swapped in, so a crash mid-write never leaves half a save
static func write_save(data: Dictionary) -> void:
	var f := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	var dir := DirAccess.open("user://")
	if dir != null:
		if dir.file_exists(SAVE.get_file()):
			dir.copy(SAVE, SAVE + ".bak")
		dir.rename(SAVE + ".tmp", SAVE)

static func forget_save() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.open("user://").rename(SAVE, SAVE + ".old")
