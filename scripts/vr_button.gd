class_name VRButton
extends Area3D
## Reusable 3D button compatible with LaserPointer (VR pinch/trigger) and desktop mouse.

signal pressed

var _base_color := Color(0.15, 0.35, 0.65, 0.92)
var _hover_color := Color(0.28, 0.58, 0.95, 0.98)
var _material: StandardMaterial3D
var _label: Label3D
var _tween: Tween

# Create coloured button panel, text label, cllickable box
func setup(text_value: String, size := Vector2(0.38, 0.055), color := Color(0.15, 0.35, 0.65, 0.92)) -> void:
	_base_color = color
	add_to_group("selectable")

	var mesh := QuadMesh.new()
	mesh.size = size

	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = _base_color

	var panel := MeshInstance3D.new()
	panel.mesh = mesh
	panel.material_override = _material
	add_child(panel)

	_label = Label3D.new()
	_label.text = text_value
	_label.position = Vector3(0, 0, 0.003)
	_label.pixel_size = 0.00055
	_label.font_size = 36
	_label.outline_size = 8
	_label.width = int(size.x / 0.0006)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_label)

	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, 0.02)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)

# Change text on button
func set_text(text_value: String) -> void:
	if _label:
		_label.text = text_value

# Highlight button when hovered
func set_hovered(hovered: bool) -> void:
	if _material == null:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	var target_scale := Vector3.ONE * (1.08 if hovered else 1.0)
	_tween.tween_property(self, "scale", target_scale, 0.12)
	_material.albedo_color = _hover_color if hovered else _base_color

# Press signal when click or pinched
func on_selected() -> void:
	pressed.emit()
