class_name Soundtrack
extends Node
## 18 Dec: the one music slot, the voice lines, the weather ambience and the sound settings (M).
## Files: assets/audio/{music,voice,ambience} (see assets/audio/AUDIO_MANIFEST.md). A missing file is skipped and logged once.
## Music never holds more than two streams: two players, a 2 s crossfade for every change and for every loop seam.
## Sfx keeps the sound effects, the town wind and the positional beds; while this node lives, Sfx plays no music of its own.

const DIR := "res://assets/audio/"
const SafeFile := preload("res://scripts/safe_file.gd")
const SETTINGS := "user://settings.json"
const FADE := 2.0
const SILENT := -60.0
const DUCK_DB := -6.0
const MUSIC_DB := -14.0        # the Music bus at full slider: the cap (same as Sfx.BUS_DB)
const VOICE_DB := -6.0         # the Voice bus at full slider
const AMB_DB := -20.0          # the Ambience bus at full slider
const WEATHER_GAIN := {"weather_rain_loop": 5.0, "weather_wind_snow_loop": -5.0}   # both about 12 dB under the music
const VOICE_LATE_S := 8.0
const HERO_NEAR_SHRINE := 10.0
const HERO_NEAR_PEN := 5.0
const CAM_NEAR_PEN := 24.0
const WELCOME_GAP_S := 300.0

## a track that is not made yet falls back to one that is
const FALLBACK := {"dungeon_abyss_loop": "dungeon_deep_loop", "shadow_hall_loop": "shrine_ambient_loop",
		"coven_loop": "shrine_ambient_loop", "season_spring_loop": "town_night_loop", "season_summer_loop": "menagerie_day_loop",
		"season_autumn_loop": "town_night_loop", "season_winter_loop": "town_night_loop", "sub_feast_loop": "festival_grand_loop",
		"tavern_tune_2": "tavern_tune_1", "tavern_tune_3": "tavern_tune_1",
		"season_start_fanfare": "town_crier_fanfare"}
## state -> track; the order of ORDER is the priority, highest first
const TRACKS := {"dragon": "dragon_shadow_overture", "boss": "combat_loop_boss", "fight": "combat_loop_standard",
		"arena": "combat_rally_arena_loop", "festival": "festival_grand_loop", "dungeon_shallow": "dungeon_shallow_loop",
		"dungeon_deep": "dungeon_deep_loop", "dungeon_abyss": "dungeon_abyss_loop", "shrine": "shrine_ambient_loop",
		"menagerie": "menagerie_day_loop", "night": "town_night_loop"}
## short pieces in the music slot: name -> [track, seconds it holds the slot]. The files are 120 s; these cut them.
const PIECES := {"victory": ["victory_theme", 15.0], "crier": ["town_crier_fanfare", 6.0], "adopt": ["pet_adopt_jingle", 10.0],
		"resub": ["resub_parade", 30.0], "tune": ["tavern_tune_1", 90.0]}
const ONCE := ["dragon_shadow_overture", "victory_theme", "town_crier_fanfare", "pet_adopt_jingle", "resub_parade", "tavern_tune_1"]

static var _i: Soundtrack = null

var town: Node
const Graphics := preload("res://scripts/graphics.gd")
var settings := {"audio_on": true, "music": 1.0, "voice": 1.0, "ambience": 1.0, "gfx_high": true}
var state := ""                  # what the music slot is playing
var transitions: Array = []      # [state, path] (tests)
var said: Array = []             # voice files started (tests)
var voice_dropped := 0
var _p: Array = []               # two music players
var _cur := 0
var _fade := 0.0
var _path := ""
var _want := ""
var _want_t := 0.0
var _check := 0.0
var _hold := {}                  # state -> seconds it is still wanted (events)
var _piece := ""
var _piece_t := 0.0
var _dragon_spent := false
var _dragon_was := false
var _lord_was: Object = null
var _duck := 0.0                 # 0..DUCK_DB
var _voice: AudioStreamPlayer
var _queue: Array = []           # [{name, at, stream}]
var _clock := 0.0
var _voices := {}                # name -> [streams] preloaded
var _weather: Array = []         # two players, rain / wind
var _weather_now := ""
var _wx_gain := [0.0, 0.0]
var _missing := {}
var _season := -1
var _in_pens := {}
var _welcome_at := -1000000.0
var _shrine_day := ""
var _ui: CanvasLayer

