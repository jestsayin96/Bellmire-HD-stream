extends Node
## SV-199: wav library autoload. Coexists with the existing Sfx (sfx.gd) which
## owns the 24-voice pool + music mood beds + Sfx.play/at kinds. This autoload
## is a simple path registry + ResourceLoader-guarded play helpers for the 198
## wav files committed in ebfe98fc4. Every path load is guarded by
## ResourceLoader.exists so a missing file logs once and is a no-op.
##
## Wire sites live in: raids.gd (Jestiny A), monster.gd (deaths D + enemies E),
## town.gd (events G + narrative J), twitch_eventsub.gd (twitch K),
## viewer_shop.gd (shop UI H). Categories F/I/L/UI button family deferred
## pending hook sites that don't exist in the current codebase (reported in
## the SV-199 wrap doc).

const AUDIO_ROOT := "res://assets/audio/"

# --- Jestiny set (A) -------------------------------------------------------
const JESTINY_BELL := "res://assets/audio/jestiny/jestiny_bell.wav"               # 3 variants
const JESTINY_LAUGH := "res://assets/audio/jestiny/jestiny_laugh.wav"             # 1 only
const JESTINY_BOMB_BURST := "res://assets/audio/jestiny/jestiny_bomb_burst.wav"   # 3
const JESTINY_FOOLSTEP := "res://assets/audio/jestiny/jestiny_foolstep.wav"       # 3
const JESTINY_ATMOSPHERE_LOOP := "res://assets/audio/jestiny/jestiny_atmosphere_loop.wav"  # 3
const JESTINY_PHASE2_STINGER := "res://assets/audio/jestiny/jestiny_phase2_stinger.wav"    # 3
const JESTINY_PHASE3_STINGER := "res://assets/audio/jestiny/jestiny_phase3_stinger.wav"    # 3
const JESTINY_WITHDRAW_BELL := "res://assets/audio/jestiny/jestiny_withdraw_bell.wav"      # 3
const JESTINY_VICTORY_LAUGH := "res://assets/audio/jestiny/jestiny_victory_laugh.wav"      # 6

# --- Combat SFX (B) -------------------------------------------------------
const SWORD_SLASH := "res://assets/audio/sfx/combat/sword_slash_1.wav"            # 1,2,3
const BOWSTRING := "res://assets/audio/sfx/combat/bowstring_twang_1.wav"          # 1,2,3
const HAMMER_SMASH := "res://assets/audio/sfx/combat/hammer_smash_1.wav"          # 1,2,3
const EPIC_ULTIMATE := "res://assets/audio/sfx/combat/epic_ultimate_1.wav"        # 1,2

# --- Hero SFX (C) ---------------------------------------------------------
const HERO_ATTACK_GRUNT := "res://assets/audio/sfx/hero/hero_attack_grunt.wav"    # base, _2, _3
const HERO_HURT := "res://assets/audio/sfx/hero/hero_hurt.wav"                    # base, _2, _3
const HERO_DEATH := "res://assets/audio/sfx/hero/hero_death.wav"                  # base, _2, _3
const HERO_RALLY := "res://assets/audio/sfx/hero/hero_rally.wav"                  # base, _2, _3

# --- Deaths (D) -----------------------------------------------------------
const CARTOON_THUD := "res://assets/audio/sfx/deaths/cartoon_thud_1.wav"          # 1,2,3
const MONSTER_POOF := "res://assets/audio/sfx/deaths/monster_poof_1.wav"          # 1,2,3
const BOSS_COLLAPSE := "res://assets/audio/sfx/deaths/boss_collapse_1.wav"        # 1,2

# --- Enemies (E) ----------------------------------------------------------
const ENEMY_BANDIT_SHOUT := "res://assets/audio/sfx/enemies/enemy_bandit_shout.wav"  # base, _2, _3
const ENEMY_BEAST_GROWL := "res://assets/audio/sfx/enemies/enemy_beast_growl.wav"    # base, _2, _3
const ENEMY_UNDEAD_MOAN := "res://assets/audio/sfx/enemies/enemy_undead_moan.wav"    # base, _2, _3
const DRAGON_ROAR := "res://assets/audio/sfx/enemies/dragon_roar_1.wav"              # 1,2

