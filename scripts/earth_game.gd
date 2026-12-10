extends Node3D
## Earth mini game: Goldilocks Zone
## Move Earth along a track, closer to or further from the Sun.
## Too close: the oceans boil. Too far: they freeze. Find the zone where water stays liquid.
## How dragging works: pinch Earth to pick it up, point where you want it, pinch again to drop it.

signal game_finished(score: int)

const TRACK_START := -0.38   # closest Earth can get to the Sun
const TRACK_END := 0.4       # furthest Earth can get from the Sun
# the Goldilocks zone is between these two
const ZONE_START := -0.15
const ZONE_END := 0.1

var carrying := false
var won := false

var text: Label3D # the text at the top
var temp_label: Label3D  # the temperature text under earth that moves with it
var earth_holder: Node3D # is a container that holds earth, moving the container moves earth
var shell_material: StandardMaterial3D # the outer layer around earth to show wether it is too hot(orange) or too cold(white) or invisible for the goldilocks zone
var laser: Node3D


func _ready() -> void:
	# explains the game and informs user about the consequences of the distance from the sun, and the position the text should be (30cm up from 0,0,0)
	text = make_label("Earth is too far from the Sun, so it's frozen!\nPinch Earth to pick it up, point to move it, and pinch again to drop it.\nFind the spot where its oceans are liquid water.", Vector3(0, 0.3, 0))

	# The Sun on the left, lighting everything
	var sun := Planet.make_sphere(0.06, PlanetData.SUN) # creates sun using function that Arda made, with radius 0.06
	sun.position = Vector3(-0.5, 0, 0) #puts the sun at the left of (0,0,0)
	add_child(sun) # adds sun to the game
	# creates the light source on the same position as the sun
	var light := OmniLight3D.new()
	light.position = Vector3(-0.5, 0, 0)
	light.omni_range = 2.0
	light.light_energy = 2.0
	add_child(light) #adds the light to the game

	# the track Earth slides along (a long thin box under Earth)
	var track_mesh := BoxMesh.new()
	track_mesh.size = Vector3(TRACK_END - TRACK_START, 0.005, 0.005) # size is thin box length of the difference between start and end values
	var track := MeshInstance3D.new()
	track.mesh = track_mesh
	track.position = Vector3((TRACK_START + TRACK_END) / 2.0, -0.09, 0) #since box centre is its position, divided it in half , and sits at -0.09 just below earth
	add_child(track) #adds the track to the game

	# Earth (PLANETS[2]) inside a holder that is 3x bigger. We move the holder, not Earth.
	earth_holder = Node3D.new()
	earth_holder.position = Vector3(0.35, 0, 0) #starts earth at the righthandside of the track
	earth_holder.scale = Vector3(3, 3, 3) # 3x bigger ( also makes anything put into it 3x bigger)
	add_child(earth_holder) #adds the container to the game
	# using Ardas code to make earth
	var earth := Planet.new() 
	earth.setup(PlanetData.PLANETS[2])
	earth.selected.connect(on_earth_pinched) #when earth is pinched(selected) it will run on_earth_pinched)
	earth_holder.add_child(earth) #adds earth to the empty container

	# A see-through shell around Earth: orange when it's too hot, white when it's frozen and invisible when correctly positioned
	shell_material = StandardMaterial3D.new()
	shell_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA #makes the shell transparent
	var shell_mesh := SphereMesh.new()
	shell_mesh.radius = 0.025   # inside the 3x holder, so really 7.5 cm, so its slightly bigger than earth
	shell_mesh.height = 0.05
	var shell := MeshInstance3D.new()
	shell.mesh = shell_mesh
	shell.material_override = shell_material #sets the material to the transparent one made above
	earth_holder.add_child(shell) #adds the shell to the container

	temp_label = make_label("", Vector3(0, -0.14, 0)) #creates empty label that is used later below the track

	# In VR we follow the laser pointer. In the desktop test there isn't one, so we use the mouse.
	laser = get_tree().root.find_child("LaserPointer", true, false)

	update_earth()


