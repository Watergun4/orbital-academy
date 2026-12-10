class_name MiniGameSun
extends Node3D

signal game_finished(score: int)

const TARGET := 15
const SUN_POS := Vector3(-0.18, 0.03, 0.0)

var _sun: Node3D
var _glow: MeshInstance3D
var _light: OmniLight3D
var _atoms: Array[VRButton] = []
var _atom_fused: Array[bool] = [false, false, false, false]
var _title: Label3D
var _lesson: Label3D
var _status: Label3D
var _action_btn: VRButton
var _temp := 3
var _fused := 0
var _angle := 0.0
var _done := false

# Set scene and show instruction
func _ready() -> void:
	_build()
	_sync(false)

# Spin and pulse the sun, move H atoms in circle
func _process(delta: float) -> void:
	_sun.rotate_y(delta * 0.45)

	var t := float(_temp) / TARGET
	_angle += delta * lerpf(0.75, 1.85, t)
	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.006) * 0.03
	_glow.scale = Vector3.ONE * lerpf(0.95, 1.35, t) * pulse

	for i in 4:
		if not _atom_fused[i]:
			var a := _angle + i * TAU / 4.0
			_atoms[i].position = SUN_POS + Vector3(cos(a) * 0.145, sin(a * 2.0) * 0.03, sin(a) * 0.075)


func _build() -> void:
	# Background panel, sun model and glow, light
	var bg := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.88, 0.56)
	bg.mesh = q
	bg.material_override = _mat(Color(0.04, 0.05, 0.11, 0.88), true)
	bg.material_override.render_priority = -1
	bg.position = Vector3(0, -0.01, -0.18)
	add_child(bg)

	_sun = _body("sun", 0.068, Color(1.0, 0.72, 0.18))
	_sun.position = SUN_POS
	add_child(_sun)

	_glow = _sphere(0.082, _mat(Color(1.0, 0.55, 0.12, 0.25), true, true))
	_glow.position = SUN_POS
	add_child(_glow)

	_light = OmniLight3D.new()
	_light.position = SUN_POS + Vector3(0, 0, 0.28)
	_light.omni_range = 2.5
	add_child(_light)

	# Make clickable hydrogen atoms
	for i in 4:
		var atom := _btn("H", SUN_POS, Vector2(0.06, 0.06), _hit_atom.bind(i), Color(0, 0, 0, 0))
		for c in atom.get_children():
			if c is MeshInstance3D:
				c.hide()
			elif c is Label3D:
				c.position.z = 0.024
		atom.add_child(_sphere(0.02, _mat(Color(0.28, 0.82, 1.0))))
		_atoms.append(atom)

	# Labels and buttons
	_title = _label(Vector3(0.21, 0.15, -0.15), 38, 0.00055, 700)
	_lesson = _label(Vector3(0.21, 0.02, -0.15), 29, 0.00049, 760, Color(0.84, 0.90, 1.0))
	_status = _label(Vector3(0.21, -0.11, -0.15), 30, 0.00051, 740, Color(1.0, 0.88, 0.45))

	_btn("Heat Core (+4M °C)", Vector3(-0.18, -0.20, -0.14), Vector2(0.25, 0.052), _heat)
	_action_btn = _btn("Reset Core", Vector3(0.21, -0.20, -0.14), Vector2(0.24, 0.052), _action, Color(0.25, 0.28, 0.38, 0.92))
	_btn("Close", Vector3(0.36, 0.22, -0.14), Vector2(0.11, 0.045), func(): game_finished.emit(1 if _done else 0), Color(0.55, 0.18, 0.22, 0.92))

# Make flat material
func _mat(col: Color, alpha := false, add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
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
func _btn(txt: String, pos: Vector3, size: Vector2, cb: Callable, col := Color(0.15, 0.35, 0.65, 0.92)) -> VRButton:
	var b := VRButton.new()
	b.position = pos
	add_child(b)
	b.setup(txt, size, col)
	b.pressed.connect(cb)
	return b

# Raise core temperature
func _heat() -> void:
	if not _done:
		_temp = mini(_temp + 4, TARGET)
		_sync(true)

# Pull H atoms into the sun
func _hit_atom(idx: int) -> void:
	if _done or _atom_fused[idx]:
		return
	if _temp < TARGET:
		_status.text = "Too cool (%dM °C). Heat core to 15M °C first" % _temp
		return

	_atom_fused[idx] = true
	_fused += 1

	var atom := _atoms[idx]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(atom, "position", SUN_POS, 0.22).set_trans(Tween.TRANS_BACK)
	tw.tween_property(atom, "scale", Vector3.ZERO, 0.22)
	tw.chain().tween_callback(atom.hide)

	var bmat := _mat(Color(1.0, 0.9, 0.45, 0.85), true, true)
	var burst := _sphere(0.072, bmat)
	burst.position = SUN_POS
	add_child(burst)

	var btw := create_tween().set_parallel(true)
	btw.tween_property(burst, "scale", Vector3.ONE * 2.3, 0.38)
	btw.tween_property(bmat, "albedo_color:a", 0.0, 0.38)
	btw.chain().tween_callback(burst.queue_free)

	if _fused == 4:
		_done = true
	_sync(true)

# Update sun brightness and glow
func _sync(pulse: bool) -> void:
	var t := float(_temp) / TARGET
	var gmat := _glow.material_override as StandardMaterial3D
	gmat.albedo_color = Color(1.0, lerpf(0.45, 0.92, t), lerpf(0.1, 0.55, t), 0.65 if _done else lerpf(0.18, 0.52, t))
	_light.light_color = Color(1.0, lerpf(0.65, 0.95, t), lerpf(0.25, 0.7, t))
	_light.light_energy = 4.5 if _done else lerpf(0.8, 3.2, t)

	if pulse:
		var tw := create_tween()
		tw.tween_property(_sun, "scale", Vector3.ONE * 1.15, 0.1)
		tw.tween_property(_sun, "scale", Vector3.ONE * lerpf(0.88, 1.06, t), 0.18)

	# Instructions
	if _done:
		_title.text = "Fusion Complete: 4 H -> 1 He"
		_lesson.text = "Four Hydrogen nuclei fused into one Helium nucleus. The leftover mass is turned into energy which gives us the heat and light."
		_status.text = "Reaction stable. Press Finish Game to return."
		_action_btn.set_text("Finish Game")
	elif _temp >= TARGET:
		_title.text = "Core Ignited (%d / 4 H Fused)" % _fused
		_lesson.text = "At 15M °C, Hydrogen becomes superheated plasma. Protons now slam together in a chain reaction to build Helium."
		_status.text = "Step 2: Aim and click the orbiting H atoms"
	else:
		_title.text = "Nuclear Fusion (%dM / %dM °C)" % [_temp, TARGET]
		_lesson.text = "Hydrogen protons carry positive charges and push apart. Gravity and 15M °C heat force them to move fast enough to collide and fuse."
		_status.text = "Step 1: Click Heat Core until it reaches 15M °C."

# Close game if finished, else reset back to start
func _action() -> void:
	if _done:
		game_finished.emit(1)
		return

	_temp = 3
	_fused = 0
	_sun.scale = Vector3.ONE * 0.88
	for i in 4:
		_atom_fused[i] = false
		_atoms[i].scale = Vector3.ONE
		_atoms[i].show()
	_sync(false)