# --- Magic (F) ------------------------------------------------------------
const SPELL_CAST := "res://assets/audio/sfx/magic/spell_cast_1.wav"               # 1,2,3
const HEAL := "res://assets/audio/sfx/magic/heal_1.wav"                           # 1,2,3
const ENERGY_ZAP := "res://assets/audio/sfx/magic/energy_zap_1.wav"               # 1,2,3
const WHOOSH_POP := "res://assets/audio/sfx/magic/whoosh_pop_1.wav"               # 1,2

# --- Events (G) -----------------------------------------------------------
const LEVEL_UP := "res://assets/audio/sfx/events/level_up_1.wav"                  # 1,2,3
const COIN_DING := "res://assets/audio/sfx/events/coin_ding_1.wav"                # 1,2
const TREASURE_CHEST := "res://assets/audio/sfx/events/treasure_chest_1.wav"      # 1,2,3
const BANK_DEPOSIT := "res://assets/audio/sfx/events/bank_deposit.wav"            # base, _2, _3
const CRAFT_COMPLETE := "res://assets/audio/sfx/events/craft_complete.wav"        # base, _2, _3
const ARCADE_CHIME := "res://assets/audio/sfx/events/arcade_chime_1.wav"          # 1,2
const ARCADE_FANFARE := "res://assets/audio/sfx/events/arcade_fanfare_1.wav"      # 1,2
const ARRIVAL_CHIME := "res://assets/audio/sfx/events/arrival_chime_1.wav"        # 1,2

# --- UI (H) ---------------------------------------------------------------
const UI_BUTTON_CLICK := "res://assets/audio/sfx/ui/ui_button_click.wav"          # base, _2, _3
const UI_MENU_OPEN := "res://assets/audio/sfx/ui/ui_menu_open.wav"                # base, _2, _3
const UI_NOTIFY := "res://assets/audio/sfx/ui/ui_notify.wav"                      # base, _2
const UI_ERROR := "res://assets/audio/sfx/ui/ui_error.wav"                        # base, _2, _3
const SHOP_BUY := "res://assets/audio/sfx/ui/shop_buy.wav"                        # base, _2, _3
const SHOP_SELL := "res://assets/audio/sfx/ui/shop_sell.wav"                      # base, _2, _3

# --- World (I) ------------------------------------------------------------
const DUNGEON_DOOR_CREAK := "res://assets/audio/sfx/world/dungeon_door_creak.wav" # base, _2, _3
const SECRET_DISCOVERED := "res://assets/audio/sfx/world/secret_discovered.wav"   # base, _2, _3
const TRAP_TRIGGER := "res://assets/audio/sfx/world/trap_trigger.wav"             # base, _2, _3

# --- Narrative (J) --------------------------------------------------------
const CHRONICLE_ENTRY := "res://assets/audio/sfx/narrative/chronicle_entry.wav"   # base, _2, _3
const PAGE_TURN := "res://assets/audio/sfx/narrative/page_turn.wav"               # base, _2
const SCROLL_UNROLL := "res://assets/audio/sfx/narrative/scroll_unroll.wav"       # base, _2, _3

# --- Twitch (K) -----------------------------------------------------------
const TWITCH_CHEER_SMALL := "res://assets/audio/sfx/twitch/twitch_cheer_small.wav"    # base, _2, _3
const TWITCH_CHEER_MEDIUM := "res://assets/audio/sfx/twitch/twitch_cheer_medium.wav"  # base, _2, _3
const TWITCH_CHEER_LARGE := "res://assets/audio/sfx/twitch/twitch_cheer_large.wav"    # base, _2, _3
const TWITCH_SUB_ALERT := "res://assets/audio/sfx/twitch/twitch_sub_alert.wav"        # base, _2, _3
const TWITCH_FOLLOW_ALERT := "res://assets/audio/sfx/twitch/twitch_follow_alert.wav"  # base, _2, _3
const TWITCH_RAID_INCOMING := "res://assets/audio/sfx/twitch/twitch_raid_incoming.wav" # base, _2, _3
const TWITCH_PANE_FOCUS := "res://assets/audio/sfx/twitch/twitch_pane_focus.wav"      # base, _2, _3

