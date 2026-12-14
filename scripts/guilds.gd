extends Node
## B-08: viewer-founded guilds. A viewer founds one (founding fee), others join, members pool gold in a
## shared vault. Hub kinds (guild_found / guild_join / guild_leave / guild_deposit / guild_withdraw) and the
## chat subcommands `!guild found|join|leave|deposit|withdraw` both land here, so the rules live once.
## Membership is by uid and a guild is keyed by its lower-cased name; a hero belongs to at most one.

const FOUND_FEE := 500
const NAME_MIN := 3
const NAME_MAX := 24
const MAX_GUILDS := 40
const SAVE_PATH := "user://guilds.json"

var town: Node
## key (lower-case name) -> {name, founder, members: [uid], vault, founded}
var _guilds: Dictionary = {}

func setup(t: Node) -> void:
	town = t
	print("GUILDS on: B-08 (viewer-founded guilds, shared vault)")

func _roster() -> Roster:
	return town.get("roster") if town else null

func _hero(uid: String) -> Dictionary:
	var r := _roster()
	return r.get_hero(uid) if r else {}

func _hname(uid: String) -> String:
	return String(_hero(uid).get("name", "Someone"))

static func clean_name(raw: String) -> String:
	var out := ""
	for ch in raw.strip_edges():
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == " " or ch == "'" or ch == "-":
			out += ch
	while out.contains("  "):
		out = out.replace("  ", " ")
	var words: Array = []
	for w in out.strip_edges().left(NAME_MAX).strip_edges().split(" ", false):
		words.append(String(w).left(1).to_upper() + String(w).substr(1))
	return " ".join(words)

func guild_of(uid: String) -> String:
	for k in _guilds:
		if (_guilds[k]["members"] as Array).has(uid):
			return String(k)
	return ""

func _find(name: String) -> String:
	var k := clean_name(name).to_lower()
	return k if _guilds.has(k) else ""

func _chron(text: String, who: Array) -> void:
	if town and town.has_method("chronicle_line"):
		town.chronicle_line(text, "guild", who)

## Found a guild. Returns "" for no hero, else the line to say.
func found(uid: String, raw_name: String) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	if float(h.get("jail_until", 0.0)) > Time.get_unix_time_from_system():
		return "%s is in the cells and cannot found a guild." % _hname(uid)
	if guild_of(uid) != "":
		return "%s already belongs to %s. Leave it first (!guild leave)." % [_hname(uid), String(_guilds[guild_of(uid)]["name"])]
	var nm := clean_name(raw_name)
	if nm.length() < NAME_MIN:
		return "Name the guild (%d-%d letters): !guild found <name>." % [NAME_MIN, NAME_MAX]
	if _guilds.has(nm.to_lower()) or nm.to_lower() == "bellmire guild":
		return "There is already a guild called %s." % nm
	if _guilds.size() >= MAX_GUILDS:
		return "Bellmire has all the guilds it can hold."
	var r := _roster()
	if not r.spend(h, FOUND_FEE, "other", uid):
		return "%s needs %d gold to found a guild - you have %d." % [_hname(uid), FOUND_FEE, int(h.get("gold", 0))]
	_guilds[nm.to_lower()] = {"name": nm, "founder": uid, "members": [uid], "vault": 0, "founded": int(Time.get_unix_time_from_system())}
	r.changed.emit(uid)
	_chron("%s founds the %s guild." % [_hname(uid), nm], [_hname(uid)])
	return "%s founds the %s guild for %d gold. Its vault is empty - members add to it with !guild deposit <gold>." % [_hname(uid), nm, FOUND_FEE]

func join(uid: String, raw_name: String) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	if guild_of(uid) != "":
		return "%s already belongs to %s." % [_hname(uid), String(_guilds[guild_of(uid)]["name"])]
	var k := _find(raw_name)
	if k == "":
		return "No guild called \"%s\". The guild list is on the hub, under Guild." % clean_name(raw_name).left(24)
	(_guilds[k]["members"] as Array).append(uid)
	_chron("%s joins the %s guild." % [_hname(uid), String(_guilds[k]["name"])], [_hname(uid)])
	return "%s joins the %s guild." % [_hname(uid), String(_guilds[k]["name"])]

