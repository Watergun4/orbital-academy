extends Node3D
## test scene for testing interactions without a VR headset.

var _cam: Camera3D
var _hovered: Node = null


func _ready() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 30, 0)
	add_child(light)

	_cam = Camera3D.new()
	add_child(_cam)
	_cam.global_position = Vector3(0.15, 1.35, 0.25)
	_cam.look_at(Vector3(0.15, 1.15, -0.75), Vector3.UP)
	_cam.make_current()


func _physics_process(_delta: float) -> void:
	if _cam == null:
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


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if is_instance_valid(_hovered) and _hovered.has_method("on_selected"):
			_hovered.on_selected()