# --- Ambient (L) ----------------------------------------------------------
const TORCH_CRACKLE_LOOP := "res://assets/audio/ambient/torch_crackle_loop.wav"   # base, _2, _3
const TOWN_BELL_HOUR := "res://assets/audio/ambient/town_bell_hour.wav"           # base, _2, _3
const TOWN_BLACKSMITH_LOOP := "res://assets/audio/ambient/town_blacksmith_loop.wav" # base, _2, _3
const TOWN_MARKET_LOOP := "res://assets/audio/ambient/town_market_loop.wav"       # base, _2, _3
const TOWN_TAVERN_LOOP := "res://assets/audio/ambient/town_tavern_loop.wav"       # base, _2, _3
const WEATHER_WIND_LOOP := "res://assets/audio/ambient/weather_wind_loop.wav"     # base, _2, _3
const WEATHER_RAIN_LOOP := "res://assets/audio/ambient/weather_rain_loop.wav"     # base, _2, _3
const WEATHER_THUNDER_CRACK := "res://assets/audio/ambient/weather_thunder_crack.wav" # base, _2, _3
const FOREST_NIGHT := "res://assets/audio/ambient/forest_night_1.wav"
const DUNGEON_AMBIENT_LOOP := "res://assets/audio/ambient/dungeon_ambient_loop.wav" # base, _2, _3

# --- Music (M) ------------------------------------------------------------
const MUSIC_TOWN_DAY := "res://assets/audio/music/music_town_day.wav"             # base, _2, _3
const MUSIC_TOWN_NIGHT := "res://assets/audio/music/music_town_night.wav"         # base, _2, _3
const MUSIC_COMBAT_LOOP := "res://assets/audio/music/music_combat_loop.wav"       # base, _2, _3
const MUSIC_VICTORY := "res://assets/audio/music/music_victory.wav"               # base, _2
const MUSIC_DEFEAT := "res://assets/audio/music/music_defeat.wav"                 # base, _2, _3

# --- Variant pool count map (for pick_variant) ---------------------------
const POOL_COUNTS := {
	JESTINY_BELL: 3, JESTINY_LAUGH: 1,
	JESTINY_BOMB_BURST: 3, JESTINY_FOOLSTEP: 3,
	JESTINY_ATMOSPHERE_LOOP: 3,
	JESTINY_PHASE2_STINGER: 3, JESTINY_PHASE3_STINGER: 3,
	JESTINY_WITHDRAW_BELL: 3, JESTINY_VICTORY_LAUGH: 6,
	SWORD_SLASH: 3, BOWSTRING: 3, HAMMER_SMASH: 3, EPIC_ULTIMATE: 2,
	HERO_ATTACK_GRUNT: 3, HERO_HURT: 3, HERO_DEATH: 3, HERO_RALLY: 3,
	CARTOON_THUD: 3, MONSTER_POOF: 3, BOSS_COLLAPSE: 2,
	ENEMY_BANDIT_SHOUT: 3, ENEMY_BEAST_GROWL: 3, ENEMY_UNDEAD_MOAN: 3, DRAGON_ROAR: 2,
	SPELL_CAST: 3, HEAL: 3, ENERGY_ZAP: 3, WHOOSH_POP: 2,
	LEVEL_UP: 3, COIN_DING: 2, TREASURE_CHEST: 3, BANK_DEPOSIT: 3, CRAFT_COMPLETE: 3,
	ARCADE_CHIME: 2, ARCADE_FANFARE: 2, ARRIVAL_CHIME: 2,
	UI_BUTTON_CLICK: 3, UI_MENU_OPEN: 3, UI_NOTIFY: 2, UI_ERROR: 3,
	SHOP_BUY: 3, SHOP_SELL: 3,
	DUNGEON_DOOR_CREAK: 3, SECRET_DISCOVERED: 3, TRAP_TRIGGER: 3,
	CHRONICLE_ENTRY: 3, PAGE_TURN: 2, SCROLL_UNROLL: 3,
	TWITCH_CHEER_SMALL: 3, TWITCH_CHEER_MEDIUM: 3, TWITCH_CHEER_LARGE: 3,
	TWITCH_SUB_ALERT: 3, TWITCH_FOLLOW_ALERT: 3, TWITCH_RAID_INCOMING: 3, TWITCH_PANE_FOCUS: 3,
	TORCH_CRACKLE_LOOP: 3, TOWN_BELL_HOUR: 3,
	TOWN_BLACKSMITH_LOOP: 3, TOWN_MARKET_LOOP: 3, TOWN_TAVERN_LOOP: 3,
	WEATHER_WIND_LOOP: 3, WEATHER_RAIN_LOOP: 3, WEATHER_THUNDER_CRACK: 3,
	FOREST_NIGHT: 1, DUNGEON_AMBIENT_LOOP: 3,
	MUSIC_TOWN_DAY: 3, MUSIC_TOWN_NIGHT: 3, MUSIC_COMBAT_LOOP: 3,
	MUSIC_VICTORY: 2, MUSIC_DEFEAT: 3,
}

