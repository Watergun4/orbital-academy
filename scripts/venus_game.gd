extends Node3D
## Venus mini game: Greenhouse Trap
## 1. Guess which planet is hotter, Mercury or Venus.
## 2. Add clouds to Venus 3 times. Each time it gets hotter, until it beats Mercury.
## 3. Press Done to go back. Score is 1 if they guessed Venus.

signal game_finished(score: int)

var score := 0 # marks whether they got the answer correct or not
var guessed := false #has player guessed yet? starts as no
var clouds := 0

var text: Label3D #instructions at the top
var mercury_bar: MeshInstance3D #bar for the temperature
var venus_bar: MeshInstance3D #bar for temperature
var mercury_temp: Label3D #text for temperature
var venus_temp: Label3D #text for temperature
var cloud_material: StandardMaterial3D
var cloud_button: VRButton


func _ready() -> void:
	text = make_label("Which planet is hotter?\nPoint at Mercury or Venus and pinch to guess.", Vector3(0, 0.33, 0)) #text above at 33cm up

	# The Sun on the left, lighting the planets
	var sun := Planet.make_sphere(0.06, PlanetData.SUN) # creates sun using ardas code 
	sun.position = Vector3(-0.5, 0, 0) #puts it to left of (0,0,0)
	add_child(sun) #adds to the game
	#creates light at same position as sun
	var light := OmniLight3D.new() 
	light.position = Vector3(-0.5, 0, 0)
	light.omni_range = 2.0
	light.light_energy = 2.0
	add_child(light) #adds to game

	# Mercury and Venus (PLANETS[0] and PLANETS[1]), made 3x bigger so they're easy to see. Made using ardas code, and helper below
	make_planet(PlanetData.PLANETS[0], Vector3(-0.2, 0, 0))
	make_planet(PlanetData.PLANETS[1], Vector3(0.2, 0, 0))

	# A see-through cloud around Venus, invisible at the start
	cloud_material = StandardMaterial3D.new()
	cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_material.albedo_color = Color(1, 0.9, 0.6, 0) #initially invisible but also pale yellow
	var cloud_mesh := SphereMesh.new()
	cloud_mesh.radius = 0.08
	cloud_mesh.height = 0.16
	var cloud := MeshInstance3D.new()
	cloud.mesh = cloud_mesh
	cloud.material_override = cloud_material
	cloud.position = Vector3(0.2, 0, 0)
	add_child(cloud) # adds the sphere to the game

	# A temperature bar and number under each planet
	mercury_bar = make_bar(Vector3(-0.2, -0.12, 0)) #position under mercury passed to helper
	venus_bar = make_bar(Vector3(0.2, -0.12, 0)) #position under venus passed to helper
	mercury_temp = make_label("? °C", Vector3(-0.2, -0.16, 0))  # position under ^bars and initially ? as user must guess first
	venus_temp = make_label("? °C", Vector3(0.2, -0.16, 0))

#called when user selects a planet(makes a guess)
func on_guess(planet: Planet) -> void:
	if guessed:
		return
	guessed = true
	var feedback := ""
	if planet.data.name == "Venus": #if they guessed venus they were correct
		score = 1
		feedback = "You picked Venus! Lets see if you're right.\n\n"
	else:
		feedback = "You picked Mercury! Lets see if you're right.\n\n"

	text.text = feedback + "Mercury is closest to the Sun. It gets to 430 °C.\nVenus is further away and gets less sunlight, so it should be cooler... right?\nBut the real Venus is covered in thick clouds and air made of carbon dioxide.\nAdd them and see what they do!"
	set_temp(mercury_bar, mercury_temp, 430)
	set_temp(venus_bar, venus_temp, 190)

	cloud_button = make_button("Add clouds", Vector3(0.2, -0.24, 0.02))
	cloud_button.pressed.connect(on_add_clouds)


func on_add_clouds() -> void:
	clouds += 1
	cloud_material.albedo_color.a = clouds * 0.28

	if clouds == 1:
		set_temp(venus_bar, venus_temp, 270)
		text.text = "Step 1: Sunlight shines through the clouds\nand warms up the ground."
	elif clouds == 2:
		set_temp(venus_bar, venus_temp, 370)
		text.text = "Step 2: The warm ground gives off heat.\nBut the carbon dioxide stops that heat escaping into space."
	else:
		set_temp(venus_bar, venus_temp, 465)
		var result := ""
		if score == 1:
			result ="You were correct, Venus is the hottest planet.\n\n"
		else:
			result ="Venus is hotter than Mercury.\n\n"
		text.text = result + "Step 3: The heat is trapped and keeps building up,\nlike a car in the sun with the windows shut.\n\nVenus is now about 465 °C - hotter than Mercury!\nThis is called the greenhouse effect. Mercury has almost no air,\nso its heat escapes, while Venus keeps all of its heat in.\nEarth has a greenhouse effect too, but a gentle one - it keeps us warm."
		cloud_button.queue_free()
		var done_button := make_button("Done", Vector3(0, -0.24, 0.02))
		done_button.pressed.connect(func(): game_finished.emit(score))


# Helpers that build things

func make_planet(data: Dictionary, pos: Vector3) -> void:
	var holder := Node3D.new()   # Planet changes its own scale on hover, so we scale a holder
	holder.position = pos
	holder.scale = Vector3(3, 3, 3)
	add_child(holder)
	var planet := Planet.new()
	planet.setup(data)
	planet.selected.connect(on_guess)
	holder.add_child(planet)


func make_bar(pos: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.02, 0.02, 0.02)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1, 0.3, 0.1)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # always bright, ignores lights
	var bar := MeshInstance3D.new()
	bar.mesh = mesh
	bar.material_override = material
	bar.position = pos
	add_child(bar)
	return bar


# Makes the bar longer the hotter it is (500 °C = 15x wider)
func set_temp(bar: MeshInstance3D, label: Label3D, temp: int) -> void:
	bar.scale.x = temp / 500.0 * 15.0
	label.text = str(temp) + " °C"


func make_label(words: String, pos: Vector3) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.position = pos
	label.pixel_size = 0.0005
	label.font_size = 40
	label.outline_size = 10
	add_child(label)
	return label


func make_button(words: String, pos: Vector3) -> VRButton:
	var button := VRButton.new()
	button.position = pos
	add_child(button)
	button.setup(words, Vector2(0.22, 0.055))
	return button