# ------------------------------------------------------------------ static helpers: safe with no town

static func say(name: String, delay := 0.0) -> void:
	if _i != null and is_instance_valid(_i):
		_i.speak(name, delay)

static func piece(name: String) -> void:
	if _i != null and is_instance_valid(_i):
		_i.play_piece(name)

static func want(st: String, secs: float) -> void:
	if _i != null and is_instance_valid(_i):
		_i._hold[st] = maxf(secs, float(_i._hold.get(st, 0.0)))

## a sting that is not made yet: played once if music/<name>.ogg ever appears, skipped (and logged once) until then
static func cue(name: String) -> void:
	if _i == null or not is_instance_valid(_i):
		return
	var path := _i.track_path(name)
	if path == "":
		return
	var s := _i._load(path)
	if s != null:
		var one := AudioStreamPlayer.new()
		one.bus = "Music"
		one.stream = s
		one.finished.connect(one.queue_free)
		_i.add_child(one)
		one.play()

## a town crier announcement: fanfare, one of the two intros, and the outro when it is done
static func announce() -> void:
	piece("crier")
	say("crier_intro_1" if randi() % 2 == 0 else "crier_intro_2", 4.0)
	say("crier_outro", 13.0)

# ------------------------------------------------------------------ setup

func setup(t: Node) -> void:
	town = t
	_i = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bus("Voice")
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"
		m.volume_db = SILENT
		add_child(m)
		_p.append(m)
		var w := AudioStreamPlayer.new()
		w.bus = "Ambience"
		w.volume_db = SILENT
		add_child(w)
		_weather.append(w)
	_voice = AudioStreamPlayer.new()
	_voice.bus = "Voice"
	add_child(_voice)
	for n in ["chief_season_start", "chief_statue_unveil", "crier_intro_1", "crier_intro_2", "crier_outro", "crier_resub_intro",
			"guard_dragon_warning", "healer_phoenix", "innkeeper_feast_toast", "jester_joke_1", "jester_joke_2",
			"rally_boss_name_taunt", "scout_warning", "shrine_keeper_candle", "zookeeper_adopt", "zookeeper_welcome"]:
		var takes: Array = []
		for suf in ["", "_2", "_3"]:
			var s := _load("voice/%s%s.ogg" % [n, suf])
			if s != null:
				takes.append(s)
		_voices[n] = takes
	_load_settings()
	apply_settings()
	Graphics.apply.call_deferred(town, bool(settings["gfx_high"]))

func _exit_tree() -> void:
	if _i == self:
		_i = null
	for c in get_children():
		if c is AudioStreamPlayer:
			(c as AudioStreamPlayer).stop()
			(c as AudioStreamPlayer).stream = null
	_voices.clear()
	_queue.clear()

func _bus(n: String) -> void:
	if AudioServer.get_bus_index(n) < 0:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, n)
		AudioServer.set_bus_send(idx, "Master")

## no cache: a stream is freed as soon as no player holds it
func _load(rel: String) -> AudioStream:
	if not ResourceLoader.exists(DIR + rel):
		if not _missing.has(rel):
			_missing[rel] = true
			print("[AUDIO] not there, skipped: ", rel)
		return null
	return ResourceLoader.load(DIR + rel, "", ResourceLoader.CACHE_MODE_IGNORE) as AudioStream

func track_path(name: String) -> String:
	for n in [name, String(FALLBACK.get(name, ""))]:
		if n != "" and ResourceLoader.exists(DIR + "music/%s.ogg" % n):
			return "music/%s.ogg" % n
	if not _missing.has(name):
		_missing[name] = true
		print("[AUDIO] not there, skipped: ", name)
	return ""

# ------------------------------------------------------------------ voices

func speak(name: String, delay := 0.0) -> void:
	if (_voices.get(name, []) as Array).is_empty():
		return
	_queue.append({"name": name, "at": _clock + delay})

