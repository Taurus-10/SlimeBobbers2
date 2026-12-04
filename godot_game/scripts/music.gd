extends Node

const TRACKS := {
	"menu": "res://audio2/menu-music.mp3",
	"game": "res://audio2/background-overworld-music.mp3",
	"satan": "res://audio2/satan-music.mp3",
}

var _player: AudioStreamPlayer
var _current := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	_player.volume_db = -9.0
	add_child(_player)


func _process(_dt: float) -> void:
	var cs := get_tree().current_scene
	if cs == null:
		return
	var p := cs.scene_file_path
	var track := "menu"
	if p.ends_with("game.tscn"):
		track = "game"
	elif p.ends_with("satan.tscn"):
		track = "satan"
	elif p.ends_with("game_over.tscn"):
		track = "none"
	play(track)


func play(track: String) -> void:
	if track == _current and _player.playing:
		return
	_current = track
	var path: String = TRACKS.get(track, "")
	if path == "" or not ResourceLoader.exists(path):
		_player.stop()
		return
	var s = load(path)
	if s is AudioStreamMP3:
		s.loop = true
	_player.stream = s
	_player.play()
