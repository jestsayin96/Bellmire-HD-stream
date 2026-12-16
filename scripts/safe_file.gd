extends RefCounted
## Saves that a crash cannot empty (the stream runs unattended and these hold viewers' heroes). A write goes
## beside the file first, the last good copy is kept as .bak (and one from earlier in the day as .day), and a
## read falls back to them when the file is missing or torn.

const DAY_S := 6 * 3600

static func write(path: String, text: String) -> bool:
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