func _voice_tick() -> void:
	if _voice.playing:
		return
	_queue.sort_custom(func(a, b): return float(a["at"]) < float(b["at"]))
	while not _queue.is_empty() and float(_queue[0]["at"]) <= _clock:
		var q: Dictionary = _queue.pop_front()
		if _clock - float(q["at"]) > VOICE_LATE_S:
			voice_dropped += 1
			continue
		var takes: Array = _voices[q["name"]]
		_voice.stream = takes[randi() % takes.size()]
		_voice.play()
		said.append(q["name"])
		if said.size() > 64:
			said.pop_front()
		return

# ------------------------------------------------------------------ music

func play_piece(name: String) -> void:
	if not PIECES.has(name):
		return
	_piece = name
	_piece_t = float(PIECES[name][1])

## what the slot should play now; "day" = the town's own daytime music
func wanted() -> String:
	var dv = town.get("delve")
	var below: bool = dv != null and is_instance_valid(dv) and String(dv.get("state")) != "home"
	var raids = town.get("raids")
	var raiding: bool = raids != null and not (raids.raiders as Array).is_empty()
	var de = town.get("dragon_event")
	var dragon: bool = (de != null and is_instance_valid(de) and bool(de.get("active"))) or float(_hold.get("dragon", 0.0)) > 0.0
	if dragon and not _dragon_was:
		speak("guard_dragon_warning")
		_dragon_spent = false
	_dragon_was = dragon
	if dragon and not _dragon_spent:
		return "dragon"
	var lord: Object = dv.lord_fighting() if below else null
	if lord == null and is_instance_valid(_lord_was) and (_lord_was as Monster).state == Monster.S.DEAD:
		play_piece("victory")
	_lord_was = lord
	if lord != null or (raiding and (raids.raiders as Array).any(func(r): return String(r.get("kind", "")) == "jestiny")):
		return "boss"
	if raiding or (below and String(dv.get("state")) == "fight"):
		_hold["fight"] = 12.0                # a skirmish's gaps do not flap the music
	if float(_hold.get("fight", 0.0)) > 0.0 and _piece != "victory":
		return "fight"
	if _piece != "":
		return "piece:" + _piece
	var rally = town.get("rally")
	if float(_hold.get("arena", 0.0)) > 0.0 or (rally != null and bool(rally.get("active")) and not (rally.participants as Dictionary).is_empty()):
		return "arena"
	if bool(town.get("festival")):
		return "festival"
	if below:
		var f := int(dv.get("floor_no"))
		return "dungeon_shallow" if f <= 30 else ("dungeon_deep" if f <= 100 else "dungeon_abyss")
	if _shrine_visit():
		return "shrine"
	var eco = town.get("economy")
	var night: bool = eco != null and eco.is_night()
	if _menagerie_visit() and not night:
		return "menagerie"
	return "night" if night else "day"

func _switch(st: String) -> void:
	state = st
	var path := ""
	if st == "day":
		var list: Array = Sfx.MUSIC["day"]
		path = String(list[randi() % list.size()])
	elif st.begins_with("piece:"):
		path = track_path(String(PIECES[st.trim_prefix("piece:")][0]))
	else:
		path = track_path(String(TRACKS.get(st, "")))
	_start(path)
	transitions.append([st, path])
	if transitions.size() > 64:
		transitions.pop_front()

## crossfade to path (the same path again = a loop seam)
func _start(path: String) -> void:
	var s := _load(path) if path != "" else null
	_cur = 1 - _cur
	var m: AudioStreamPlayer = _p[_cur]
	m.stop()
	m.stream = s
	m.volume_db = SILENT
	_path = path
	if s != null:
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = false
		m.play()
	_fade = FADE

func _process(delta: float) -> void:
	if town == null:
		return
	var real := delta / maxf(Engine.time_scale, 0.001)
	_clock += real
	for k in _hold.keys():
		_hold[k] = maxf(0.0, float(_hold[k]) - real)
	if _piece != "":
		_piece_t -= real
		if _piece_t <= 0.0:
			_piece = ""
	_check -= real
	if _check <= 0.0:
		_check = 0.5
		var w := wanted()
		if w == _want:
			_want_t += 0.5
		else:
			_want = w
			_want_t = 0.0
		var urgent := w in ["dragon", "boss", "fight"] or w.begins_with("piece:")
		# round five: not while a crossfade runs - the player it would reuse is still audible
		if w != state and (state == "" or _fade <= 0.0) and (state == "" or urgent or _want_t >= 2.0):
			_switch(w)
		_watch_weather()
		_watch_season()
	_voice_tick()
	_duck = move_toward(_duck, DUCK_DB if _voice.playing else 0.0, 24.0 * real)
	_mix(real)
	_mix_weather(real)

