extends Node
## What PLAY.bat starts: puts the loading screen up, then brings in the town. The town is built in one long
## step, so the bar rests while that happens.

const Title := preload("res://scripts/player/title.gd")
const UI := preload("res://scripts/player/ui.gd")
const Store := preload("res://scripts/player/store.gd")

var _screen: CanvasLayer
var _town: Node
var _step := 0

func _ready() -> void:
	Store.load_settings()
	Title.wanted = true
	UI.fit(get_window())
	_screen = Title.new()
	_screen.layer = 90
	add_child(_screen)
	_screen.show_loading(0.08, "Unrolling the maps...")
	ResourceLoader.load_threaded_request("res://Town.tscn")

func _process(_delta: float) -> void:
	_step += 1
	if _town == null:
		var got: Array = []
		var state := ResourceLoader.load_threaded_get_status("res://Town.tscn", got)
		if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_screen.show_loading(0.08 + 0.3 * float(got[0]), "Unrolling the maps...")
			return
		_screen.show_loading(0.45, "Raising Bellmire...")
		if _step < 4:          # let that line be drawn before the long step
			return
		_town = (ResourceLoader.load_threaded_get("res://Town.tscn") as PackedScene).instantiate()
		get_tree().root.add_child(_town)
		get_tree().current_scene = _town
		_step = 0
		return
	var player: Node = _town.get_node_or_null("Player")
	if player != null and player.get("title") != null and player.title.open:
		_screen.show_loading(1.0, "Welcome.")
		if _step > 20:
			queue_free()
	elif _step > 600:          # no hero to play: show what the town has to say
		queue_free()
