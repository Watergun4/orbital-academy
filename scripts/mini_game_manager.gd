class_name MiniGameManager
extends Node3D

signal minigame_started(planet_name: String)
signal minigame_ended(planet_name: String, score: int)

# maps planet names to their mini game scripts
const MINIGAME_SCRIPTS := {
	"Neptune": "res://scripts/minigame_neptune.gd",
}

# distance in front of the player (matches VR and desktop camera)
@export var spawn_offset := Vector3(0.0, 1.35, -1.1)

var active_game: Node3D = null
var active_planet: String = ""

func _ready() -> void:
	add_to_group("minigame_manager")

func start_minigame(planet_name: String) -> void:
	if active_game != null:
		close_minigame()

	if not MINIGAME_SCRIPTS.has(planet_name):
		print("[MiniGameManager] Mini-game for ", planet_name, " is not implemented yet.")
		return

	var script_path: String = MINIGAME_SCRIPTS[planet_name]
	if not ResourceLoader.exists(script_path):
		print("[MiniGameManager] Script not found yet: ", script_path)
		return

	var game_script: GDScript = load(script_path)
	active_game = Node3D.new()
	active_game.name = planet_name + "MiniGame"
	active_game.set_script(game_script)
	active_game.position = spawn_offset
	add_child(active_game)

	active_planet = planet_name
	if active_game.has_signal("game_finished"):
		active_game.connect("game_finished", _on_game_finished)

	minigame_started.emit(planet_name)
	print("[MiniGameManager] Started mini-game for: ", planet_name)

func close_minigame() -> void:
	if active_game != null:
		var finished_planet := active_planet
		active_game.queue_free()
		active_game = null
		active_planet = ""
		minigame_ended.emit(finished_planet, 0)

func _on_game_finished(score: int) -> void:
	var finished_planet := active_planet
	if active_game != null:
		active_game.queue_free()
		active_game = null
		active_planet = ""
	minigame_ended.emit(finished_planet, score)