# Runs every frame. While Earth is picked up, it follows where you point.
func _process(_delta: float) -> void:
	if not carrying:
		return
	var hit = where_pointing()
	if hit == null:
		return
	var x := to_local(hit).x
	earth_holder.position.x = clampf(x, TRACK_START, TRACK_END)   # clamp keeps it on the track
	update_earth()


func on_earth_pinched(_planet: Planet) -> void:
	if won:
		return #if already placed in correct position dont allow pick-up again
	carrying = not carrying   # pinch once to pick up, pinch again to drop
	if carrying:
		text.text = "Point where you want Earth to go.\nPinch again to drop it."
	else:
		check_drop()

#checks where the container of earth was dropped
func check_drop() -> void:
	var x := earth_holder.position.x #gets where earth is right now
	if x < ZONE_START: #if below start of the zone the sun is too hot
		text.text = "Too hot! This close to the Sun, the oceans would boil away.\nPinch Earth to pick it up and try again."
	elif x > ZONE_END: #if above the zone it is too cold
		text.text = "Too cold! This far from the Sun, the oceans would freeze solid.\nPinch Earth to pick it up and try again."
	else: #if not above of below zone, it must be in the zone so is marked as correct
		won = true
		text.text = "Just right! You found the Goldilocks zone.\nHere it's not too hot and not too cold, so water stays liquid.\nLiquid water is necessary for life, which is why Earth is the only known planet with life.\nScientists look for planets in the Goldilocks zone of other stars too!"
		show_zone()
		var done_button := make_button("Done", Vector3(0, -0.24, 0.02)) #creates a button below that allows the user to exit the minigame once pressed
		done_button.pressed.connect(func(): game_finished.emit(1)) #sends signal to the manager to know to close the minigame when button is pressed


# Changes Earth's look and temperature depending on where it is on the track
func update_earth() -> void:
	var x := earth_holder.position.x
	temp_label.position.x = x #sets position of the temp label made above, it follows the earth holder
	if x < ZONE_START:
		shell_material.albedo_color = Color(1, 0.4, 0.1, 0.6)   # orange = boiling
		temp_label.text = "Over 100 °C\nOceans would boil away!"
	elif x > ZONE_END:
		shell_material.albedo_color = Color(0.9, 0.95, 1, 0.7)   # white = frozen
		temp_label.text = "Below 0 °C\nOceans would freeze!"
	else:
		shell_material.albedo_color = Color(1, 1, 1, 0)          # invisible = normal Earth
		temp_label.text = "About 15 °C\nLiquid water!"


# Works out the point you're pointing at, on a flat wall going through the game
func where_pointing():
	var from: Vector3
	var direction: Vector3
	if laser:
		from = laser.global_position
		direction = -laser.global_basis.z   # the laser points along its -Z
	else:#section used for testing using mouse, as i didnt have a headset
		var camera := get_viewport().get_camera_3d()
		var mouse := get_viewport().get_mouse_position()
		from = camera.project_ray_origin(mouse)
		direction = camera.project_ray_normal(mouse)
	var wall := Plane(global_basis.z, global_position)
	return wall.intersects_ray(from, direction)   # null if pointing away from the wall


# A green strip on the track showing where the Goldilocks zone is
func show_zone() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(ZONE_END - ZONE_START, 0.012, 0.012)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED #means this is not effected by light
	material.albedo_color = Color(0.2, 0.9, 0.3)
	var zone := MeshInstance3D.new()
	zone.mesh = mesh
	zone.material_override = material
	zone.position = Vector3((ZONE_START + ZONE_END) / 2.0, -0.09, 0)
	add_child(zone)


func make_label(words: String, pos: Vector3) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.position = pos
	label.pixel_size = 0.0005
	label.font_size = 40
	label.outline_size = 10
	add_child(label)
	return label

#creates button using cahills VRbutton
func make_button(words: String, pos: Vector3) -> VRButton:
	var button := VRButton.new()
	button.position = pos
	add_child(button)
	button.setup(words, Vector2(0.22, 0.055))
	return button
