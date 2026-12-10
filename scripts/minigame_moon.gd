class_name MiniGameMoon
extends Node3D

signal game_finished(score: int)

const LAYER := 2
const CHALLENGES := [
	["Full Moon", "Move the Sun in front of the Moon", [0]],
	["Half Moon", "Light up half of the Moon's face from the side.", [2, 6]],
	["Crescent Moon", "Move the Sun behind the Moon until a crescent is lit.", [3, 5]],
]

var _sun_light: OmniLight3D
var _sun_orb: Node3D
var _title: Label3D
var _status: Label3D
var _check_btn: VRButton
var _step := 2
var _round := 0
var _done := false
var _tween: Tween
var _masks := {}

# Separates moon layer so outside lights don't affect shadows
func _ready() -> void:
	for l in get_tree().root.find_children("*", "Light3D", true, false):
		if not is_ancestor_of(l):
			_masks[l] = l.light_cull_mask
			l.set_layer_mask_value(LAYER, false)
	_build()
	_move_sun(false)
	_set_round(0)

# Reset main scene lights when closing
func _exit_tree() -> void:
	for l in _masks:
		if is_instance_valid(l):
			l.light_cull_mask = _masks[l]


func _build() -> void:
	# Background panel
	var bg := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.68, 0.58)
	bg.mesh = q
	bg.material_override = _mat(Color(0.04, 0.05, 0.11, 0.85), true)
	bg.material_override.render_priority = -1
	bg.position = Vector3(0, -0.02, -0.18)
	add_child(bg)

	# Moon on layer 2
	var moon := _body("moon", 0.11, Color(0.85, 0.85, 0.88))
	moon.position = Vector3(0, 0.04, 0)
	moon.rotation_degrees.y = 180.0
	for m in [moon] + moon.find_children("*", "VisualInstance3D", true, false):
		if m is VisualInstance3D:
			m.layers = 1 << (LAYER - 1)
	add_child(moon)

	# Orbiting sun and directional lighting
	_sun_orb = _body("sun", 0.032, Color(1.0, 0.85, 0.25))
	add_child(_sun_orb)

	_sun_light = _light(Color(1.0, 0.97, 0.9), 2.8)
	_light(Color(0.55, 0.65, 0.9), 0.08).position = Vector3(0, 0.2, 1.0)

	# Labels and buttons
	_title = _label(Vector3(0, 0.22, -0.15), 42, 0.00065)
	_status = _label(Vector3(0, -0.11, -0.15), 34, 0.00055)
	_btn("< Move Sun", Vector3(-0.13, -0.18, -0.14), Vector2(0.22, 0.052), func(): _step_by(1))
	_btn("Move Sun >", Vector3(0.13, -0.18, -0.14), Vector2(0.22, 0.052), func(): _step_by(-1))
	_check_btn = _btn("Check Phase", Vector3(0, -0.25, -0.14), Vector2(0.26, 0.055), _check, Color(0.16, 0.52, 0.32, 0.95))
	_btn("Close", Vector3(0.26, 0.23, -0.14), Vector2(0.11, 0.045), func(): game_finished.emit(_round), Color(0.55, 0.18, 0.22, 0.92))

# Make flat material
func _mat(col: Color, alpha := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	return m

# Make light that shines on moon
func _light(col: Color, energy: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = 4.0
	l.light_cull_mask = 1 << (LAYER - 1)
	add_child(l)
	return l

# Use planet model from main scene
func _body(body_name: String, r: float, fallback: Color) -> Node3D:
	for n in get_tree().get_nodes_in_group("selectable"):
		if "data" in n and n.data is Dictionary and String(n.data.get("name", "")).to_lower() == body_name:
			return Planet.make_sphere(r, n.data)
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	m.mesh = s
	m.material_override = _mat(fallback)
	return m

# Make text label
func _label(pos: Vector3, size: int, px: float) -> Label3D:
	var l := Label3D.new()
	l.position = pos
	l.font_size = size
	l.pixel_size = px
	l.outline_size = 8
	l.width = 920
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

# Update title and instruction for round
func _set_round(idx: int) -> void:
	_round = idx
	_title.text = "Moon Phases (%d/%d): Make a %s" % [_round + 1, CHALLENGES.size(), CHALLENGES[_round][0]]
	_status.text = CHALLENGES[_round][1]

# Move sun one step around the orbit
func _step_by(dir: int) -> void:
	if not _done:
		_step = (_step + dir + 8) % 8
		_move_sun(true)

# Calculate sun position and move it there
func _move_sun(anim: bool) -> void:
	var a := _step * TAU / 8.0
	var lp := Vector3(sin(a) * 0.85, 0.06, cos(a) * 0.85)
	var op := Vector3(sin(a) * 0.34, -0.055, cos(a) * 0.34)
	if _tween:
		_tween.kill()
	if anim:
		_tween = create_tween().set_parallel(true)
		_tween.tween_property(_sun_light, "position", lp, 0.22).set_trans(Tween.TRANS_SINE)
		_tween.tween_property(_sun_orb, "position", op, 0.22).set_trans(Tween.TRANS_SINE)
	else:
		_sun_light.position = lp
		_sun_orb.position = op

# Check if sun is in right position for current phase
func _check() -> void:
	if _done:
		game_finished.emit(CHALLENGES.size())
		return
	if _step in CHALLENGES[_round][2]:
		if _round + 1 < CHALLENGES.size():
			_set_round(_round + 1)
			_status.text = "Correct. Next: " + CHALLENGES[_round][1]
		else:
			_done = true
			_title.text = "All Moon Phases Complete"
			_status.text = "Phases happen because we see different amounts of the sunlit Moon."
			_check_btn.set_text("Finish Game")
	else:
		_status.text = "Incorrect - " + CHALLENGES[_round][1]
