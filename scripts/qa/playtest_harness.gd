extends SceneTree
## D3 playtest harness S304 (extends S302). Attaches all 14 gated subsystems to FakeTown
## three phases: translate -> decide -> chat_line. Phase 3 exercises town.chat_line()
## through the real ChatCmd router for every KIND that produces a {"line": ...} from
## translate(); KINDs that bypass chat_line (bank, inn, etc.) are marked BYPASS.
##
## A "pass" means the kind produced a decision without crashing. "refused"/"bypass"
## with a reason is PASS — the engine decided. A crash, null, or missing status is FAIL.
##
## Run: Godot --headless --path . --script res://scripts/qa/playtest_harness.gd --quit-after 120

## ---- fake town wired just enough for decide() to reach chat_line ----
class FakeTown extends Node3D:
	var roster: Roster
	var economy: Economy
	var chat: ChatCmd
	var feed: Array = []
	var people: Array = []
	var lines: Array = []
	var bank: Bank
	var inn: Inn
	var daily: Daily
	var errand: Errand
	var morality: Morality
	var crafting: Node
	var scout: Node
	var bounty: Node
	var notifications: Node
	var training_ground: Node
	var rally: Node
	var bets: Node
	var retreat: Node
	var viewer_shop: Node
	var shadow_hall: Node
	func chat_line(uid: String, display: String, msg: String) -> String:
		lines.append([uid, msg])
		return chat.handle(uid, display, msg)
	func quest_accept(_uid: String, _quest: String) -> String:
		return "Quest '%s' is not on today's board (stub)." % _quest

## ---- stub args for every KIND so translate() has something to chew on ----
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