var _missing_logged: Dictionary = {}
var _cooldowns: Dictionary = {}   # key -> next-allowed unix seconds

func _ready() -> void:
	pass

## pick_variant: given a BASE wav path and the max variant count, returns the
## randomly chosen path. Convention from the SV-199 drop:
##  - Numbered suffixes  _1 / _2 / _3  → base ends in `_1.wav`, variants are `_N.wav`
##  - Underscored base   base / base_2 → base is e.g. `hero_hurt.wav`, variants `_2`/`_3`
## This function reads the base's own suffix to decide. If N == 1 the base is returned.
static func pick_variant(base_path: String, max_variants: int = -1) -> String:
	if max_variants < 0:
		max_variants = int(POOL_COUNTS.get(base_path, 1))
	if max_variants <= 1:
		return base_path
	var pick := (randi() % max_variants) + 1
	if pick == 1:
		return base_path
	# Base ends in `_1.wav` → swap the trailing 1 for the picked index
	if base_path.ends_with("_1.wav"):
		return base_path.substr(0, base_path.length() - 6) + "_%d.wav" % pick
	# Otherwise base ends in `.wav` → inject `_N` before the extension
	if base_path.ends_with(".wav"):
		return base_path.substr(0, base_path.length() - 4) + "_%d.wav" % pick
	return base_path

## play_3d: positional. Needs a Node3D parent so the stream player can inherit
## its global transform. The player auto-frees after the stream finishes.
static func play_3d(parent: Node3D, path: String, volume_db: float = -4.0, pos: Vector3 = Vector3.ZERO) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var stream := _load_stream(path)
	if stream == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = volume_db
	p.max_distance = 90.0
	p.unit_size = 10.0
	parent.add_child(p)
	if pos != Vector3.ZERO:
		p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()

## play_2d: global / UI. Plays through the "SFX" bus if one exists, otherwise
## master. Auto-frees.
static func play_2d(path: String, volume_db: float = -6.0) -> void:
	var stream := _load_stream(path)
	if stream == null:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	tree.root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

