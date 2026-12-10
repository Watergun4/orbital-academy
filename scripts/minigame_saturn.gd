class_name MiniGameSaturn
extends Node3D

signal game_finished(score: int)

const TANK_POS := Vector3(-0.18, 0.02, -0.02)
const WATER_Y := 0.09
const BOTTOM_Y := -0.045

var _planet: Node3D
var _tween: Tween
var _title: Label3D
var _lesson: Label3D
var _selected := ""
var _floating := false
var _done := false


# Set scene and show question
func _ready() -> void:
	_build()
	_sync()


# Spin or bob the planet up and down
func _process(delta: float) -> void:
	if _planet == null:
		return

	_planet.rotate_y(delta * 0.5)
	if _floating:
		var bob := sin(Time.get_ticks_msec() * 0.004) * 0.006
		_planet.position.y = WATER_Y + bob


func _build() -> void:
	# Background panel
	var bg := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.88, 0.56)
	bg.mesh = q
	bg.material_override = _mat(Color(0.04, 0.05, 0.11, 0.88), true)
	bg.material_override.render_priority = -1
	bg.position = Vector3(0, -0.01, -0.18)
	add_child(bg)

	var light := OmniLight3D.new()
	light.position = Vector3(-0.18, 0.15, 0.28)
	light.omni_range = 2.5
	light.light_energy = 2.2
	add_child(light)

	# Blue water tank and waterline
	var tank := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.24, 0.18, 0.13)
	tank.mesh = box
	tank.material_override = _mat(Color(0.12, 0.52, 0.92, 0.32), true)
	tank.position = TANK_POS
	add_child(tank)

	var surface := MeshInstance3D.new()
	var top := BoxMesh.new()
	top.size = Vector3(0.242, 0.005, 0.132)
	surface.mesh = top
	surface.material_override = _mat(Color(0.38, 0.84, 1.0, 0.65), true)
	surface.position = Vector3(TANK_POS.x, WATER_Y, TANK_POS.z)
	add_child(surface)

	# Label and buttons
	_title = _label(Vector3(0.21, 0.14, -0.15), 38, 0.00055, 700)
	_lesson = _label(Vector3(0.21, -0.04, -0.15), 29, 0.00049, 760, Color(0.84, 0.90, 1.0))

	_btn("Earth", Vector3(-0.27, -0.16, -0.14), Vector2(0.082, 0.048), _drop.bind("earth", Color(0.2, 0.55, 0.95)))
	_btn("Mars", Vector3(-0.18, -0.16, -0.14), Vector2(0.082, 0.048), _drop.bind("mars", Color(0.88, 0.35, 0.22)))
	_btn("Saturn", Vector3(-0.09, -0.16, -0.14), Vector2(0.082, 0.048), _drop.bind("saturn", Color(0.92, 0.80, 0.52)))
	_btn("Close", Vector3(0.36, 0.22, -0.14), Vector2(0.11, 0.045), func(): game_finished.emit(1 if _done else 0), Color(0.55, 0.18, 0.22, 0.92))


# Make flat material
func _mat(col: Color, alpha := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	return m


# Make sphere shape
func _sphere(r: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	m.mesh = s
	m.material_override = mat
	return m


# Use planet model from main scene
func _body(body_name: String, r: float, fallback: Color) -> Node3D:
	for n in get_tree().get_nodes_in_group("selectable"):
		if "data" in n and n.data is Dictionary and String(n.data.get("name", "")).to_lower() == body_name:
			return Planet.make_sphere(r, n.data)
	return _sphere(r, _mat(fallback))


# Make text label
func _label(pos: Vector3, size: int, px: float, w: float, col := Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.position = pos
	l.font_size = size
	l.pixel_size = px
	l.outline_size = 7
	l.width = w
	l.modulate = col
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)
	return l


# Make clickable button
func _btn(txt: String, pos: Vector3, size: Vector2, cb: Callable, col := Color(0.15, 0.35, 0.65, 0.92)) -> void:
	var b := VRButton.new()
	b.position = pos
	add_child(b)
	b.setup(txt, size, col)
	b.pressed.connect(cb)


# Spawn planet and animate it sinking or floating
func _drop(planet_name: String, fallback: Color) -> void:
	if _tween != null:
		_tween.kill()
	if _planet != null:
		_planet.queue_free()

	_floating = false
	_selected = planet_name
	_planet = _body(planet_name, 0.036, fallback)
	_planet.position = Vector3(TANK_POS.x, 0.16, TANK_POS.z)
	add_child(_planet)

	_tween = create_tween()
	if planet_name == "saturn":
		_done = true
		_tween.tween_property(_planet, "position:y", WATER_Y - 0.025, 0.25).set_trans(Tween.TRANS_QUAD)
		_tween.tween_property(_planet, "position:y", WATER_Y, 0.22).set_trans(Tween.TRANS_BOUNCE)
		_tween.tween_callback(_start_floating)
	else:
		_tween.tween_property(_planet, "position:y", BOTTOM_Y, 0.45).set_trans(Tween.TRANS_QUAD)

	_sync()


# Bob the planet if it floats
func _start_floating() -> void:
	_floating = true


# Update title and explanation for planet
func _sync() -> void:
	if _selected == "":
		_title.text = "Which planet floats in water?"
		_lesson.text = "An object floats if its average density is less than water (1.0 g/cm³). Click a planet below the tank to test it."
	elif _selected == "earth":
		_title.text = "Earth Sinks (5.51 g/cm³)"
		_lesson.text = "Earth does not float because it has heavy iron and rock, making it over five times denser than water (1.0 g/cm³)."
	elif _selected == "mars":
		_title.text = "Mars Sinks (3.93 g/cm³)"
		_lesson.text = "Mars does not float because it has a dense iron rich core and rocky crust, making it nearly four times denser than water (1.0 g/cm³)."
	else:
		_title.text = "Saturn Floats (0.687 g/cm³)"
		_lesson.text = "Saturn is a gas giant made mostly of hydrogen and helium. Its average density is lower than water (1.0 g/cm³) allowing it to float."
