extends Node3D
## Test scene for testing interactions without a VR headset.

const MOVE_SPEED := 1.5
const LOOK_SENSITIVITY := 0.003

var _cam: Camera3D
var _hovered: Node = null
var _looking := false
var _yaw := 0.0
var _pitch := 0.0

# Add light and set up desktop camera
func _ready() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 30, 0)
	add_child(light)

	_cam = Camera3D.new()
	add_child(_cam)
	_cam.global_position = Vector3(0.15, 1.35, 0.25)
	_cam.look_at(Vector3(0.15, 1.15, -0.75), Vector3.UP)
	_cam.make_current()

	_yaw = _cam.rotation.y
	_pitch = _cam.rotation.x

# Move camera with WASD
func _process(delta: float) -> void:
	if _cam == null:
		return

	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W):
		input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_dir.y += 1.0
	if Input.is_key_pressed(KEY_A):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_dir.x += 1.0

	if input_dir != Vector2.ZERO:
		var basis := _cam.global_transform.basis
		var move := (basis.x * input_dir.x + basis.z * input_dir.y).normalized()
		_cam.global_position += move * MOVE_SPEED * delta

# Shoot a ray from the mouse cursor to highlight
func _physics_process(_delta: float) -> void:
	if _cam == null or _looking:
		return

	var mouse_pos := get_viewport().get_mouse_position()
	var from := _cam.project_ray_origin(mouse_pos)
	var to := from + _cam.project_ray_normal(mouse_pos) * 5.0

	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	var hit: Node = result.collider if (result and result.collider.is_in_group("selectable")) else null

	if hit != _hovered:
		if is_instance_valid(_hovered) and _hovered.has_method("set_hovered"):
			_hovered.set_hovered(false)
		_hovered = hit
		if _hovered and _hovered.has_method("set_hovered"):
			_hovered.set_hovered(true)

# Left click to select, hold right click to look around
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_looking = event.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _looking else Input.MOUSE_MODE_VISIBLE
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _looking:
			if is_instance_valid(_hovered) and _hovered.has_method("on_selected"):
				_hovered.on_selected()

	elif event is InputEventMouseMotion and _looking and _cam != null:
		_yaw -= event.relative.x * LOOK_SENSITIVITY
		_pitch = clamp(_pitch - event.relative.y * LOOK_SENSITIVITY, -1.4, 1.4)
		_cam.rotation = Vector3(_pitch, _yaw, 0.0)