## play_music: thin wrapper that forwards to the Music autoload if present.
## Does NOT touch Sfx's mood system; used for one-shots (victory, defeat
## stingers) that must duck the current bed.
static func play_music(path: String, fade_s: float = 2.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var m := tree.root.get_node_or_null("Music")
	if m != null and m.has_method("one_shot"):
		m.call("one_shot", path, fade_s)

## throttle: returns true if the key is still cool. Call-site should bail on
## true. Updates the cooldown on false.
static func throttle(key: String, cooldown_s: float) -> bool:
	var ab := _instance()
	if ab == null:
		return false
	var now := Time.get_unix_time_from_system()
	var until := float(ab._cooldowns.get(key, 0.0))
	if now < until:
		return true
	ab._cooldowns[key] = now + cooldown_s
	return false

# --- internals ------------------------------------------------------------

static func _instance() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("AudioBank")

static func _load_stream(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if not ResourceLoader.exists(path):
		var ab := _instance()
		if ab != null and not ab._missing_logged.has(path):
			ab._missing_logged[path] = true
			print("[AudioBank] missing: %s" % path)
		return null
	var res := ResourceLoader.load(path)
	return res as AudioStream

# --- category helpers -----------------------------------------------------
# These are the recommended call sites. Hook files use these so the hook site
# is a one-liner instead of a 3-line pick+play.

static func play_jestiny_phase2(at: Vector3, parent: Node3D) -> void:
	play_3d(parent, pick_variant(JESTINY_PHASE2_STINGER), -2.0, at)

static func play_jestiny_phase3(at: Vector3, parent: Node3D) -> void:
	play_3d(parent, pick_variant(JESTINY_PHASE3_STINGER), -2.0, at)

static func play_jestiny_withdraw_bell() -> void:
	play_2d(pick_variant(JESTINY_WITHDRAW_BELL), -4.0)

static func play_jestiny_victory_laugh() -> void:
	play_2d(pick_variant(JESTINY_VICTORY_LAUGH), -2.0)

static func play_jestiny_bomb_burst(parent: Node3D, pos: Vector3) -> void:
	play_3d(parent, pick_variant(JESTINY_BOMB_BURST), -4.0, pos)

static func play_jestiny_foolstep(parent: Node3D, pos: Vector3) -> void:
	play_3d(parent, pick_variant(JESTINY_FOOLSTEP), -4.0, pos)

static func play_death_for(family: String, boss: bool, parent: Node3D, pos: Vector3) -> void:
	if boss:
		play_3d(parent, pick_variant(BOSS_COLLAPSE), -2.0, pos)
		return
	var fam := family.to_lower()
	if fam == "undead" or fam == "beast" or fam == "construct":
		play_3d(parent, pick_variant(MONSTER_POOF), -4.0, pos)
	else:
		play_3d(parent, pick_variant(CARTOON_THUD), -4.0, pos)

static func play_enemy_spawn_for(family: String, name_hint: String, boss: bool, parent: Node3D, pos: Vector3) -> void:
	# Bosses with "dragon" in the name get the roar regardless of family.
	if boss and name_hint.to_lower().find("dragon") != -1:
		play_3d(parent, pick_variant(DRAGON_ROAR), -2.0, pos)
		return
	var fam := family.to_lower()
	if fam == "bandit":
		if throttle("bandit_spawn", 2.0):
			return
		play_3d(parent, pick_variant(ENEMY_BANDIT_SHOUT), -6.0, pos)
	elif fam == "beast":
		if throttle("beast_spawn", 2.0):
			return
		play_3d(parent, pick_variant(ENEMY_BEAST_GROWL), -6.0, pos)
	elif fam == "undead":
		if throttle("undead_spawn", 2.0):
			return
		play_3d(parent, pick_variant(ENEMY_UNDEAD_MOAN), -8.0, pos)

static func play_level_up() -> void:
	play_2d(pick_variant(LEVEL_UP), -2.0)

static func play_chronicle_entry() -> void:
	if throttle("chronicle_entry", 1.0):
		return
	play_2d(pick_variant(CHRONICLE_ENTRY), -6.0)

static func play_shop_buy() -> void:
	play_2d(pick_variant(SHOP_BUY), -4.0)

static func play_shop_sell() -> void:
	play_2d(pick_variant(SHOP_SELL), -4.0)

static func play_coin_ding() -> void:
	if throttle("coin_ding", 0.2):
		return
	play_2d(pick_variant(COIN_DING), -6.0)

static func play_twitch_cheer(bits: int) -> void:
	if bits < 500:
		play_2d(pick_variant(TWITCH_CHEER_SMALL), -4.0)
	elif bits < 5000:
		play_2d(pick_variant(TWITCH_CHEER_MEDIUM), -2.0)
	else:
		play_2d(pick_variant(TWITCH_CHEER_LARGE), -2.0)

static func play_twitch_sub() -> void:
	play_2d(pick_variant(TWITCH_SUB_ALERT), -2.0)

static func play_twitch_follow() -> void:
	if throttle("twitch_follow", 2.0):
		return
	play_2d(pick_variant(TWITCH_FOLLOW_ALERT), -4.0)

static func play_twitch_raid_incoming() -> void:
	play_2d(pick_variant(TWITCH_RAID_INCOMING), -2.0)
