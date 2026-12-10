extends Node3D
## Solar System Quiz: 10 multiple choice questions, one for each mini game.
## Can be taken any time from the main scene, even before playing the games.
## Point at an answer and pinch. Instant feedback with an explanation, then a final score.
## Loaded by the MiniGameManager like a mini game, so it uses the same game_finished signal.

signal game_finished(score: int)

# Each question: [question, [correct answer, wrong, wrong], explanation]
# The correct answer is always listed first; the buttons are shuffled on screen.
const QUESTIONS := [
	# Moon game
	["Why do we see different phases of the Moon?",
		["We see different amounts of its sunlit side", "Earth's shadow covers part of it", "The Moon changes shape"],
		"The Sun always lights half the Moon. As it orbits Earth, we see more or less of that lit half."],
	# Mars game
	["Drop a ball from the same height on Earth and on Mars. Which lands first?",
		["The one on Earth", "The one on Mars", "They land at the same time"],
		"Mars's gravity is only about 38% of Earth's, so things fall slower there."],
	# Saturn game
	["Which planet would float in a giant bathtub of water?",
		["Saturn", "Earth", "Mars"],
		"Saturn's average density is 0.687 g/cm³, less than water's 1.0 g/cm³."],
	# Earth game
	["Why can Earth have oceans of liquid water?",
		["It's in the Goldilocks zone", "It's the biggest rocky planet", "It spins the fastest"],
		"Not too close to the Sun and not too far: water doesn't boil away or freeze."],
	# Jupiter game
	["About how many Earths would fit inside Jupiter?",
		["About 1,300", "About 100", "About 10"],
		"Jupiter is about 11 times wider than Earth, and 11 x 11 x 11 is about 1,300."],
	# Venus game
	["Venus is further from the Sun than Mercury. Why is it hotter?",
		["Its thick clouds trap the heat", "It's a bigger planet", "It has volcanoes"],
		"The greenhouse effect traps heat on Venus, about 465 °C - hotter than Mercury."],
	# Sun game
	["What happens in the Sun's core to make it shine?",
		["Hydrogen fuses into helium", "Coal burns like a fire", "Lava erupts from volcanoes"],
		"At 15 million °C, four hydrogen nuclei fuse into one helium and release energy."],
	# Mercury game
	["Why is Mercury so hot by day and so cold at night?",
		["It has almost no atmosphere", "It spins very fast", "It is made of metal"],
		"Nothing traps or spreads the heat: about 430 °C by day, about -180 °C at night."],
	# Uranus game
	["Uranus spins on its side. How long does each pole get sunlight?",
		["About 42 years", "About 12 hours", "About 6 months"],
		"Tilted about 98 degrees, each pole faces the Sun for half of its 84-year orbit."],
	# Neptune game
	["How was Neptune first discovered in 1846?",
		["Maths predicted it from Uranus's wobble", "A space probe spotted it", "Someone saw it by accident"],
		"Le Verrier calculated where it must be, and Galle found it within one degree."],
]

const CORRECT_SOUND := "res://assets/audio/correct.ogg"
const WRONG_SOUND := "res://assets/audio/wrong.ogg"

var _index := 0
var _score := 0
var _answered := false
var _order: Array = []   # the answers in the order they appear on the buttons

var _title: Label3D
var _question: Label3D
var _feedback: Label3D
var _answer_buttons: Array[VRButton] = []
var _next_button: VRButton
var _sound: AudioStreamPlayer3D


func _ready() -> void:
	_build()
	_show_question()


