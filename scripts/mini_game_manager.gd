class_name MiniGameManager
extends Node3D

signal minigame_started(planet_name: String)
signal minigame_ended(planet_name: String, score: int)

# Maps planet names to their mini game scripts
const MINIGAME_SCRIPTS := {
	"Moon": "res://scripts/minigame_moon.gd",
	"Venus": "res://scripts/venus_game.gd",
	"Earth": "res://scripts/earth_game.gd",
	"Sun": "res://scripts/minigame_sun.gd",
	"Saturn": "res://scripts/minigame_saturn.gd",
	"Mars": "res://scripts/mars_game.gd",
	"Jupiter": "res://scripts/jupiter_game.gd",
	"Mercury": "res://scripts/mercury_game.gd",
	"Uranus": "res://scripts/uranus_game.gd",
	"Neptune": "res://scripts/neptune_game.gd",
	"Quiz": "res://scripts/quiz.gd",
}

# Distance in front of the player (matches VR and desktop camera)
@export var spawn_offset := Vector3(0.0, 1.35, -1.1)

var active_game: Node3D = null
var active_planet: String = ""
var _saved_collision_layers: Dictionary = {}

# Add manager to group
func _ready() -> void:
	add_to_group("minigame_manager")

# Load planet mini game in front of player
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
	_add_close_button(active_game)
	Sfx.play("open")
	active_planet = planet_name
	if active_game.has_signal("game_finished"):
		active_game.connect("game_finished", _on_game_finished)

	_set_background_active(false)
	minigame_started.emit(planet_name)
	print("[MiniGameManager] Started mini-game for: ", planet_name)

# Close the mini game
func close_minigame() -> void:
	if active_game != null:
		var finished_planet := active_planet
		active_game.queue_free()
		active_game = null
		active_planet = ""
		_set_background_active(true)
		minigame_ended.emit(finished_planet, 0)

# Delete the mini game
func _on_game_finished(score: int) -> void:
	Sfx.play("complete")
	var finished_planet := active_planet
	if active_game != null:
		active_game.queue_free()
		active_game = null
		active_planet = ""
	_set_background_active(true)
	minigame_ended.emit(finished_planet, score)

# Hide and show the main solar system when playing
func _set_background_active(active: bool) -> void:
	var scene_root := get_parent()
	if scene_root == null:
		return

	for node_name in ["SolarSystem", "PlanetInspector", "Title", "QuizLauncher"]:
		var target := scene_root.find_child(node_name, true, false)
		if target:
			if target is Node3D:
				target.visible = active
			_toggle_area_collisions(target, active)

	if active:
		_saved_collision_layers.clear()

# Turn off clicks on the hidden planets
func _toggle_area_collisions(node: Node, active: bool) -> void:
	if node is Area3D:
		var area := node as Area3D
		if not active:
			_saved_collision_layers[area] = area.collision_layer
			area.collision_layer = 0
		elif _saved_collision_layers.has(area):
			area.collision_layer = _saved_collision_layers[area]

	for child in node.get_children():
		_toggle_area_collisions(child, active)

# Every mini game and the quiz get the same small X in the top-right corner to leave early
func _add_close_button(game: Node3D) -> void:
	var button := VRButton.new()
	button.position = Vector3(0.45, 0.36, 0.03)
	game.add_child(button)
	button.setup("X", Vector2(0.06, 0.06), Color(0.55, 0.18, 0.22, 0.92))
	button.pressed.connect(close_minigame)
