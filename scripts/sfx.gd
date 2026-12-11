extends Node
## Global sound effects, added as an autoload called "Sfx".
## Sfx.play("click") plays res://assets/audio/click.ogg (silently skips missing files).
## Every VRButton in the app automatically plays "click" when pressed,
## so all mini games and the quiz get button sounds without changing their code.

const FOLDER := "res://assets/audio/"

var _cache := {}   # sound name -> loaded sound (or null if the file doesn't exist)


func _ready() -> void:
	# Godot tells us about every node added to the game; hook up any VRButton we see
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is VRButton:
		if node.has_meta("silent"):
			return   # buttons marked silent play their own sounds instead
		node.pressed.connect(play.bind("select", -17.0))


func play(sound_name: String, volume_db := 0.0) -> void:
	var stream := _load(sound_name)
	if stream == null:
		return
	# A fresh player per sound, so sounds can overlap; it deletes itself when done
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


func _load(sound_name: String) -> AudioStream:
	if not _cache.has(sound_name):
		var path := FOLDER + sound_name + ".ogg"
		_cache[sound_name] = load(path) if ResourceLoader.exists(path) else null
	return _cache[sound_name]
