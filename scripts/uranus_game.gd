extends Node3D
## Uranus mini game: Sideways Planet
## 1. Guess how Uranus is tilted.
## 2. Tilt Uranus until it matches its real tilt (about 98 degrees - on its side!).
## 3. Watch one Uranus year (84 Earth years) and see its poles get decades of day and night.

signal game_finished(score: int)

const RADIUS := 0.09
const REAL_TILT := 98.0
const TILT_STEP := 10.0
const ORBIT_RADIUS := 0.25
const ORBIT_TIME := 10.0      # seconds to show one 84-year orbit

var score := 0
var stage := "guess"          # guess -> tilt -> tilt_done -> orbit -> done
var tilt := 0.0
var orbit_ready := false      # has Uranus already moved onto its orbit?

var text: Label3D
var info: Label3D
var uranus_root: Node3D       # moves Uranus around (used for the orbit)
var uranus_tilt: Node3D       # leans Uranus's axis
var uranus_body: MeshInstance3D
var earth_root: Node3D
var earth_body: MeshInstance3D
var sun_root: Node3D
var fill_light: OmniLight3D
var buttons: Array = []


func _ready() -> void:
	text = make_label("Most planets spin fairly upright as they go around the Sun.\nHow do you think Uranus is tilted?", Vector3(0, 0.3, 0))
	info = make_label("", Vector3(0, -0.19, 0))

	fill_light = OmniLight3D.new()
	fill_light.position = Vector3(0, 0.3, 0.5)
	fill_light.omni_range = 2.5
	fill_light.light_energy = 1.5
	add_child(fill_light)

	# Uranus: root (position) -> tilt holder (axis lean) -> spinning body + axis line
	uranus_root = Node3D.new()
	uranus_root.position = Vector3(0.1, 0, 0)
	add_child(uranus_root)
	uranus_tilt = Node3D.new()
	uranus_root.add_child(uranus_tilt)
	uranus_body = Planet.make_sphere(RADIUS, PlanetData.PLANETS[6])
	uranus_tilt.add_child(uranus_body)
	uranus_tilt.add_child(make_axis(RADIUS))
	name_label(uranus_root, "Uranus", Vector3(0, RADIUS + 0.05, 0))

	# A small Earth for comparison, tilted its real 23.4 degrees
	earth_root = Node3D.new()
	earth_root.position = Vector3(-0.25, 0, 0)
	add_child(earth_root)
	var earth_tilt := Node3D.new()
	earth_tilt.rotation_degrees.z = 23.4
	earth_root.add_child(earth_tilt)
	earth_body = Planet.make_sphere(0.04, PlanetData.PLANETS[2])
	earth_tilt.add_child(earth_body)
	earth_tilt.add_child(make_axis(0.04))
	name_label(earth_root, "Earth: tilted 23°", Vector3(0, 0.1, 0))

	var choices := ["Upright", "A little, like Earth", "On its side"]
	for i in choices.size():
		add_button(choices[i], Vector3(-0.28 + i * 0.28, -0.28, 0.02), on_guess.bind(choices[i]), Vector2(0.26, 0.055))


func _process(delta: float) -> void:
	uranus_body.rotate_y(1.5 * delta)   # spins around its own (tilted) axis
	earth_body.rotate_y(1.5 * delta)


func on_guess(choice: String) -> void:
	if stage != "guess":
		return
	if choice == "On its side":
		score = 1
	clear_buttons()
	stage = "tilt"
	text.text = "You guessed: " + choice + "\nNow tilt Uranus until it matches its real tilt.\nThe red marker shows its north pole."
	info.text = "Tilt: 0°"
	add_button("< Tilt left", Vector3(-0.14, -0.28, 0.02), change_tilt.bind(TILT_STEP), Vector2(0.25, 0.055))
	add_button("Tilt right >", Vector3(0.14, -0.28, 0.02), change_tilt.bind(-TILT_STEP), Vector2(0.25, 0.055))


func change_tilt(amount: float) -> void:
	if stage != "tilt":
		return
	tilt = clampf(tilt + amount, -180.0, 180.0)
	var tween := create_tween()
	tween.tween_property(uranus_tilt, "rotation_degrees:z", tilt, 0.2).set_trans(Tween.TRANS_SINE)
	info.text = "Tilt: %d°" % int(absf(tilt))
	if absf(tilt) >= 88.0 and absf(tilt) <= 110.0:
		tilt_correct()