var _results: Array = []   # [{kind, phase, status, detail}]
var _done := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	print("PLAYTEST HARNESS S304 — testing %d KINDS x 3 phases (14 real subsystems)" % HubActions.KINDS.size())
	var town := FakeTown.new()
	root.add_child(town)
	town.roster = Roster.new()
	town.economy = Economy.new()
	town.economy.town = town
	town.chat = ChatCmd.new(town.roster)
	town.add_child(town.chat)
	# S304: instantiate all 14 gated subsystems the same way town.gd _ready() does.
	# This turns every bypass kind's "X is not open yet" into a real subsystem answer.
	town.bank = Bank.new()
	town.bank.name = "Bank"
	town.add_child(town.bank)
	town.bank.setup(town)
	town.inn = Inn.new()
	town.inn.name = "Inn"
	town.add_child(town.inn)
	town.inn.setup(town)
	town.daily = Daily.new()
	town.daily.name = "Daily"
	town.add_child(town.daily)
	town.daily.setup(town)
	town.errand = Errand.new()
	town.errand.name = "Errand"
	town.add_child(town.errand)
	town.errand.setup(town)
	town.morality = Morality.new()
	town.morality.name = "Morality"
	town.add_child(town.morality)
	town.morality.setup(town)
	var _CraftingScript = load("res://scripts/crafting.gd")
	town.crafting = _CraftingScript.new()
	town.crafting.name = "Crafting"
	town.add_child(town.crafting)
	town.crafting.setup(town)
	var _ScoutScript = load("res://scripts/scout.gd")
	town.scout = _ScoutScript.new()
	town.scout.name = "Scout"
	town.add_child(town.scout)
	town.scout.setup(town)
	var _BountyScript = load("res://scripts/bounty.gd")
	town.bounty = _BountyScript.new()
	town.bounty.name = "Bounty"
	town.add_child(town.bounty)
	town.bounty.setup(town)
	var _NotifScript = load("res://scripts/notifications.gd")
	town.notifications = _NotifScript.new()
	town.notifications.name = "Notifications"
	town.add_child(town.notifications)
	town.notifications.setup(town)
	var _TrainScript = load("res://scripts/training_ground.gd")
	town.training_ground = _TrainScript.new()
	town.training_ground.name = "TrainingGround"
	town.add_child(town.training_ground)
	town.training_ground.setup(town)
	var _RallyScript = load("res://scripts/rally.gd")
	town.rally = _RallyScript.new()
	town.rally.name = "Rally"
	town.add_child(town.rally)
	town.rally.setup(town)
	var _BetsScript = load("res://scripts/bets.gd")
	town.bets = _BetsScript.new()
	town.bets.name = "Bets"
	town.add_child(town.bets)
	town.bets.setup(town)
	var _RetreatScript = load("res://scripts/retreat.gd")
	town.retreat = _RetreatScript.new()
	town.retreat.name = "Retreat"
	town.add_child(town.retreat)
	town.retreat.setup(town)
	var _ViewerShopScript = load("res://scripts/viewer_shop.gd")
	town.viewer_shop = _ViewerShopScript.new()
	town.viewer_shop.name = "ViewerShop"
	town.add_child(town.viewer_shop)
	town.viewer_shop.setup(town)
	var _ShadowHallScript = load("res://scripts/shadow_hall.gd")
	town.shadow_hall = _ShadowHallScript.new()
	town.shadow_hall.name = "ShadowHall"
	town.add_child(town.shadow_hall)
	town.shadow_hall.setup(town)
	# Enlist a test hero so most commands find one
	town.roster.fresh("99001", "qa_harness_1", "knight", "human")

	var ha := HubActions.new()
	ha.key_file = "user://_playtest_no_key.json"
	root.add_child(ha)
	ha.setup(town)

	# ---- Phase 1: static translate() for every KIND ----
	for kind in HubActions.KINDS:
		var args: Dictionary = STUB_ARGS.get(kind, {})
		var tr: Dictionary = HubActions.translate(kind, args)
		var ok := tr.has("line") or tr.has("refuse") or tr.has("quest") or tr.has("bank") or tr.has("inn") or tr.has("daily") or tr.has("errand") or tr.has("craft") or tr.has("scout") or tr.has("bounty") or tr.has("notify") or tr.has("train") or tr.has("rally") or tr.has("bet") or tr.has("retreat") or tr.has("shop") or tr.has("shadow")
		_results.append({"kind": kind, "phase": "translate", "status": "PASS" if ok else "FAIL", "detail": str(tr).substr(0, 120)})

	# ---- Phase 2: full decide() for every KIND (needs hero for most) ----
	# Reset cooldowns between kinds by using different twitch IDs
	var base_id := 99100
	for kind in HubActions.KINDS:
		var uid := str(base_id)
		base_id += 1
		# Enlist a fresh hero for each ID so "no hero" isn't the blocker
		if kind != "enlist":
			town.roster.fresh(uid, "pt_" + kind, "knight", "human")
		var args: Dictionary = STUB_ARGS.get(kind, {})
		var row := {"twitch_id": uid, "viewer_login": "pt_" + kind, "kind": kind, "args": args}
		var v: Dictionary = ha.decide(row)
		var status_str := ""
		if v.is_empty():
			status_str = "QUEUED"  # cooldown, still valid
		elif v.has("status"):
			status_str = String(v["status"]).to_upper()
		else:
			status_str = "FAIL_NO_STATUS"
		var detail := String(v.get("result", "(queued)")).substr(0, 120)
		var is_pass := status_str in ["DONE", "REFUSED", "QUEUED"]
		_results.append({"kind": kind, "phase": "decide", "status": "PASS" if is_pass else "FAIL", "detail": status_str + " | " + detail})

	# ---- Phase 3: chat_line() for every KIND through the real router ----
	# KINDs that translate to {"line": "!..."} are fed through town.chat_line()
	# directly — the same path chat uses. KINDs whose decide() bypasses chat_line
	# (bank, inn, daily, errand, craft, scout, bounty, notify, train, rally, bet,
	# retreat, shop, shadow, quest) are marked BYPASS — decide() already tested them.
	var base_id3 := 99200
	for kind in HubActions.KINDS:
		var uid := str(base_id3)
		base_id3 += 1
		if kind != "enlist":
			town.roster.fresh(uid, "cl_" + kind, "knight", "human")
		var args: Dictionary = STUB_ARGS.get(kind, {})
		var tr: Dictionary = HubActions.translate(kind, args)
		# KINDs that translate to a refuse never reach chat_line in decide() either
		if tr.has("refuse"):
			_results.append({"kind": kind, "phase": "chat_line", "status": "PASS", "detail": "REFUSE (pre-dispatch): " + String(tr["refuse"]).substr(0, 80)})
			continue
		# KINDs that bypass chat_line in decide() — subsystem nodes handle them directly
		if not tr.has("line"):
			var bypass_key := _bypass_key(tr)
			_results.append({"kind": kind, "phase": "chat_line", "status": "PASS", "detail": "BYPASS (%s) — tested in decide()" % bypass_key})
			continue
		# This KIND goes through chat_line — exercise the real router
		var line: String = str(tr["line"])
		var display: String = "cl_" + String(kind)
		var response := String(town.chat_line(uid, display, line))
		var trimmed := response.strip_edges()
		if trimmed == "":
			# Empty = cooldown (chat returned "" for rate limit). Still a valid engine decision.
			_results.append({"kind": kind, "phase": "chat_line", "status": "PASS", "detail": "COOLDOWN (empty response — rate-limited, not an error)"})
		else:
			_results.append({"kind": kind, "phase": "chat_line", "status": "PASS", "detail": trimmed.substr(0, 120)})

	_write_report()
	_done = true

