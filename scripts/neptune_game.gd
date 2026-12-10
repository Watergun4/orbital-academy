extends Node3D
## Neptune mini game: The Hidden Planet
## 1. Watch Uranus orbit the Sun. A hidden planet pulls it off its expected path.
## 2. Look at Uranus's trail: where does it bulge away from the white circle?
## 3. Pinch the "?" where you think the hidden planet is. It's Neptune - found by maths in 1846!

signal game_finished(score: int)

const URANUS_ORBIT := 0.14
const NEPTUNE_ORBIT := 0.24
const URANUS_SPEED := 0.75     # radians per second
const NEPTUNE_SPEED := 0.08    # Neptune moves much slower (it's further out)
const PULL := 0.0003           # how strongly Neptune pulls Uranus (exaggerated so you can see it)
const WATCH_TIME := 9.0        # seconds of watching before guessing
const TRAIL_EVERY := 0.08      # seconds between trail dots
const TRAIL_MAX := 120         # oldest dots are removed after this many

var score := 0
var stage := "intro"           # intro -> watching -> guessing -> done
var first_try := true
var watch_timer := 0.0
var trail_timer := 0.0
var uranus_angle := 0.0
var neptune_angle := 0.0

var text: Label3D
var info: Label3D
var uranus: Node3D
var neptune: Node3D
var trail: Array[MeshInstance3D] = []
var dot_mesh: SphereMesh
var dot_material: StandardMaterial3D
var buttons: Array = []


func _ready() -> void:
	text = make_label("In 1846, astronomers noticed Uranus wasn't moving where maths said it should.\nSomething unseen was pulling on it.\nWatch Uranus and see if you can find the hidden planet!", Vector3(0, 0.34, 0))
	info = make_label("", Vector3(0, -0.29, 0))

	# The Sun in the middle, with its light, plus a soft front light
	add_child(Planet.make_sphere(0.045, PlanetData.SUN))
	var sun_light := OmniLight3D.new()
	sun_light.omni_range = 1.5
	sun_light.light_energy = 2.0
	add_child(sun_light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 0, 0.5)
	fill.omni_range = 1.5
	fill.light_energy = 0.6
	add_child(fill)

	# The white circle: where maths says Uranus should be (a thin torus turned to face us)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = URANUS_ORBIT - 0.0015
	ring_mesh.outer_radius = URANUS_ORBIT + 0.0015
	ring_mesh.rings = 96
	ring_mesh.ring_segments = 4
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.material_override = unshaded(Color(1, 1, 1, 0.5))
	ring.rotation_degrees.x = 90
	add_child(ring)

	uranus = Planet.make_sphere(0.025, PlanetData.PLANETS[6])
	add_child(uranus)
	name_label(uranus, "Uranus", Vector3(0, 0.045, 0))

	# Neptune exists from the start but is invisible until it's found
	neptune = Node3D.new()
	neptune.add_child(Planet.make_sphere(0.03, PlanetData.PLANETS[7]))
	name_label(neptune, "Neptune", Vector3(0, 0.05, 0))
	neptune.visible = false
	add_child(neptune)

	# Trail dots share one mesh and one material
	dot_mesh = SphereMesh.new()
	dot_mesh.radius = 0.004
	dot_mesh.height = 0.008
	dot_material = unshaded(Color(0.4, 0.9, 1.0))

	reset_orbits()
	add_button("Start watching", Vector3(0, -0.35, 0.02), start_watching, Vector2(0.26, 0.055))


func _process(delta: float) -> void:
	if stage != "watching":
		return
	uranus_angle += URANUS_SPEED * delta
	neptune_angle += NEPTUNE_SPEED * delta
	place_bodies()

	trail_timer += delta
	if trail_timer >= TRAIL_EVERY:
		trail_timer = 0.0
		add_trail_dot()

	watch_timer += delta
	info.text = "Watching... %d" % int(ceil(WATCH_TIME - watch_timer))
	if watch_timer >= WATCH_TIME:
		start_guessing()


