extends Node3D
## Jupiter mini game: How Many Earths?
## 1. Guess how many Earths would fit inside Jupiter.
## 2. Pinch the little Earth to drop Earths into a see-through Jupiter, one at a time.
## 3. Press "Fill it up!" to watch Jupiter fill with over 1,300 Earths.

signal game_finished(score: int)

const JUPITER_RADIUS := 0.15
const EARTH_RADIUS := JUPITER_RADIUS / 11.0   # Jupiter is about 11 times wider than Earth
const TOTAL_EARTHS := 1321                     # NASA: about 1,321 Earths would fit inside Jupiter
const HAND_DROPS := 5                          # how many the player drops by hand before auto-fill
const EARTH_POS := Vector3(0.33, 0.0, 0.0)     # where the pinchable Earth sits

var score := 0
var stage := "guess"   # guess -> drop -> fill -> filling -> done
var requested := 0     # Earths the player has pinched
var landed := 0        # Earths that have arrived inside Jupiter

var text: Label3D
var counter: Label3D
var jupiter_body: MeshInstance3D
var earths: MultiMesh            # draws all the Earths inside Jupiter in one go
var spots: Array[Vector3] = []   # where each Earth sits inside Jupiter
var guess_buttons := []
var earth_holder: Node3D


func _ready() -> void:
	text = make_label("Jupiter is the biggest planet.\nHow many Earths do you think would fit inside it?", Vector3(0, 0.3, 0))

	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.4, 0.5)
	light.omni_range = 2.5
	light.light_energy = 2.0
	add_child(light)

	# A see-through Jupiter, so we can watch it fill up (made with Arda's make_sphere)
	jupiter_body = Planet.make_sphere(JUPITER_RADIUS, PlanetData.PLANETS[4])
	var material := jupiter_body.material_override as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1, 1, 1, 0.35)   # 35% visible
	add_child(jupiter_body)

	make_earth_fill()

	counter = make_label("", Vector3(0, -0.2, 0))

	# Three guess buttons. .bind() passes which answer was picked
	var choices := ["About 10", "About 100", "About 1,300"]
	for i in choices.size():
		var button := make_button(choices[i], Vector3(-0.26 + i * 0.26, -0.27, 0.02))
		button.pressed.connect(on_guess.bind(choices[i]))
		guess_buttons.append(button)


func _process(delta: float) -> void:
	jupiter_body.rotate_y(0.3 * delta)


# Prepares 1,321 tiny Earths inside Jupiter, all hidden at the start
func make_earth_fill() -> void:
	# Random spots inside Jupiter (keep trying until each spot is inside the sphere)
	var rng := RandomNumberGenerator.new()
	var inner := JUPITER_RADIUS - EARTH_RADIUS
	while spots.size() < TOTAL_EARTHS:
		var p := Vector3(rng.randf_range(-inner, inner), rng.randf_range(-inner, inner), rng.randf_range(-inner, inner))
		if p.length() <= inner:
			spots.append(p)
	# Lowest first, so it fills from the bottom up like pouring
	spots.sort_custom(func(a: Vector3, b: Vector3): return a.y < b.y)

	# One low-detail Earth mesh, reused 1,321 times
	var mesh := SphereMesh.new()
	mesh.radius = EARTH_RADIUS
	mesh.height = EARTH_RADIUS * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var temp := Planet.make_sphere(EARTH_RADIUS, PlanetData.PLANETS[2])   # borrow Earth's textured material
	mesh.material = temp.material_override
	temp.free()

	earths = MultiMesh.new()
	earths.transform_format = MultiMesh.TRANSFORM_3D
	earths.mesh = mesh
	earths.instance_count = TOTAL_EARTHS
	for i in TOTAL_EARTHS:
		earths.set_instance_transform(i, Transform3D(Basis(), spots[i]))
	earths.visible_instance_count = 0   # show none yet

	var drawer := MultiMeshInstance3D.new()
	drawer.multimesh = earths
	add_child(drawer)


func on_guess(choice: String) -> void:
	if stage != "guess":
		return
	if choice == "About 1,300":
		score = 1
	for button in guess_buttons:
		button.queue_free()
	stage = "drop"
	text.text = "You guessed: " + choice + "\nLet's test it! Pinch the little Earth to drop it into Jupiter."

	# A pinchable Earth beside Jupiter, in a 2x holder so it's easy to hit
	earth_holder = Node3D.new()
	earth_holder.position = EARTH_POS
	earth_holder.scale = Vector3(2, 2, 2)
	add_child(earth_holder)
	var earth := Planet.new()
	earth.setup(PlanetData.PLANETS[2])
	earth.selected.connect(on_earth_pinched)
	earth_holder.add_child(earth)

	update_counter()


# Each pinch sends a copy of Earth flying into the next empty spot in Jupiter
func on_earth_pinched(_planet: Planet) -> void:
	if stage != "drop" or requested >= HAND_DROPS:
		return
	var spot := spots[requested]
	requested += 1

	var copy := Planet.make_sphere(EARTH_RADIUS, PlanetData.PLANETS[2])
	copy.position = EARTH_POS
	add_child(copy)
	var tween := create_tween()
	tween.tween_property(copy, "position", spot, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(on_copy_landed.bind(copy))


func on_copy_landed(copy: Node3D) -> void:
	copy.queue_free()
	landed += 1
	earths.visible_instance_count = landed   # swap the flying copy for the one in the MultiMesh
	update_counter()

	if landed == HAND_DROPS:
		stage = "fill"
		earth_holder.queue_free()
		text.text = "5 Earths in, and Jupiter is still almost empty!\nDoing this by hand would take forever. Press Fill it up!"
		var fill_button := make_button("Fill it up!", Vector3(0, -0.27, 0.02))
		fill_button.pressed.connect(on_fill.bind(fill_button))


func on_fill(fill_button: VRButton) -> void:
	if stage != "fill":
		return
	stage = "filling"
	fill_button.queue_free()
	text.text = "Filling Jupiter with Earths..."
	# Count up from 5 to 1,321 over 4 seconds, speeding up as it goes
	var tween := create_tween()
	tween.tween_method(set_fill, float(landed), float(TOTAL_EARTHS), 4.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(show_result)


func set_fill(amount: float) -> void:
	landed = int(amount)
	earths.visible_instance_count = landed
	update_counter()


func show_result() -> void:
	stage = "done"
	var start := "You were right! " if score == 1 else "Surprised? "
	text.text = start + "About 1,300 Earths would fit inside Jupiter.\nJupiter is about 11 times wider than Earth, and 11 x 11 x 11 = 1,331.\nIts Great Red Spot storm alone is wider than the whole Earth!"
	var done_button := make_button("Done", Vector3(0, -0.27, 0.02))
	done_button.pressed.connect(func(): game_finished.emit(score))


func update_counter() -> void:
	counter.text = "Earths inside Jupiter: %d" % landed


# Helpers (same style as the other mini games)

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
