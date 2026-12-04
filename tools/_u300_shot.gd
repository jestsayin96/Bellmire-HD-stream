extends SceneTree
## U300: resting-state 2x2 render at 100/125/150%. Args after --: <tag>
var _t: Node3D
var _eye: RtsCamera
var _f := 0
var _si := 0
var _tag := "after"
const SCALES := [1.0, 1.25, 1.5]
const OUT := "res://renders/cycles/20261203_u300"
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		_tag = a[0]
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
func _process(_dt: float) -> bool:
	_f += 1
	if _f == 20:
		_eye = RtsCamera.new()
		_t.add_child(_eye)
		_eye.setup(_t)
	if _f >= 150 and (_f - 150) % 90 == 0:
		var sc: float = SCALES[_si]
		if _f > 150:
			var img := root.get_texture().get_image()
			var nm := "%s_%dx%d_s%d" % [_tag, root.size.x, root.size.y, int(round(sc * 100.0))]
			img.save_png(ProjectSettings.globalize_path(OUT + "/" + nm + ".png"))
			print("U300_SHOT ", nm)
			_si += 1
			if _si >= SCALES.size():
				UiTheme.set_scale(1.0)
				return true
		UiTheme.set_scale(SCALES[_si])
	return false
