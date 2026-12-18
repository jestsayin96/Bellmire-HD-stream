extends RefCounted
## Saves that a crash cannot empty (the stream runs unattended and these hold viewers' heroes). A write goes
## beside the file first, the last good copy is kept as .bak (and one from earlier in the day as .day), and a
## read falls back to them when the file is missing or torn.

const DAY_S := 6 * 3600

## Mr E 17 Dec: A TEST MAY NEVER WRITE THE REAL SAVES. Test runs overwrote the viewers' heroes. A run is a test run when
## it is headless, a --script run, or any of the test switches is set; such a run may write only inside its own user
## data folder (tools/test_run.sh / .ps1 point APPDATA at ../jests_test_userdata). Anywhere else every save is refused.
const TEST_DIR := "/jests_test_userdata/"
const TEST_ENV := ["JESTS_CAP", "JESTS_NO_TWITCH", "JESTS_NO_PERSIST", "JESTS_SOAK", "JESTS_SHOT", "JESTS_DRAGON",
	"JESTS_RAIDS_FORCE", "JESTS_RAID_T", "JESTS_SCOUT_S"]
static var _locked := -1

static func locked() -> bool:
	if _locked < 0:
		var test := DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--script")
		for v: String in TEST_ENV:
			if OS.get_environment(v) != "":
				test = true
		_locked = 1 if test and not OS.get_user_data_dir().replace("\\", "/").contains(TEST_DIR) else 0
		if _locked == 1:
			print("[SAVE-LOCKED] test run outside a test data folder: nothing will be saved (use tools/test_run)")
	return _locked == 1

static func write(path: String, text: String) -> bool:
	if locked():
		return false
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("save: cannot write %s" % tmp)
		return false
	f.store_string(text)
	f.flush()
	var bad := f.get_error() != OK
	f.close()
	if bad:
		return false                       # disk full or the like: the old save stays
	var real := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path) and _ok(path):
		DirAccess.copy_absolute(real, real + ".bak")
		var day := path + ".day"
		if not FileAccess.file_exists(day) or Time.get_unix_time_from_system() - float(FileAccess.get_modified_time(day)) > DAY_S:
			DirAccess.copy_absolute(real, real + ".day")
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), real) == OK

static func _ok(path: String) -> bool:
	var j := JSON.new()
	return j.parse(FileAccess.get_file_as_string(path)) == OK

## the newest readable copy, parsed; null when there is none at all
static func read_json(path: String) -> Variant:
	for p: String in [path, path + ".bak", path + ".day"]:
		if not FileAccess.file_exists(p):
			continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(p)) == OK:
			if p != path:
				push_warning("save: %s was unreadable, using %s" % [path, p])
			return j.data
	return null
