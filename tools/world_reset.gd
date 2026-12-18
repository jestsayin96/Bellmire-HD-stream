extends SceneTree
## World reset (18 Dec). DRY RUN unless --apply. Puts every hero back to level 1 with the starting kit and keeps who
## they are (name, Twitch id, calling, path, people, voice, look) and what channel points or bits bought.
##
##   godot --headless --path . -s tools/world_reset.gd -- --dir <save folder> --out <report.md> [--apply] [--live]
##
## A folder outside a jests test folder is refused without --live. --apply copies every file in the folder to
## <folder>/reset_backup_<time>/ before it writes anything. Run it with the game closed.

const KEEP := ["id", "name", "class", "spec", "species", "background", "voice", "sex", "body", "look",
	"profile_image_url", "avatar_checked_at", "last_seen_at",
	"points_bought"]          # everything a channel-point or bits reward leaves behind is recorded here
const POTIONS_KEPT := 3       # "Patch up my hero" (channel points) puts potions in the pack and nothing marks them
const EMPTIED := ["reputation.json", "guilds.json", "gold_sinks.json", "town_stats.json", "dice_history.json", "exchange.json"]

var lines: Array = []

func say(s: String) -> void:
	lines.append(s)
	print(s)

func _arg(name: String, fallback := "") -> String:
	var a := OS.get_cmdline_user_args()
	var i := a.find(name)
	return String(a[i + 1]) if i >= 0 and i + 1 < a.size() else fallback

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := _arg("--dir").replace("\\", "/").trim_suffix("/")
	var apply := args.has("--apply")
	if dir == "" or not FileAccess.file_exists(dir + "/roster.json"):
		printerr("world_reset: give --dir <folder holding roster.json>")
		quit(2)
		return
	if not dir.contains("/jests_test_userdata") and not args.has("--live"):
		printerr("world_reset: REFUSED. %s is not a test folder. Add --live only when the real reset is meant." % dir)
		quit(3)
		return
	var doc = JSON.parse_string(FileAccess.get_file_as_string(dir + "/roster.json"))
	if not (doc is Dictionary) or not (doc.get("heroes") is Dictionary):
		printerr("world_reset: roster.json could not be read - nothing done")
		quit(4)
		return
	var fresh_maker: Node = load("res://scripts/roster.gd").new()
	var heroes: Dictionary = doc["heroes"]
	var after := {}
	say("# World reset - %s" % ("APPLIED" if apply else "DRY RUN (nothing was written)"))
	say("")
	say("| hero | calling | level | gold | bank | weapon/armour | kills | errands | what goes |")
	say("|---|---|---|---|---|---|---|---|---|")
	var i := 0
	for uid in heroes.keys():
		var was: Dictionary = heroes[uid]
		var h := _reset_hero(fresh_maker, String(uid), was)
		after[uid] = h
		i += 1
		var gone: Array = []
		for k in was.keys():
			if not h.has(k):
				gone.append(String(k))
		gone.sort()
		say("| %d | %s %s | %d -> %d | %d -> %d | %d -> 0 | %d/%d -> %d/%d | %d -> 0 | %d -> 0 | %s |" % [i, h.get("species", ""), h.get("class", ""),
			int(was.get("level", 1)), int(h["level"]), int(was.get("gold", 0)), int(h["gold"]), int(was.get("bank", 0)),
			int(was.get("weapon", 0)), int(was.get("armour", 0)), int(h["weapon"]), int(h["armour"]),
			int(was.get("kills", 0)), int(was.get("errand_total", 0)), ", ".join(gone)])
	say("")
	say("Heroes: %d. Kept for every hero: %s; potions up to %d." % [heroes.size(), ", ".join(KEEP), POTIONS_KEPT])
	say("Dropped bags cleared: %d. Memorial of the fallen and the bits patrons are kept." % (doc.get("bags", {}) as Dictionary if doc.get("bags") is Dictionary else {}).size())
	say("Emptied: %s." % ", ".join(EMPTIED.filter(func(f): return FileAccess.file_exists(dir + "/" + f))))
	if apply:
		var back := "%s/reset_backup_%s" % [dir, Time.get_datetime_string_from_system().replace(":", "-")]
		DirAccess.make_dir_recursive_absolute(back)
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".json") or f.contains(".json."):
				if DirAccess.copy_absolute(dir + "/" + f, back + "/" + f) != OK:
					printerr("world_reset: could not back up %s - nothing changed" % f)
					quit(5)
					return
		doc["heroes"] = after
		doc["bags"] = {} if doc.get("bags") is Dictionary else []
		_write(dir + "/roster.json", JSON.stringify(doc))
		for f in EMPTIED:
			if FileAccess.file_exists(dir + "/" + f):
				_write(dir + "/" + f, "{}")
			for extra in [f + ".bak", f + ".day"]:
				if FileAccess.file_exists(dir + "/" + extra):
					DirAccess.remove_absolute(dir + "/" + extra)     # a stale copy would be restored over the reset
		for extra in ["roster.json.bak", "roster.json.day"]:
			if FileAccess.file_exists(dir + "/" + extra):
				DirAccess.remove_absolute(dir + "/" + extra)
		say("Backup: %s" % back)
	var out := _arg("--out")
	if out != "":
		_write(out, "\n".join(lines) + "\n")
	fresh_maker.free()
	quit(0)

func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		printerr("world_reset: cannot write " + path)
		return
	f.store_string(text)
	f.close()

## the same hero, new: built by the game's own Roster.fresh so kit and stat rolls match a new enlistment
func _reset_hero(maker: Node, uid: String, was: Dictionary) -> Dictionary:
	maker.rng.seed = hash(uid)          # the dry run shows exactly what --apply will write
	maker.heroes = {}
	var h: Dictionary = maker.fresh(uid, String(was.get("name", "")), String(was.get("class", "")), String(was.get("species", "")))
	for k in KEEP:
		if was.has(k):
			h[k] = was[k]
	h["potions"] = clampi(int(was.get("potions", 0)), int(h.get("potions", 1)), POTIONS_KEPT)
	var bought: Dictionary = h.get("points_bought", {})
	if bought.has("familiar"):
		h["familiar"] = bought["familiar"]
	elif was.has("familiar") and bool((was["familiar"] as Dictionary).get("hat", false)):
		h["familiar"] = was["familiar"]
	if bought.has("dye"):
		h["cos"] = {"dye": bought["dye"]}
	if bought.has("order"):
		h["order"] = bought["order"]
		h["order_jobs"] = 0
	return h
