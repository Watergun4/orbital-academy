extends Node3D
## Mercury mini game: Hot and Cold
## Mercury has almost no atmosphere, so its sunlit side bakes and its night side freezes.
## 1. Press Start. Mercury turns, carrying your rover towards the freezing night side.
## 2. Move the rover towards or away from the Sun to stay in the narrow twilight zone.
## 3. Survive 20 seconds to win.

signal game_finished(score: int)

const RADIUS := 0.12
const SUN_POS := Vector3(-0.55, 0, 0)   # the Sun is on the left
const SPIN_SPEED := 0.12                # radians per second (sped up a lot for the game)
const STEP := 0.2618                    # one button press moves the rover 15 degrees
const SAFE_MIN := -50.0                 # the rover survives between these temperatures (°C)
const SAFE_MAX := 110.0
const WIN_TIME := 20.0                  # seconds to survive
const DANGER_LIMIT := 2.0               # seconds the rover can be outside the safe zone

var score := 0
var state := "intro"        # intro -> playing -> won / lost
var survived := 0.0
var danger := 0.0           # how long the rover has been too hot or too cold
var rover_angle := PI / 2.0 # rover's position around Mercury: 0 = facing the Sun, PI/2 = twilight

var text: Label3D
var temp_label: Label3D
var timer_label: Label3D
var pivot: Node3D           # spins Mercury (and everything on it)
var arm: Node3D             # turns to move the rover around Mercury
var buttons: Array = []     # the buttons currently on screen


func _ready() -> void:
	text = make_label("Mercury is closest to the Sun, but it has almost no atmosphere.\nYour rover is parked in the twilight zone between day and night.\nPress Start, then keep it there as Mercury turns!", Vector3(0, 0.3, 0))

	# The Sun on the left, lighting one side of Mercury
	var sun := Planet.make_sphere(0.06, PlanetData.SUN)
	sun.position = SUN_POS
	add_child(sun)
	var light := OmniLight3D.new()
	light.position = SUN_POS
	light.omni_range = 2.0
	light.light_energy = 3.0
	add_child(light)

	# Mercury on a pivot, so spinning the pivot spins Mercury and the rover together
	pivot = Node3D.new()
	add_child(pivot)
	pivot.add_child(Planet.make_sphere(RADIUS, PlanetData.PLANETS[0]))

	# The rover sits at the end of an arm; turning the arm moves it around Mercury
	arm = Node3D.new()
	arm.rotation.y = rover_angle
	pivot.add_child(arm)
	arm.add_child(make_rover())

	temp_label = make_label("", Vector3(0, -0.17, 0))
	timer_label = make_label("", Vector3(0, -0.21, 0))
	update_temperature()

	add_button("Start", Vector3(0, -0.28, 0.02), start_game)


func _process(delta: float) -> void:
	if state != "playing":
		return
	pivot.rotate_y(SPIN_SPEED * delta)   # Mercury turns, carrying the rover with it

	var temp := update_temperature()
	if temp < SAFE_MIN or temp > SAFE_MAX:
		danger += delta
	else:
		danger = 0.0
	if danger > DANGER_LIMIT:
		lose(temp > SAFE_MAX)
		return

	survived += delta
	timer_label.text = "Survived: %d / %d s" % [int(survived), int(WIN_TIME)]
	if survived >= WIN_TIME:
		win()


func start_game() -> void:
	clear_buttons()
	state = "playing"
	survived = 0.0
	danger = 0.0
	rover_angle = PI / 2.0
	pivot.rotation.y = 0.0
	arm.rotation.y = rover_angle
	text.text = "Keep your rover in the twilight zone between day and night!\nMercury is turning - use the buttons to move the rover."
	add_button("< Toward Sun", Vector3(-0.14, -0.28, 0.02), move_rover.bind(-1), Vector2(0.25, 0.055))
	add_button("Away from Sun >", Vector3(0.14, -0.28, 0.02), move_rover.bind(1), Vector2(0.25, 0.055))


# Moves the rover 15 degrees towards (-1) or away from (+1) the Sun, with a smooth tween
func move_rover(direction: int) -> void:
	if state != "playing":
		return
	rover_angle += direction * STEP
	var tween := create_tween()
	tween.tween_property(arm, "rotation:y", rover_angle, 0.2).set_trans(Tween.TRANS_SINE)


# Works out the rover's temperature from its angle to the Sun, and updates the readout
func update_temperature() -> float:
	var angle := arm.rotation.y + pivot.rotation.y   # rover's angle in the world: 0 = facing the Sun
	var sunlight := cos(angle)                        # 1 = Sun overhead, 0 = sunset, -1 = midnight
	var temp := sunlight * 430.0 if sunlight > 0.0 else sunlight * 180.0

	temp_label.text = "Rover temperature: %d °C" % int(temp)
	if temp > SAFE_MAX:
		temp_label.modulate = Color(1.0, 0.4, 0.3)    # red = too hot
	elif temp < SAFE_MIN:
		temp_label.modulate = Color(0.5, 0.8, 1.0)    # blue = too cold
	else:
		temp_label.modulate = Color(0.5, 1.0, 0.6)    # green = safe
	return temp


func win() -> void:
	state = "won"
	score = 1
	clear_buttons()
	text.text = "You survived! Your rover stayed in the twilight zone.\nMercury has almost no atmosphere, so heat isn't trapped or spread around.\nThe day side reaches about 430 °C and the night side drops to about -180 °C.\n(We sped Mercury up - a real day there lasts 176 Earth days!)"
	add_button("Done", Vector3(0, -0.28, 0.02), func(): game_finished.emit(score))


func lose(too_hot: bool) -> void:
	state = "lost"
	clear_buttons()
	if too_hot:
		text.text = "Your rover overheated!\nOn Mercury's day side it reaches about 430 °C - hot enough to melt lead."
	else:
		text.text = "Your rover froze!\nWith no atmosphere to hold heat, Mercury's night side drops to about -180 °C."
	add_button("Try again", Vector3(-0.13, -0.28, 0.02), start_game)
	add_button("Done", Vector3(0.13, -0.28, 0.02), func(): game_finished.emit(score))


# Helpers

func make_rover() -> Node3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.02, 0.012, 0.016)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # always visible, even on the night side
	material.albedo_color = Color(0.3, 1.0, 0.4)
	var rover := MeshInstance3D.new()
	rover.mesh = mesh
	rover.material_override = material
	rover.position = Vector3(-(RADIUS + 0.008), 0, 0)   # just above Mercury's surface

	var label := Label3D.new()
	label.text = "Rover"
	label.pixel_size = 0.0004
	label.font_size = 40
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 0.025, 0)
	rover.add_child(label)
	return rover


func add_button(words: String, pos: Vector3, action: Callable, size := Vector2(0.22, 0.055)) -> void:
	var button := VRButton.new()
	button.position = pos
	add_child(button)
	button.setup(words, size)
	button.pressed.connect(action)
	buttons.append(button)


func clear_buttons() -> void:
	for button in buttons:
		button.queue_free()
	buttons.clear()


func make_label(words: String, pos: Vector3) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.position = pos
	label.pixel_size = 0.0005
	label.font_size = 40
	label.outline_size = 10
	add_child(label)
	return label
