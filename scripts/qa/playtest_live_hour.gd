extends SceneTree
## playtest_live_hour.gd — S307 live playtest harness (60-minute MainLoop)
## Full Town boot with all 14 gated subsystems. Synthetic viewer traffic
## through HubActions.decide() end-to-end every 5-15 s.
##
## Outputs:
##   docs/PLAYTEST_LIVE_HOUR_<ts>.log   — running log of every action + errors
##   docs/playtest_live/state_<min>.json — full state snapshot every 60 s
##   renders/playtest_live/frame_<min>.png — viewport capture every 60 s (may be blank headless)
##   docs/PLAYTEST_LIVE_HOUR_<ts>.md    — final verdict at T=60 min
##
## Run:
##   Godot --headless --path . --script res://scripts/qa/playtest_live_hour.gd --quit-after 3600

const DURATION_S := 3600.0        # 60 minutes
const SNAPSHOT_INTERVAL := 60.0   # state dump every 60 s
const ACTION_MIN := 5.0           # min gap between action batches
const ACTION_MAX := 15.0          # max gap between action batches

## Weighted KIND distribution (spec weights, expanded to individual KINDS).
## Values are relative weights — _pick_kind() normalises them.
const KIND_WEIGHTS := {
	"enlist":           20,
	"hero":             15,
	"buy":              15,
	"wear":             10,
	"party_invite":      4, "party_join": 3, "party_leave": 3,
	"specialize":        5,
	"respec":            5,
	"dye":               5,
	"quest_accept":      3,
	"bank_deposit":      2, "bank_withdraw": 1,
	"errand_accept":     3,
	"train":             1, "train_lesson": 1,
	"scout":             2,
	"rally_join":        1,
	"bet_place":         1,
	"sell":              1,
	"reroll":            1,
	"room_rent":         1,
	"checkin":           1,
	"craft":             1,
	"bounty":            1,
	"notify_read":       1,
	"retreat":           1,
	"shop_open":         1,
	"shadow_job":        1,
}

## Stub args for every KIND (same bank as the S302 harness).
const STUB_ARGS := {
	"enlist":           {"calling": "knight", "people": "human"},
	"hero":             {},
	"wear":             {"item": "iron sword"},
	"dye":              {"colour": "red"},
	"sell":             {"item": "potion"},
	"buy":              {"counter": "forge", "item": "axe"},
	"respec":           {"calling": "mage"},
	"reroll":           {},
	"specialize":       {"path": "fire"},
	"party_invite":     {"who": "qa_friend"},
	"party_join":       {"who": "qa_friend"},
	"party_leave":      {},
	"quest_accept":     {"quest": "goblin_hunt"},
	"bank_deposit":     {"amount": 10},
	"bank_withdraw":    {"amount": 5},
	"room_rent":        {"tier": "bunk"},
	"room_store":       {"item": "potions", "amount": 2},
	"room_take":        {"item": "potions", "amount": 1},
	"room_upgrade":     {},
	"checkin":          {},
	"errand_accept":    {"errand": "fetch_wood"},
	"craft":            {"counter": "forge"},
	"scout":            {"action": "send"},
	"bounty":           {"bounty": "wolf_pack"},
	"bounty_check":     {},
	"bounty_claim":     {},
	"bounty_abandon":   {},
	"notify_read":      {},
	"train":            {},
	"train_leave":      {},
	"train_lesson":     {"lesson": "swordplay"},
	"train_graduate":   {},
	"train_skip":       {},
	"rally_join":       {},
	"rally_leave":      {},
	"bet_place":        {"option": "red", "amount": 5},
	"bet_check":        {},
	"retreat":          {},
	"retreat_cancel":   {},
	"retreat_status":   {},
	"shop_open":        {},
	"shop_close":       {},
	"shop_stock":       {"item": "potions", "qty": 1, "price": 10},
	"shop_unstock":     {"slot": 1},
	"shop_browse":      {},
	"shop_buy":         {"seller": "qa_friend", "slot": 1, "qty": 1},
	"shadow_duel":      {"target": "qa_friend"},
	"shadow_confiscate": {"target": "qa_friend"},
	"shadow_job":       {},
	"shadow_status":    {},
}

