class_name PlanetInspector
extends Node3D
## Shows a big spinning copy of the selected planet with a fact panel.
## Plays a voice-over if res://assets/audio/voice/<planet>.ogg exists.

const DISPLAY_RADIUS := 0.07
const VOICE_FOLDER := "res://assets/audio/voice/"
const SELECT_SOUND := "res://assets/audio/select.ogg"

var _model_holder: Node3D
var _model: Node3D
var _label: Label3D
var _voice: AudioStreamPlayer3D
var _sfx: AudioStreamPlayer3D
var play_button: VRButton
var current_planet_name: String = ""


func _ready() -> void:
	_model_holder = Node3D.new()
	_model_holder.position = Vector3(0, 0.15, 0)
	add_child(_model_holder)

	# Light so the copy isn't dark
	var light := OmniLight3D.new()
	light.position = Vector3(0.1, 0.3, 0.3)
	light.omni_range = 1.0
	light.light_energy = 1.5
	add_child(light)

	add_child(_make_background())

	_label = Label3D.new()
	_label.position = Vector3(0, 0.04, 0.002)
	_label.pixel_size = 0.0007
	_label.font_size = 40
	_label.outline_size = 10
	_label.width = 700
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_label.text = "Point at a planet and pull the trigger to learn about it."
	add_child(_label)

	_voice = AudioStreamPlayer3D.new()
	add_child(_voice)
	_sfx = AudioStreamPlayer3D.new()
	add_child(_sfx)
	visible = false   # hidden until a planet is selected

	play_button = VRButton.new()
	play_button.name = "PlayMiniGameButton"
	play_button.position = Vector3(0.0, -0.295, 0.005)
	add_child(play_button)
	play_button.setup("Play Mini-Game")
	play_button.pressed.connect(_on_play_button_pressed)


func _process(delta: float) -> void:
	if _model:
		_model.rotate_y(0.5 * delta)


func inspect(data: Dictionary) -> void:
	visible = true
	current_planet_name = String(data.name)
	play_button.set_text("Play " + current_planet_name + " Mini Game")

	# Replace the old model with a big copy of the new planet
	if _model:
		_model.queue_free()
	_model = Node3D.new()
	_model.add_child(Planet.make_sphere(DISPLAY_RADIUS, data))
	if data.get("rings", false):
		_model.add_child(Planet.make_rings(DISPLAY_RADIUS))
	_model_holder.add_child(_model)

	# Pop-in animation
	_model.scale = Vector3.ONE * 0.01
	var tween := create_tween()
	tween.tween_property(_model, "scale", Vector3.ONE, 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_label.text = _build_text(data)
	_play(_sfx, SELECT_SOUND)
	_play(_voice, VOICE_FOLDER + String(data.name).to_lower() + ".ogg")


func _build_text(data: Dictionary) -> String:
	var text: String = data.name + "\n"
	text += data.type + "\n\n"
	for fact in data.facts:
		text += "- " + fact + "\n"
	return text


# Plays a sound only if the file exists, so missing audio never crashes the game
func _play(player: AudioStreamPlayer3D, path: String) -> void:
	if ResourceLoader.exists(path):
		player.stream = load(path)
		player.play()
	else:
		player.stop()


func _make_background() -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.54, 0.30)

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.05, 0.05, 0.12, 0.75)

	var panel := MeshInstance3D.new()
	panel.mesh = mesh
	panel.material_override = material
	panel.position = Vector3(0, -0.10, 0)
	return panel


func _on_play_button_pressed() -> void:
	if current_planet_name.is_empty():
		return
	var manager := get_tree().get_first_node_in_group("minigame_manager")
	if manager and manager.has_method("start_minigame"):
		manager.start_minigame(current_planet_name)
