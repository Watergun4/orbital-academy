extends Node3D
## Laser pointer on a controller. Point at anything in the "selectable" group
## and pull the trigger to select it. Reusable for missions and the quiz:
## any Area3D in the "selectable" group with on_selected() works.

signal selected(target: Node)

@export var length := 3.0

var _ray: RayCast3D
var _beam: MeshInstance3D
var _dot: MeshInstance3D
var _beam_material: StandardMaterial3D
var _hovered: Node = null

@onready var _controller := get_parent() as XRController3D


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

	if _controller:
		_controller.button_pressed.connect(_on_button_pressed)


func _physics_process(_delta: float) -> void:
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

	# Stretch the beam to whatever it hits
	_beam.scale = Vector3(1, 1, distance)
	_beam.position = Vector3(0, 0, -distance / 2.0)

	if target != _hovered:
		if is_instance_valid(_hovered) and _hovered.has_method("set_hovered"):
			_hovered.set_hovered(false)
		_hovered = target
		if _hovered and _hovered.has_method("set_hovered"):
			_hovered.set_hovered(true)

	# Beam turns blue while it's on something selectable
	_beam_material.albedo_color = Color(0.4, 0.8, 1, 0.8) if _hovered else Color(1, 1, 1, 0.5)


func _on_button_pressed(action_name: String) -> void:
	if action_name == "trigger_click" and is_instance_valid(_hovered):
		if _hovered.has_method("on_selected"):
			_hovered.on_selected()
		selected.emit(_hovered)