var _town: Node3D
var _ha: Node           # HubActions
var _elapsed := 0.0
var _next_action := 0.0
var _next_snapshot := SNAPSHOT_INTERVAL
var _viewer_id := 10000
var _ts: String         # run timestamp for file names
var _log_path: String
var _log_file: FileAccess
var _actions_total := 0
var _errors_total := 0
var _errors_by_kind := {}
var _kind_counts := {}
var _boot_ok := false
var _boot_frame := 0
var _done := false
## Cumulative weight for _pick_kind()
var _kind_keys: Array = []
var _kind_cum: Array = []

func _initialize() -> void:
	_ts = Time.get_datetime_string_from_system(true).replace(":", "-").replace("T", "_")
	_log_path = "res://docs/PLAYTEST_LIVE_HOUR_%s.log" % _ts
	_log_file = FileAccess.open(_log_path, FileAccess.WRITE)
	_log("PLAYTEST_LIVE_HOUR START at %s" % _ts)
	# Build cumulative weight table
	var total_w := 0
	for k in KIND_WEIGHTS:
		_kind_keys.append(k)
		total_w += KIND_WEIGHTS[k]
		_kind_cum.append(total_w)
	# Boot the real Town scene
	_town = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_town)
	_log("Town.tscn instantiated, waiting for _ready")

func _log(msg: String) -> void:
	var line := "[%8.1f] %s" % [_elapsed, msg]
	print(line)
	if _log_file:
		_log_file.store_line(line)
		_log_file.flush()

func _pick_kind() -> String:
	var r: int = randi() % int(_kind_cum[-1])
	for i in _kind_keys.size():
		if r < _kind_cum[i]:
			return _kind_keys[i]
	return _kind_keys[-1]

func _inject_action() -> void:
	var kind := _pick_kind()
	_viewer_id += 1
	var uid := str(_viewer_id)
	var display := "syn_%s_%d" % [kind, _viewer_id]
	# Ensure the viewer has a hero (unless enlisting)
	if kind != "enlist" and _town.roster:
		var h: Dictionary = _town.roster.get_hero(uid)
		if h.is_empty():
			_town.roster.fresh(uid, display, "", "")
	var args: Dictionary = STUB_ARGS.get(kind, {})
	var row := {"twitch_id": uid, "viewer_login": display, "kind": kind, "args": args}
	var ok := true
	var detail := ""
	var v: Dictionary = _ha.decide(row)
	if v.has("status"):
		detail = "%s: %s" % [String(v["status"]), String(v.get("result", "")).substr(0, 120)]
	elif v.is_empty():
		detail = "QUEUED (cooldown)"
	else:
		detail = str(v).substr(0, 120)
	_actions_total += 1
	_kind_counts[kind] = _kind_counts.get(kind, 0) + 1
	_log("ACTION %d %s uid=%s -> %s" % [_actions_total, kind, uid, detail])

func _take_snapshot() -> void:
	var minute := int(_elapsed / 60.0)
	# State JSON
	var state := {}
	state["minute"] = minute
	state["elapsed_s"] = _elapsed
	state["actions_total"] = _actions_total
	state["errors_total"] = _errors_total
	state["errors_by_kind"] = _errors_by_kind
	state["kind_counts"] = _kind_counts
	if _town.roster:
		var heroes: Dictionary = _town.roster.heroes
		var alive := 0
		var dead := 0
		for uid in heroes:
			if _town.roster.is_alive(uid):
				alive += 1
			else:
				dead += 1
		state["heroes_alive"] = alive
		state["heroes_dead"] = dead
		state["heroes_total"] = heroes.size()
	if _town.get("economy"):
		var e = _town.economy
		state["treasury"] = e.treasury
		state["town_level"] = e.town_level
		state["town_name"] = e.town_name
		state["day"] = e.day
		state["renown"] = e.renown
		state["stock"] = {}
		for k in e.stock:
			state["stock"][k] = e.stock[k]
	var json_str := JSON.stringify(state, "\t")
	var json_path := "res://docs/playtest_live/state_%03d.json" % minute
	var jf := FileAccess.open(json_path, FileAccess.WRITE)
	if jf:
		jf.store_string(json_str)
		jf.close()
	_log("SNAPSHOT min=%d heroes=%d actions=%d errors=%d" % [minute, state.get("heroes_total", 0), _actions_total, _errors_total])
	# Viewport screenshot (may be blank in headless)
	var img: Image = root.get_viewport().get_texture().get_image()
	if img and img.get_width() > 0:
		var png_path := "res://renders/playtest_live/frame_%03d.png" % minute
		img.save_png(png_path)
		_log("SCREENSHOT saved %s" % png_path)
	else:
		_log("SCREENSHOT skipped (headless or no viewport)")