func _build() -> void:
	# Background panel, same style as the mini games
	var bg := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.8, 0.6)
	bg.mesh = quad
	var bg_material := StandardMaterial3D.new()
	bg_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_material.albedo_color = Color(0.04, 0.05, 0.11, 0.88)
	bg_material.render_priority = -1
	bg.material_override = bg_material
	bg.position = Vector3(0, -0.01, -0.18)
	add_child(bg)

	_title = _label(Vector3(0, 0.23, -0.15), 36, 0.0005, Color(1.0, 0.88, 0.45))
	_question = _label(Vector3(0, 0.15, -0.15), 40, 0.0005)
	_feedback = _label(Vector3(0, -0.17, -0.15), 30, 0.00048)

	# Three answer buttons stacked vertically
	for i in 3:
		var button := _button("", Vector3(0, 0.05 - i * 0.07, -0.14), Vector2(0.55, 0.055))
		button.pressed.connect(_on_answer.bind(i))
		_answer_buttons.append(button)

	_next_button = _button("Next >", Vector3(0.24, -0.25, -0.14), Vector2(0.2, 0.05),
		Color(0.16, 0.52, 0.32, 0.95))
	_next_button.pressed.connect(_on_next)

	var close := _button("Close", Vector3(0.33, 0.24, -0.14), Vector2(0.11, 0.045),
		Color(0.55, 0.18, 0.22, 0.92))
	close.pressed.connect(func(): game_finished.emit(_score))

	_sound = AudioStreamPlayer3D.new()
	add_child(_sound)


func _show_question() -> void:
	_answered = false
	var q: Array = QUESTIONS[_index]
	_title.text = "Solar System Quiz  (%d / %d)" % [_index + 1, QUESTIONS.size()]
	_question.text = q[0]

	# Shuffle so the correct answer isn't always on the same button
	_order = (q[1] as Array).duplicate()
	_order.shuffle()
	for i in 3:
		_answer_buttons[i].set_text(_order[i])

	_feedback.modulate = Color.WHITE
	_feedback.text = "Point at an answer and pinch."
	_next_button.set_text("Next >")


func _on_answer(slot: int) -> void:
	if _answered or _index >= QUESTIONS.size():
		return
	_answered = true
	var q: Array = QUESTIONS[_index]
	var correct: String = q[1][0]

	if _order[slot] == correct:
		_score += 1
		_feedback.modulate = Color(0.45, 1.0, 0.55)
		_feedback.text = "Correct! " + q[2]
		_play(CORRECT_SOUND)
	else:
		_feedback.modulate = Color(1.0, 0.5, 0.45)
		_feedback.text = "Not quite - it's: " + correct + ". " + q[2]
		_play(WRONG_SOUND)

	if _index == QUESTIONS.size() - 1:
		_next_button.set_text("See score")


func _on_next() -> void:
	# After the results are shown, this button closes the quiz
	if _index >= QUESTIONS.size():
		game_finished.emit(_score)
		return
	if not _answered:
		_feedback.modulate = Color.WHITE
		_feedback.text = "Pick an answer first."
		return
	_index += 1
	if _index < QUESTIONS.size():
		_show_question()
	else:
		_show_results()


func _show_results() -> void:
	for button in _answer_buttons:
		button.queue_free()
	_answer_buttons.clear()

	_title.text = "Quiz complete!"
	_question.text = "You scored %d out of %d" % [_score, QUESTIONS.size()]
	var message := "Amazing - you're a solar system expert!"
	if _score < 5:
		message = "Try the planet games and have another go!"
	elif _score < 8:
		message = "Great job - you learned a lot!"
	_feedback.modulate = Color.WHITE
	_feedback.text = message
	_next_button.set_text("Done")


# Plays a sound only if the file exists
func _play(path: String) -> void:
	if ResourceLoader.exists(path):
		_sound.stream = load(path)
		_sound.play()


func _label(pos: Vector3, size: int, px: float, col := Color.WHITE) -> Label3D:
	var label := Label3D.new()
	label.position = pos
	label.font_size = size
	label.pixel_size = px
	label.outline_size = 8
	label.width = 1400
	label.modulate = col
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label


func _button(words: String, pos: Vector3, size: Vector2, col := Color(0.15, 0.35, 0.65, 0.92)) -> VRButton:
	var button := VRButton.new()
	button.position = pos
	add_child(button)
	button.setup(words, size, col)
	return button
