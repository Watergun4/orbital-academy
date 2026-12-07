class_name Planet
extends Area3D
## One selectable body in the solar system model (the Sun or a planet).
## Anything in the "selectable" group can be picked with the laser pointer.

signal selected(planet: Planet)

var data: Dictionary
var _tween: Tween


func setup(planet_data: Dictionary) -> void:
	data = planet_data
	name = data.name
	add_to_group("selectable")

	var radius: float = data.radius
	var is_sun: bool = data.name == "Sun"
	add_child(Planet.make_sphere(radius, data.color, is_sun))

	if data.get("rings", false):
		add_child(Planet.make_rings(radius))
		
	# Name floating above the planet, always facing the player
	var label := Label3D.new()
	label.text = data.name
	label.pixel_size = 0.0004
	label.font_size = 48
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, radius + 0.02, 0)
	add_child(label)

	# Collision is a bit bigger than the planet so small planets are easier to hit
	var shape := SphereShape3D.new()
	shape.radius = max(radius * 1.2, 0.03)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)


# Called by the laser pointer when it starts or stops pointing at this planet
func set_hovered(hovered: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	var target_scale := Vector3.ONE * (1.3 if hovered else 1.0)
	_tween.tween_property(self, "scale", target_scale, 0.15)


# Called by the laser pointer when the trigger is pulled while pointing at this planet
func on_selected() -> void:
	selected.emit(self)


static func make_sphere(radius: float, color: Color, unshaded := false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var sphere := MeshInstance3D.new()
	sphere.mesh = mesh
	sphere.material_override = material
	return sphere


static func make_rings(planet_radius: float) -> MeshInstance3D:
	# A wide torus squashed flat
	var mesh := TorusMesh.new()
	mesh.inner_radius = planet_radius * 1.3
	mesh.outer_radius = planet_radius * 2.2
	mesh.rings = 64
	mesh.ring_segments = 16

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.8, 0.6, 0.8)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var rings := MeshInstance3D.new()
	rings.mesh = mesh
	rings.material_override = material
	rings.scale = Vector3(1, 0.05, 1)
	rings.rotation_degrees.z = 15
	return rings