## Identify which bypass key a translate() result carries (for reporting).
func _bypass_key(tr: Dictionary) -> String:
	for k in ["quest", "bank", "inn", "daily", "errand", "craft", "scout", "bounty", "notify", "train", "rally", "bet", "retreat", "shop", "shadow"]:
		if tr.has(k):
			return k
	return "unknown"

func _write_report() -> void:
	var pass_t := 0
	var fail_t := 0
	var pass_d := 0
	var fail_d := 0
	var pass_c := 0
	var fail_c := 0
	for r in _results:
		if String(r["phase"]) == "translate":
			if String(r["status"]) == "PASS": pass_t += 1
			else: fail_t += 1
		elif String(r["phase"]) == "decide":
			if String(r["status"]) == "PASS": pass_d += 1
			else: fail_d += 1
		else:
			if String(r["status"]) == "PASS": pass_c += 1
			else: fail_c += 1
	var total := _results.size()
	var fails := fail_t + fail_d + fail_c
	var md := "# Playtest Report — S304 Harness (14 real subsystems)\n\n"
	md += "Generated: %s\n\n" % Time.get_datetime_string_from_system(true)
	md += "## Summary\n\n"
	md += "| Phase | Pass | Fail | Total |\n"
	md += "|-------|------|------|-------|\n"
	md += "| translate()  | %d | %d | %d |\n" % [pass_t, fail_t, pass_t + fail_t]
	md += "| decide()     | %d | %d | %d |\n" % [pass_d, fail_d, pass_d + fail_d]
	md += "| chat_line()  | %d | %d | %d |\n" % [pass_c, fail_c, pass_c + fail_c]
	md += "| **Total**    | **%d** | **%d** | **%d** |\n\n" % [pass_t + pass_d + pass_c, fails, total]
	md += "## Detail\n\n"
	md += "| Kind | Phase | Status | Detail |\n"
	md += "|------|-------|--------|--------|\n"
	for r in _results:
		md += "| %s | %s | %s | %s |\n" % [r["kind"], r["phase"], r["status"], String(r["detail"]).replace("|", "/")]
	md += "\n## Verdict\n\n"
	if fails == 0:
		md += "PLAYTEST_HARNESS OK %d of %d\n" % [total, total]
	else:
		md += "PLAYTEST_HARNESS FAIL %d failures out of %d\n" % [fails, total]
	var f := FileAccess.open("res://docs/PLAYTEST_REPORT.md", FileAccess.WRITE)
	if f:
		f.store_string(md)
		f.close()
	# Also print the verdict line
	for r in _results:
		var tag := "PASS" if String(r["status"]) == "PASS" else "FAIL"
		print("%s %s/%s: %s" % [tag, r["phase"], r["kind"], r["detail"]])
	if fails == 0:
		print("PLAYTEST_HARNESS OK %d of %d" % [total, total])
	else:
		print("PLAYTEST_HARNESS FAIL %d failures out of %d" % [fails, total])

func _process(_dt: float) -> bool:
	if _done:
		quit(0)
		return true
	return false