func tilt_correct() -> void:
	stage = "tilt_done"
	clear_buttons()
	tilt = REAL_TILT * signf(tilt)   # snap to the real value
	var tween := create_tween()
	tween.tween_property(uranus_tilt, "rotation_degrees:z", tilt, 0.3).set_trans(Tween.TRANS_BACK)
	info.text = "Tilt: 98° - on its side!"
	text.text = "That's it! Uranus is tilted about 98 degrees, so it spins on its side.\nScientists think a giant collision knocked it over long ago.\nSo what does that do to its seasons?"
	add_button("Watch a year", Vector3(0, -0.28, 0.02), start_orbit, Vector2(0.26, 0.055))


func start_orbit() -> void:
	clear_buttons()
	stage = "orbit"
	text.text = "Watch Uranus go around the Sun once.\nIts axis keeps pointing the same way in space the whole time."

	if not orbit_ready:
		orbit_ready = true
		earth_root.hide()
		fill_light.light_energy = 0.3   # dim, so the Sun's light shows day and night

		# A small Sun in the middle, lighting Uranus
		sun_root = Node3D.new()
		add_child(sun_root)
		sun_root.add_child(Planet.make_sphere(0.04, PlanetData.SUN))
		var sun_light := OmniLight3D.new()
		sun_light.omni_range = 2.0
		sun_light.light_energy = 2.5
		sun_root.add_child(sun_light)

	# Shrink Uranus onto its orbit, then go round once
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(uranus_root, "scale", Vector3.ONE * 0.55, 0.6)
	tween.tween_property(uranus_root, "position", Vector3(ORBIT_RADIUS, 0, 0), 0.6)
	tween.chain().tween_method(set_orbit, 0.0, TAU, ORBIT_TIME)
	tween.chain().tween_callback(orbit_done)


# Places Uranus at an angle around the Sun and updates the year and season readout
func set_orbit(angle: float) -> void:
	uranus_root.position = Vector3(cos(angle) * ORBIT_RADIUS, 0, sin(angle) * ORBIT_RADIUS)
	var year := int(angle / TAU * 84.0)

	# Compare where the north pole points with the direction to the Sun
	var axis := uranus_tilt.global_basis.y.normalized()
	var to_sun := (sun_root.global_position - uranus_root.global_position).normalized()
	var facing := axis.dot(to_sun)   # 1 = pole points at the Sun, -1 = pole points away

	var season := "Equinox: day and night all over the planet"
	if facing > 0.7:
		season = "North pole in sunlight - the Sun never sets there for years"
	elif facing < -0.7:
		season = "North pole in darkness - a night that lasts for years"
	info.text = "Year %d of 84\n%s" % [year, season]


func orbit_done() -> void:
	stage = "done"
	text.text = "One Uranus year takes 84 Earth years.\nBecause it spins on its side, each pole gets about 42 years of sunlight,\nthen about 42 years of darkness. Each season lasts around 21 years!"
	add_button("Watch again", Vector3(-0.14, -0.28, 0.02), start_orbit, Vector2(0.25, 0.055))
	add_button("Done", Vector3(0.14, -0.28, 0.02), func(): game_finished.emit(score), Vector2(0.25, 0.055))


# Helpers

# A thin line through the planet with a red ball on its north pole
func make_axis(radius: float) -> Node3D:
	var axis := Node3D.new()

	var line_mesh := CylinderMesh.new()
	line_mesh.top_radius = 0.002
	line_mesh.bottom_radius = 0.002
	line_mesh.height = radius * 2.8
	var line := MeshInstance3D.new()
	line.mesh = line_mesh
	line.material_override = unshaded(Color(1, 1, 1))
	axis.add_child(line)

	var pole_mesh := SphereMesh.new()
	pole_mesh.radius = 0.008
	pole_mesh.height = 0.016
	var pole := MeshInstance3D.new()
	pole.mesh = pole_mesh
	pole.material_override = unshaded(Color(1, 0.25, 0.25))
	pole.position = Vector3(0, radius * 1.4, 0)
	axis.add_child(pole)
	return axis


func unshaded(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
