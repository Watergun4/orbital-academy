class_name PlanetInspector
extends Node3D
## Shows a big spinning copy of the selected planet, its facts, and a Play button for its mini game.
## The dark panel resizes to fit the text, so long facts never spill outside it.
## Stays hidden until a planet is selected.
## Plays a voice-over if res://assets/audio/voice/<planet>.ogg exists.

const DISPLAY_RADIUS := 0.07
const VOICE_FOLDER := "res://assets/audio/voice/"
const SELECT_SOUND := "res://assets/audio/select.ogg"
const PIXEL := 0.0006          # metres per text pixel
const TEXT_WIDTH_PX := 680     # facts wrap at this width (680 x 0.0006 = 41 cm)
const PADDING := 0.03          # space between the text and the panel's edge

var _model_holder: Node3D
var _model: Node3D
var _name_label: Label3D
var _facts_label: Label3D
var _panel: MeshInstance3D
var _panel_mesh: QuadMesh
var _play_button: VRButton
var _current_name := ""
var _voice: AudioStreamPlayer3D
var _sfx: AudioStreamPlayer3D


func _ready() -> void:
	_model_holder = Node3D.new()
	_model_holder.position = Vector3(0, 0.16, 0)
	add_child(_model_holder)

	# Light so the copy isn't dark
	var light := OmniLight3D.new()
	light.position = Vector3(0.1, 0.3, 0.3)
	light.omni_range = 1.0
	light.light_energy = 1.5
	add_child(light)

	# Dark see-through panel behind the text (resized in _fit_panel)
	_panel_mesh = QuadMesh.new()
	var panel_material := StandardMaterial3D.new()
	panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	panel_material.albedo_color = Color(0.05, 0.05, 0.12, 0.8)
	panel_material.render_priority = -1   # always draw the panel behind the text
	_panel = MeshInstance3D.new()
	_panel.mesh = _panel_mesh
	_panel.material_override = panel_material
	add_child(_panel)

	# Planet name (big) and facts (wrapped, below it)
	_name_label = _make_label(52, Vector3(0, 0.06, 0.002))
	_facts_label = _make_label(36, Vector3(0, 0.025, 0.002))
	_facts_label.width = TEXT_WIDTH_PX
	_facts_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_facts_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_facts_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP

	_voice = AudioStreamPlayer3D.new()
	add_child(_voice)
	_sfx = AudioStreamPlayer3D.new()
	add_child(_sfx)
	_sfx.volume_db = -17.0   # match the quieter button clicks

	# The mini game manager shows this again after games; stay hidden if nothing was selected yet
	visibility_changed.connect(_on_visibility_changed)
	visible = false

func _process(delta: float) -> void:
	if _model:
		_model.rotate_y(0.5 * delta)


func inspect(data: Dictionary) -> void:
	_current_name = data.name   # set first, so the panel doesn't hide itself again
	visible = true

	# Replace the old model with a big copy of the new planet, with a pop-in
	if _model:
		_model.queue_free()
	_model = Node3D.new()
	_model.add_child(Planet.make_sphere(DISPLAY_RADIUS, data))
	if data.get("rings", false):
		_model.add_child(Planet.make_rings(DISPLAY_RADIUS))
	_model_holder.add_child(_model)
	_model.scale = Vector3.ONE * 0.01
	var tween := create_tween()
	tween.tween_property(_model, "scale", Vector3.ONE, 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_name_label.text = data.name
	_facts_label.text = _build_facts(data)
	_update_play_button()
	_fit_panel()

	_play(_sfx, SELECT_SOUND)
	_play(_voice, VOICE_FOLDER + String(data.name).to_lower() + ".ogg")


func _build_facts(data: Dictionary) -> String:
	var text: String = data.type + "\n"
	for fact in data.facts:
		text += "\n- " + fact
	return text


# Creates the Play button the first time it's needed, and shows it only if this planet has a game
func _update_play_button() -> void:
	var has_game := MiniGameManager.MINIGAME_SCRIPTS.has(_current_name)
	if has_game and _play_button == null:
		_play_button = VRButton.new()
		add_child(_play_button)
		_play_button.setup("Play mini game", Vector2(0.26, 0.055), Color(0.16, 0.52, 0.32, 0.95))
		_play_button.pressed.connect(_on_play)
	if _play_button:
		_play_button.visible = has_game


# Measures the text and fits the panel (and the Play button) around it
func _fit_panel() -> void:
	await get_tree().process_frame   # the labels finish laying out their text after this frame
	var name_box := _name_label.get_aabb()
	var facts_box := _facts_label.get_aabb()

	var top := _name_label.position.y + name_box.end.y
	var bottom := _facts_label.position.y + facts_box.position.y
	var left := minf(_name_label.position.x + name_box.position.x, _facts_label.position.x + facts_box.position.x)
	var right := maxf(_name_label.position.x + name_box.end.x, _facts_label.position.x + facts_box.end.x)

	# Play button centred under the text, inside the panel
	if _play_button and _play_button.visible:
		_play_button.position = Vector3((left + right) / 2.0, bottom - 0.05, 0.004)
		bottom -= 0.085

	_panel_mesh.size = Vector2(right - left + PADDING * 2.0, top - bottom + PADDING * 2.0)
	_panel.position = Vector3((left + right) / 2.0, (top + bottom) / 2.0, 0)


func _on_play() -> void:
	var manager := get_tree().get_first_node_in_group("minigame_manager") as MiniGameManager
	if manager:
		manager.start_minigame(_current_name)


func _on_visibility_changed() -> void:
	if visible and _current_name == "":
		hide.call_deferred()


# Plays a sound only if the file exists, so missing audio never crashes the game
func _play(player: AudioStreamPlayer3D, path: String) -> void:
	if ResourceLoader.exists(path):
		player.stream = load(path)
		player.play()
	else:
		player.stop()


func _make_label(size: int, pos: Vector3) -> Label3D:
	var label := Label3D.new()
	label.position = pos
	label.pixel_size = PIXEL
	label.font_size = size
	label.outline_size = 10
	label.modulate = Color.WHITE
	label.render_priority = 2            # text always on top of the panel
	label.outline_render_priority = 1    # outline just behind the text
	add_child(label)
	return label