func leave(uid: String) -> String:
	if _hero(uid).is_empty():
		return ""
	var k := guild_of(uid)
	if k == "":
		return "%s belongs to no guild." % _hname(uid)
	var g: Dictionary = _guilds[k]
	(g["members"] as Array).erase(uid)
	var nm := String(g["name"])
	if (g["members"] as Array).is_empty():
		_guilds.erase(k)
		_chron("The %s guild closes its doors." % nm, [_hname(uid)])
		return "%s leaves %s - the last one out, so the guild closes (its vault goes to the town)." % [_hname(uid), nm]
	if String(g["founder"]) == uid:
		g["founder"] = String((g["members"] as Array)[0])
	return "%s leaves the %s guild." % [_hname(uid), nm]

func deposit(uid: String, amount: int) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	var k := guild_of(uid)
	if k == "":
		return "%s belongs to no guild - found one with !guild found <name>." % _hname(uid)
	if amount <= 0:
		return "Say how much gold to put in the vault."
	if not _roster().spend(h, amount, "other", uid):
		return "%s has %d gold, not %d." % [_hname(uid), int(h.get("gold", 0)), amount]
	_guilds[k]["vault"] = int(_guilds[k]["vault"]) + amount
	_roster().changed.emit(uid)
	return "%s puts %d gold in the %s vault (now %d)." % [_hname(uid), amount, String(_guilds[k]["name"]), int(_guilds[k]["vault"])]

func withdraw(uid: String, amount: int) -> String:
	var h := _hero(uid)
	if h.is_empty():
		return ""
	var k := guild_of(uid)
	if k == "":
		return "%s belongs to no guild." % _hname(uid)
	if amount <= 0:
		return "Say how much gold to take from the vault."
	var v := int(_guilds[k]["vault"])
	if amount > v:
		return "The %s vault holds %d gold, not %d." % [String(_guilds[k]["name"]), v, amount]
	_guilds[k]["vault"] = v - amount
	h["gold"] = int(h.get("gold", 0)) + amount
	_roster().changed.emit(uid)
	return "%s takes %d gold from the %s vault (now %d)." % [_hname(uid), amount, String(_guilds[k]["name"]), v - amount]

## One chat/hub entry: sub = found|join|leave|deposit|withdraw|vault, arg = name or amount.
func command(uid: String, sub: String, arg: String) -> String:
	match sub:
		"found", "create", "start": return found(uid, arg)
		"join": return join(uid, arg)
		"leave", "quit": return leave(uid)
		"deposit", "put": return deposit(uid, int(arg))
		"withdraw", "take": return withdraw(uid, int(arg))
		_: return status(uid)

func status(uid: String) -> String:
	var k := guild_of(uid)
	if k == "":
		return "You belong to no guild. Found one for %d gold: !guild found <name>. Or join one: !guild join <name>. (See the hub, Guild tab.)" % FOUND_FEE
	var g: Dictionary = _guilds[k]
	return "%s - %d member%s, vault %d gold." % [String(g["name"]), (g["members"] as Array).size(), "" if (g["members"] as Array).size() == 1 else "s", int(g["vault"])]

## Rows for the snapshot's guilds.list (viewer guilds only; the Bellmire Guild row is added by the publisher).
func list_rows() -> Array:
	var out: Array = []
	for k in _guilds:
		var g: Dictionary = _guilds[k]
		out.append({"name": String(g["name"]), "motto": "Founded by %s. Vault %d gold." % [_hname(String(g["founder"])), int(g["vault"])],
			"members": (g["members"] as Array).size(), "standing": int(g["vault"]), "hall": "Bellmire", "vault": int(g["vault"])})
	return out

## The hero's own guild row for the snapshot, or {} when they belong to none.
func hero_row(uid: String) -> Dictionary:
	var k := guild_of(uid)
	if k == "":
		return {}
	var g: Dictionary = _guilds[k]
	var roll: Array = []
	for m in (g["members"] as Array):
		roll.append({"name": _hname(String(m)), "rank": "founder" if String(m) == String(g["founder"]) else "member"})
		if roll.size() >= 30:
			break
	return {"name": String(g["name"]), "rank": "Founder" if String(g["founder"]) == uid else "Member",
		"motto": "Founded by %s." % _hname(String(g["founder"])), "standing": int(g["vault"]), "members": (g["members"] as Array).size(),
		"vault": {"gold": int(g["vault"])}, "roll": roll}

func save_all() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_guilds))

func load_all() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for k in parsed:
			var g: Variant = parsed[k]
			if g is Dictionary and g.has("name") and g.has("members"):
				var ms: Array = []
				for m in (g["members"] as Array):
					ms.append(String(m))
				_guilds[String(k)] = {"name": String(g["name"]), "founder": String(g.get("founder", "")), "members": ms,
					"vault": int(g.get("vault", 0)), "founded": int(g.get("founded", 0))}