func _mix(real: float) -> void:
	var m: AudioStreamPlayer = _p[_cur]
	var old: AudioStreamPlayer = _p[1 - _cur]
	_fade = maxf(0.0, _fade - real)
	var k := 1.0 - _fade / FADE
	m.volume_db = maxf(SILENT, linear_to_db(maxf(sin(k * PI * 0.5), 0.00001))) + _duck
	old.volume_db = maxf(SILENT, linear_to_db(maxf(cos(k * PI * 0.5), 0.00001))) + _duck
	if _fade <= 0.0 and (old.playing or old.stream != null):
		old.stop()
		old.stream = null
	# the end of the track: the overture plays once, everything else crosses back into itself
	if _fade <= 0.0 and m.stream != null:
		var left := m.stream.get_length() - m.get_playback_position()
		if not m.playing or left <= FADE:
			if state == "dragon":
				_dragon_spent = true
				_check = 0.0
				state = ""
			elif state == "day":
				_switch("day")
			else:
				_start(_path)

# ------------------------------------------------------------------ visits

func _heroes_near(at: Vector3, r: float) -> Array:
	var out: Array = []
	var hs: Dictionary = town.get("heroes")
	for u in hs:
		var b = hs[u]                 # untyped: a hero freed this frame must not error
		if is_instance_valid(b) and b.visible and Vector2(b.global_position.x - at.x, b.global_position.z - at.z).length() <= r:
			out.append(u)
	return out

## a hero standing (not just walking past) at the chapel
func _shrine_visit() -> bool:
	var c = town.get("_chapel_node")
	if c == null or not is_instance_valid(c):
		return false
	var there := _heroes_near((c as Node3D).global_position, HERO_NEAR_SHRINE).filter(func(u): return (town.heroes[u]._route as Array).is_empty())
	if there.is_empty():
		return false
	var today := Time.get_date_string_from_system()
	if _shrine_day != today:
		_shrine_day = today
		speak("shrine_keeper_candle")
	return true

func _menagerie_visit() -> bool:
	var men = town.get("menagerie")
	if men == null or not is_instance_valid(men):
		return false
	var now := {}
	var cam := get_viewport().get_camera_3d()
	var seen := false
	for i in 6:
		var c: Vector3 = men.pen_centre(i)
		for u in _heroes_near(c, HERO_NEAR_PEN):
			now[u] = true
		if cam != null and cam.global_position.distance_to(c) <= CAM_NEAR_PEN:
			seen = true
	for u in now:
		if not _in_pens.has(u) and _clock - _welcome_at >= WELCOME_GAP_S:
			_welcome_at = _clock
			speak("zookeeper_welcome")
	_in_pens = now
	return seen or not now.is_empty()

# ------------------------------------------------------------------ weather and season

func _watch_weather() -> void:
	var day = town.get("daylight")
	var w := String(day.get("weather")) if day != null else ""
	var name: String = {"rain": "weather_rain_loop", "snow": "weather_wind_snow_loop", "wind": "weather_wind_snow_loop"}.get(w, "")
	if name != _weather_now:
		_weather_now = name
		if name != "":
			var slot: AudioStreamPlayer = _weather[0 if name == "weather_rain_loop" else 1]
			if not slot.playing:
				var s := _load("ambience/%s.ogg" % name)
				if s != null:
					if s is AudioStreamOggVorbis:
						(s as AudioStreamOggVorbis).loop = true
					slot.stream = s
					slot.volume_db = SILENT
					slot.play()

## the weather beds fade 2 s in and out
func _mix_weather(real: float) -> void:
	for i in 2:
		var n: String = "weather_rain_loop" if i == 0 else "weather_wind_snow_loop"
		var p: AudioStreamPlayer = _weather[i]
		if not p.playing:
			continue
		_wx_gain[i] = move_toward(float(_wx_gain[i]), 1.0 if n == _weather_now else 0.0, real / FADE)
		p.volume_db = float(WEATHER_GAIN[n]) + linear_to_db(maxf(float(_wx_gain[i]), 0.001))
		if _wx_gain[i] <= 0.0 and n != _weather_now:
			p.stop()
			p.stream = null

