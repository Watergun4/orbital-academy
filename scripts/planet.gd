class_name Planet
extends Area3D
## One selectable body in the solar system model (the Sun, a planet or the Moon).
## Anything in the "selectable" group can be picked with the laser pointer.

signal selected(planet: Planet)

const TEXTURE_FOLDER := "res://assets/textures/"
const GLOW_SHADER := "res://shaders/sun_glow.gdshader"

var data: Dictionary
var _body: MeshInstance3D   # the visible sphere, spun on its own axis
var _spin_speed := 0.0
var _tween: Tween


func setup(planet_data: Dictionary) -> void:
	data = planet_data
	name = data.name
	add_to_group("selectable")
	var radius: float = data.radius

	# The tilt holder leans the planet's axis; the body spins inside it
	var tilt_holder := Node3D.new()
	tilt_holder.rotation_degrees.z = data.get("tilt", 0.0)
	add_child(tilt_holder)

	_body = Planet.make_sphere(radius, data)
	tilt_holder.add_child(_body)
	_spin_speed = data.get("spin", 0.5)

	if data.get("rings", false):
		tilt_holder.add_child(Planet.make_rings(radius))

	if data.name == "Sun":
		add_child(Planet.make_glow(radius))

	# Name floating above, always facing the player
	var label := Label3D.new()
	label.text = data.name
	label.pixel_size = 0.0004
	label.font_size = 48
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, radius + 0.02, 0)
	add_child(label)

	# Collision a bit bigger than the planet so small ones are easier to hit
	var shape := SphereShape3D.new()
	shape.radius = max(radius * 1.2, 0.025)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)


func _process(delta: float) -> void:
	_body.rotate_y(_spin_speed * delta)


# Called by the laser pointer when it starts or stops pointing at this planet
func set_hovered(hovered: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	var target_scale := Vector3.ONE * (1.3 if hovered else 1.0)
	_tween.tween_property(self, "scale", target_scale, 0.15)


# Called by the laser pointer when the player pinches while pointing at this planet
func on_selected() -> void:
	selected.emit(self)


# A sphere with the planet's texture if one exists, otherwise its plain colour
static func make_sphere(radius: float, planet_data: Dictionary) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 48
	mesh.rings = 24

	var material := StandardMaterial3D.new()
	var texture_path := TEXTURE_FOLDER + String(planet_data.name).to_lower() + ".jpg"
	if ResourceLoader.exists(texture_path):
		material.albedo_texture = load(texture_path)
	else:
		material.albedo_color = planet_data.color
	if planet_data.name == "Sun":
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
	return rings


# A see-through halo around the Sun, drawn by our glow shader
static func make_glow(radius: float) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius * 1.8
	mesh.height = radius * 3.6

	var material := ShaderMaterial.new()
	material.shader = load(GLOW_SHADER)

	var glow := MeshInstance3D.new()
	glow.mesh = mesh
	glow.material_override = material
	return glow
