extends Node3D
## Laser pointer that works with hand tracking (pinch to select)
## and falls back to a controller (trigger to select) if hands aren't tracked.
## Points at anything in the "selectable" group. Must be a child of XROrigin3D.

signal selected(target: Node)

@export_enum("left", "right") var hand_side: String = "right"
@export var controller: XRController3D   # optional fallback if controllers are used
@export var length := 3.0

const PINCH_START := 0.02   # metres between thumb tip and index tip to count as a pinch
const PINCH_END := 0.035    # must open this far before another pinch counts

var _ray: RayCast3D
var _beam: MeshInstance3D
var _dot: MeshInstance3D
var _beam_material: StandardMaterial3D
var _hovered: Node = null
var _pinching := false

@onready var _origin := get_parent() as XROrigin3D
@onready var _camera := _origin.get_node("XRCamera3D") as XRCamera3D


func _ready() -> void:
	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0, 0, -length)
	_ray.collide_with_areas = true
	add_child(_ray)

	_beam_material = StandardMaterial3D.new()
	_beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_material.albedo_color = Color(1, 1, 1, 0.5)

	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(0.002, 0.002, 1.0)
	_beam = MeshInstance3D.new()
	_beam.mesh = beam_mesh
	_beam.material_override = _beam_material
	add_child(_beam)

	var dot_mesh := SphereMesh.new()
	dot_mesh.radius = 0.006
	dot_mesh.height = 0.012
	_dot = MeshInstance3D.new()
	_dot.mesh = dot_mesh
	_dot.material_override = _beam_material
	add_child(_dot)

	if controller:
		controller.button_pressed.connect(_on_controller_button)


func _physics_process(_delta: float) -> void:
	# Use the hand if it's tracked, otherwise the controller, otherwise hide the laser
	var active := _follow_hand() or _follow_controller()
	_beam.visible = active
	if not active:
		_dot.visible = false
		_set_hovered(null)
		return
	_update_ray()


func _follow_hand() -> bool:
	var tracker := XRServer.get_tracker("/user/hand_tracker/" + hand_side) as XRHandTracker
	if tracker == null or not tracker.has_tracking_data:
		return false

	# Joint positions come relative to the XR origin, so convert the knuckle to world space
	var to_world := _origin.global_transform
	var knuckle := to_world * tracker.get_hand_joint_transform(
		XRHandTracker.HAND_JOINT_INDEX_FINGER_PHALANX_PROXIMAL).origin
	var thumb_tip := tracker.get_hand_joint_transform(XRHandTracker.HAND_JOINT_THUMB_TIP).origin
	var index_tip := tracker.get_hand_joint_transform(XRHandTracker.HAND_JOINT_INDEX_FINGER_TIP).origin

	# Aim from an estimated shoulder through the knuckle, so the laser stays steady while pinching
	var side := 1.0 if hand_side == "right" else -1.0
	var right_flat := _camera.global_transform.basis.x
	right_flat.y = 0
	var shoulder := _camera.global_position + Vector3(0, -0.2, 0) + right_flat.normalized() * 0.18 * side
	var direction := (knuckle - shoulder).normalized()
	global_transform = Transform3D(Basis.looking_at(direction, Vector3.UP), knuckle)

	# Pinch = thumb tip and index tip close together
	var pinch_distance := thumb_tip.distance_to(index_tip)
	if not _pinching and pinch_distance < PINCH_START:
		_pinching = true
		_select()
	elif _pinching and pinch_distance > PINCH_END:
		_pinching = false
	return true


func _follow_controller() -> bool:
	if controller == null or not controller.get_has_tracking_data():
		return false
	global_transform = controller.global_transform
	return true


func _update_ray() -> void:
	_ray.force_raycast_update()
	var target: Node = null
	var distance := length

	if _ray.is_colliding():
		var point := _ray.get_collision_point()
		distance = global_position.distance_to(point)
		_dot.global_position = point
		var collider := _ray.get_collider()
		if collider and collider.is_in_group("selectable"):
			target = collider
	_dot.visible = _ray.is_colliding()
	_dot.scale = Vector3.ONE * (2.0 if _pinching else 1.0)

	# Stretch the beam to whatever it hits
	_beam.scale = Vector3(1, 1, distance)
	_beam.position = Vector3(0, 0, -distance / 2.0)

	_set_hovered(target)
	_beam_material.albedo_color = Color(0.4, 0.8, 1, 0.8) if _hovered else Color(1, 1, 1, 0.5)


func _set_hovered(target: Node) -> void:
	if target == _hovered:
		return
	if is_instance_valid(_hovered) and _hovered.has_method("set_hovered"):
		_hovered.set_hovered(false)
	_hovered = target
	if _hovered and _hovered.has_method("set_hovered"):
		_hovered.set_hovered(true)


func _select() -> void:
	if is_instance_valid(_hovered):
		if _hovered.has_method("on_selected"):
			_hovered.on_selected()
		selected.emit(_hovered)


func _on_controller_button(action_name: String) -> void:
	if action_name == "trigger_click":
		_select()