func _watch_season() -> void:
	var s = town.get("season")
	if s == null:
		return
	var n := int(s.current_season())
	if _season >= 0 and n > _season:
		speak("chief_season_start")
		cue("season_start_fanfare")
	_season = n

# ------------------------------------------------------------------ settings (M)

func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS):
		return
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))
	if j is Dictionary:
		for k in settings:
			if (j as Dictionary).has(k):
				settings[k] = j[k]

func save_settings() -> void:
	var j: Dictionary = {}
	if FileAccess.file_exists(SETTINGS):
		var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))
		if old is Dictionary:
			j = old
	j.merge(settings, true)
	SafeFile.write(SETTINGS, JSON.stringify(j, "  "))

func apply_settings() -> void:
	AudioServer.set_bus_mute(0, not bool(settings["audio_on"]))
	for row in [["Music", MUSIC_DB, "music"], ["Voice", VOICE_DB, "voice"], ["Ambience", AMB_DB, "ambience"]]:
		var idx := AudioServer.get_bus_index(row[0])
		if idx >= 0:
			var v := clampf(float(settings[row[2]]), 0.0, 1.0)
			AudioServer.set_bus_volume_db(idx, float(row[1]) + linear_to_db(maxf(v, 0.0001)))

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_M:
		toggle_panel()

func toggle_panel() -> void:
	if _ui != null:
		_ui.queue_free()
		_ui = null
		return
	_ui = CanvasLayer.new()
	_ui.layer = 90
	add_child(_ui)
	var box := PanelContainer.new()
	box.position = Vector2(20, 120)
	_ui.add_child(box)
	HudDock.mark(box, "chrome")          # stays up while the stream panes do
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(340, 0)
	box.add_child(v)
	var head := Label.new()
	head.text = "Settings (M closes)"
	v.add_child(head)
	var gfx := CheckButton.new()
	gfx.text = "High graphics (soft shadows, rim light, colour)"
	gfx.button_pressed = bool(settings["gfx_high"])
	gfx.focus_mode = Control.FOCUS_NONE
	gfx.toggled.connect(func(b: bool):
		settings["gfx_high"] = b
		Graphics.apply(town, b)
		save_settings())
	v.add_child(gfx)
	var cred := Button.new()
	cred.text = "Credits"
	cred.focus_mode = Control.FOCUS_NONE
	cred.pressed.connect(_show_credits.bind(v))
	v.add_child(cred)
	var on := CheckButton.new()
	on.text = "All audio"
	on.button_pressed = bool(settings["audio_on"])
	on.focus_mode = Control.FOCUS_NONE
	on.toggled.connect(func(b: bool):
		settings["audio_on"] = b
		apply_settings()
		save_settings())
	v.add_child(on)
	for row in [["Music", "music"], ["Voices", "voice"], ["Ambience", "ambience"]]:
		var l := Label.new()
		l.text = row[0]
		v.add_child(l)
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = float(settings[row[1]])
		s.focus_mode = Control.FOCUS_NONE
		var key: String = row[1]
		s.value_changed.connect(func(x: float):
			settings[key] = x
			apply_settings()
			save_settings())
		v.add_child(s)

## every pack and author, from data/credits.json
func _show_credits(box: Control) -> void:
	var old := box.get_node_or_null("credits")
	if old != null:
		old.queue_free()
		return
	var sc := ScrollContainer.new()
	sc.name = "credits"
	sc.custom_minimum_size = Vector2(560, 420)
	var lb := Label.new()
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.custom_minimum_size = Vector2(540, 0)
	var lines: Array = ["Bellmire HD - made by JestSayin96.", ""]
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/credits.json"))
	for r in (j.get("packs", []) if j is Dictionary else []):
		lines.append("%s\n    %s - %s\n    %s" % [r["pack"], r["author"], r["licence"], r["url"]])
	lb.text = "\n".join(lines)
	sc.add_child(lb)
	box.add_child(sc)
