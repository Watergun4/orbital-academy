extends Node3D
## Builds the solar system model from PlanetData and spins the planets around the Sun.

@export var system_scale := 1.0
@export var time_speed := 1.0
@export var inspector: PlanetInspector   # where selected planets are shown

var pivots: Array[Node3D] = []
var speeds: Array[float] = []


func _ready() -> void:
	scale = Vector3.ONE * system_scale
	_add_sun()
	for data in PlanetData.PLANETS:
		_add_planet(data)


func _process(delta: float) -> void:
	# Each planet sits on a pivot at the centre; turning the pivot moves it in a circle
	for i in pivots.size():
		pivots[i].rotate_y(speeds[i] * time_speed * delta)


func _add_sun() -> void:
	var sun := Planet.new()
	sun.setup(PlanetData.SUN)
	sun.selected.connect(_on_planet_selected)
	add_child(sun)

	# Light from the Sun so planets have a lit side and a dark side
	var light := OmniLight3D.new()
	light.omni_range = 3.0
	light.light_energy = 2.0
	add_child(light)


func _add_planet(data: Dictionary) -> void:
	var pivot := Node3D.new()
	pivot.name = data.name + "Pivot"
	pivot.rotation.y = randf() * TAU
	add_child(pivot)

	var planet := Planet.new()
	planet.setup(data)
	planet.position = Vector3(data.distance, 0, 0)
	planet.selected.connect(_on_planet_selected)
	pivot.add_child(planet)
	
	if data.name == "Earth":
		_add_moon(planet)

	add_child(_make_orbit_line(data.distance))

	pivots.append(pivot)
	speeds.append(data.speed)


func _on_planet_selected(planet: Planet) -> void:
	if inspector:
		inspector.inspect(planet.data)


func _make_orbit_line(distance: float) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = distance - 0.001
	mesh.outer_radius = distance + 0.001
	mesh.rings = 96
	mesh.ring_segments = 4

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1, 1, 1, 0.25)

	var line := MeshInstance3D.new()
	line.mesh = mesh
	line.material_override = material
	return line

func _add_moon(earth: Planet) -> void:
	# The Moon's pivot sits on Earth, so it orbits Earth while Earth orbits the Sun.
	# The Moon doesn't spin on its own, so the pivot keeps the same side facing Earth.
	var pivot := Node3D.new()
	pivot.name = "MoonPivot"
	earth.add_child(pivot)

	var moon := Planet.new()
	moon.setup(PlanetData.MOON)
	moon.position = Vector3(PlanetData.MOON.distance, 0, 0)
	moon.selected.connect(_on_planet_selected)
	pivot.add_child(moon)

	pivots.append(pivot)
	speeds.append(PlanetData.MOON.speed)