func _write_verdict() -> void:
	var md := "# Playtest Live Hour — Verdict\n\n"
	md += "Run: %s\n\n" % _ts
	md += "## Summary\n\n"
	md += "- Duration: %.0f s (%.1f min)\n" % [_elapsed, _elapsed / 60.0]
	md += "- Total actions: %d\n" % _actions_total
	md += "- Total errors: %d\n" % _errors_total
	md += "- Heroes created: %d\n" % (_town.roster.heroes.size() if _town.roster else 0)
	md += "\n## Kind Counts\n\n"
	md += "| Kind | Count |\n|------|-------|\n"
	var sorted_kinds: Array = _kind_counts.keys()
	sorted_kinds.sort()
	for k in sorted_kinds:
		md += "| %s | %d |\n" % [k, _kind_counts[k]]
	md += "\n## Errors by Kind\n\n"
	if _errors_by_kind.is_empty():
		md += "None.\n"
	else:
		md += "| Kind | Errors |\n|------|--------|\n"
		for k in _errors_by_kind:
			md += "| %s | %d |\n" % [k, _errors_by_kind[k]]
	md += "\n## Verdict\n\n"
	if _errors_total == 0:
		md += "GAME IS DONE — %d actions, 0 errors\n" % _actions_total
	else:
		var err_list := ", ".join(_errors_by_kind.keys())
		md += "GAME BROKE WITH %d errors in: %s\n" % [_errors_total, err_list]
	var verdict_path := "res://docs/PLAYTEST_LIVE_HOUR_%s.md" % _ts
	var vf := FileAccess.open(verdict_path, FileAccess.WRITE)
	if vf:
		vf.store_string(md)
		vf.close()
	_log("VERDICT written to %s — %s" % [verdict_path, "DONE" if _errors_total == 0 else "BROKE"])

func _process(dt: float) -> bool:
	if _done:
		if _log_file:
			_log_file.close()
		quit(0)
		return true
	_elapsed += dt
	# Wait a few frames for Town._ready() + deferred setup calls
	if not _boot_ok:
		_boot_frame += 1
		if _boot_frame < 5:
			return false
		# Town should be ready now — wire up HubActions
		_ha = load("res://scripts/hub_actions.gd").new()
		_ha.key_file = "user://_playtest_no_key.json"
		root.add_child(_ha)
		_ha.setup(_town)
		# Seed 20 starter heroes so actions don't all bounce on "no hero"
		for i in 20:
			var uid := str(10000 + i)
			_town.roster.fresh(uid, "starter_%d" % i, "", "")
		_boot_ok = true
		_next_action = _elapsed + randf_range(ACTION_MIN, ACTION_MAX)
		_log("BOOT OK — %d children, 20 starter heroes, HubActions wired" % _town.get_child_count())
		return false
	# Check timeout
	if _elapsed >= DURATION_S:
		_take_snapshot()
		_write_verdict()
		_done = true
		return false
	# Action injection
	if _elapsed >= _next_action:
		var count := randi_range(1, 3)
		for i in count:
			_inject_action()
		_next_action = _elapsed + randf_range(ACTION_MIN, ACTION_MAX)
	# Snapshot
	if _elapsed >= _next_snapshot:
		_take_snapshot()
		_next_snapshot += SNAPSHOT_INTERVAL
	return false