# Neptune starts somewhere random each time, with Uranus on the opposite side
func reset_orbits() -> void:
	neptune_angle = randf_range(0.0, TAU)
	uranus_angle = neptune_angle + PI
	place_bodies()


# Puts Neptune on its orbit, and Uranus on its orbit pulled towards Neptune
func place_bodies() -> void:
	neptune.position = Vector3(cos(neptune_angle), sin(neptune_angle), 0) * NEPTUNE_ORBIT
	var expected := Vector3(cos(uranus_angle), sin(uranus_angle), 0) * URANUS_ORBIT
	# Gravity gets weaker with distance squared, so the pull is strongest when they're close
	var to_neptune := neptune.position - expected
	var distance := maxf(to_neptune.length(), 0.05)
	uranus.position = expected + to_neptune.normalized() * PULL / (distance * distance)


func add_trail_dot() -> void:
	var dot := MeshInstance3D.new()
	dot.mesh = dot_mesh
	dot.material_override = dot_material
	dot.position = uranus.position
	add_child(dot)
	trail.append(dot)
	if trail.size() > TRAIL_MAX:
		trail.pop_front().queue_free()


func start_watching() -> void:
	clear_buttons()
	stage = "watching"
	watch_timer = 0.0
	text.text = "Watch Uranus's trail.\nThe white circle shows where maths says Uranus should be."


func start_guessing() -> void:
	stage = "guessing"
	info.text = ""
	text.text = "Where does Uranus's trail bulge away from the white circle?\nThe hidden planet is pulling it that way.\nPinch the ? where you think the hidden planet is."
	# Four "?" markers around the outer orbit. The first one is where Neptune really is.
	for k in 4:
		var a := neptune_angle + k * PI / 2.0
		var pos := Vector3(cos(a) * NEPTUNE_ORBIT, sin(a) * NEPTUNE_ORBIT, 0.02)
		var marker := add_button("?", pos, Callable(), Vector2(0.05, 0.05))
		marker.pressed.connect(on_pick.bind(k == 0, marker))


func on_pick(correct: bool, marker: VRButton) -> void:
	if stage != "guessing":
		return
	if not correct:
		first_try = false
		buttons.erase(marker)
		marker.queue_free()
		text.text = "Not there! Look where Uranus's trail bulges out past the white circle.\nThe hidden planet pulls Uranus towards it. Try another ?"
		return

	stage = "done"
	if first_try:
		score = 1
	clear_buttons()

	# Reveal Neptune with a pop
	neptune.visible = true
	neptune.scale = Vector3.ONE * 0.01
	var tween := create_tween()
	tween.tween_property(neptune, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var start := "Found it first try! " if first_try else "Found it! "
	text.text = start + "It's Neptune.\nIn 1846, Urbain Le Verrier used Uranus's wobble to work out where an unseen planet must be.\nJohann Galle pointed a telescope there and found Neptune within one degree of the prediction.\nIt was the first planet found by maths before anyone saw it!"
	info.text = "(The pull is exaggerated here so you can see it.)"
	add_button("Watch again", Vector3(-0.14, -0.35, 0.02), restart, Vector2(0.25, 0.055))
	add_button("Done", Vector3(0.14, -0.35, 0.02), func(): game_finished.emit(score), Vector2(0.25, 0.055))


func restart() -> void:
	clear_buttons()
	for dot in trail:
		dot.queue_free()
	trail.clear()
	neptune.visible = false
	first_try = true
	reset_orbits()
	start_watching()


# Helpers

func unshaded(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	return material


func name_label(parent: Node3D, words: String, pos: Vector3) -> void:
	var label := Label3D.new()
	label.text = words
	label.position = pos
	label.pixel_size = 0.0004
	label.font_size = 40
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)


func add_button(words: String, pos: Vector3, action: Callable, size := Vector2(0.22, 0.055)) -> VRButton:
	var button := VRButton.new()
	button.position = pos
	add_child(button)
	button.setup(words, size)
	if action.is_valid():
		button.pressed.connect(action)
	buttons.append(button)
	return button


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
