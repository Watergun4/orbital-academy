extends Node3D
## Mars mini game: Gravity Drop (using Godot's physics engine)
## 1. Guess which ball will land first: one dropped on Earth or one dropped on Mars.
## 2. Press Drop. Godot's physics drops both balls at the same time.
## 3. The Mars ball lands later, because Mars's gravity is only about 38% of Earth's.

signal game_finished(score: int)

const EARTH_GRAVITY := 1.0    # gravity_scale: 1.0 = normal Earth gravity
const MARS_GRAVITY := 0.38    # Mars has 38% of Earth's gravity
const TOP := 0.18             # where the balls start (y), 30 cm above the platforms
const SLOW_MOTION := 0.2      # 0.2 = play at 20% speed, because a real 30 cm drop is too fast to see

var score := 0
var guess := ""
var dropping := false
var drop_start := 0           # the time (in milliseconds) when Drop was pressed
var earth_landed := false
var mars_landed := false

var text: Label3D
var earth_ball: RigidBody3D
var mars_ball: RigidBody3D
var earth_time: Label3D
var mars_time: Label3D
var guess_buttons := []
var drop_button: VRButton
var done_button: VRButton


func _ready() -> void:
	text = make_label("Drop a ball from the same height on Earth and Mars.\nSelect which one you think will land first, or select same time if you think it will be a tie.", Vector3(0, 0.32, 0)) #position of text and text passed to helper

	make_platform("Earth", Color(0.2, 0.45, 0.9), Vector3(-0.18, -0.15, 0)) #creates small platform to represent earth
	make_platform("Mars", Color(0.85, 0.35, 0.2), Vector3(0.18, -0.15, 0)) # creates small platform to represent mars

	earth_ball = make_ball(Vector3(-0.18, TOP, 0), EARTH_GRAVITY) # creates ball for earth to the left and with earths gravity
	mars_ball = make_ball(Vector3(0.18, TOP, 0), MARS_GRAVITY) # creates ball to the right for mars with reduced gravity
	# When a ball touches something, Godot sends body_entered. .bind() adds which planet it was.
	earth_ball.body_entered.connect(on_landed.bind("Earth")) #runs on_landed when ball hits the platform and binds it to Earth so it knows which ball just landed
	mars_ball.body_entered.connect(on_landed.bind("Mars")) # same as above but binds to Mars
	
	# label under each platform
	earth_time = make_label("", Vector3(-0.18, -0.23, 0)) 
	mars_time = make_label("", Vector3(0.18, -0.23, 0))

	# Light so the balls look round
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.4, 0.4)
	light.omni_range = 2.0
	add_child(light)

	# Three guess buttons. .bind() means "when pressed, call on_guess with this word".
	var choices := ["Earth", "Mars", "Same time"]
	for i in choices.size():
		var button := make_button(choices[i], Vector3(-0.26 + i * 0.26, -0.31, 0.02))
		button.pressed.connect(on_guess.bind(choices[i])) #on_guess runs when one of the buttons is pressed and binds to whichever option was picked
		guess_buttons.append(button) #creates a list of the buttons made, used for removing them later

#called when one of the three buttons are pressed, removes the guess buttons then creates a new button to drop the balls
func on_guess(choice: String) -> void:
	guess = choice
	if choice == "Earth":
		score = 1
	for button in guess_buttons:
		button.queue_free()
	text.text = "You guessed: " + choice + "\nPress Drop to find out if you were correct!"
	drop_button = make_button("Drop!", Vector3(0, -0.31, 0.02))
	drop_button.pressed.connect(on_drop) #calls on_drop when button is pressed

#called when drop button is pressed, resets the balls to original height and sets landed to false for both, records time the drop happened
func on_drop() -> void:
	if dropping: #doesnt allow for the drop button to be spammed
		return
	reset_ball(earth_ball, -0.18)
	reset_ball(mars_ball, 0.18)
	earth_landed = false
	mars_landed = false
	earth_time.text = ""
	mars_time.text = ""
	text.text = "Dropping... (in slow motion for better visual clarity)"

	drop_start = Time.get_ticks_msec()   # remember when we started, to time the fall
	earth_ball.freeze = false            # let gravity take over
	mars_ball.freeze = false
	dropping = true


# Called when a ball touches the platform
func on_landed(_body: Node, planet: String) -> void:
	if not dropping:
		return
	# How long it took, turned back into real (not slow motion) seconds
	var seconds := (Time.get_ticks_msec() - drop_start) / 1000.0 * SLOW_MOTION

	if planet == "Earth" and not earth_landed:
		earth_landed = true
		earth_time.text = "Landed in %.2f s" % seconds
	if planet == "Mars" and not mars_landed:
		mars_landed = true
		mars_time.text = "Landed in %.2f s" % seconds

	if earth_landed and mars_landed:
		dropping = false
		show_result()

#called when both balls collide with a surface
func show_result() -> void:
	var start := "You were right! " if guess == "Earth" else "You guessed " + guess + ", but "
	text.text = start + "the Earth ball landed first.\nMars is smaller than Earth, so its gravity is only about 38% as strong.\nThings fall slower there - you could jump about 2.6 times higher on Mars!"
	drop_button.set_text("Drop again") #changes text displayed on the drop button
	if done_button == null:
		done_button = make_button("Done", Vector3(0.26, -0.31, 0.02)) #creates a new button "done"
		done_button.pressed.connect(func(): game_finished.emit(score)) #sends signal that the game has ended when done is pressed and brings us out of it


# Puts ball back at the top, frozen (gravity doesn't move frozen bodies)
func reset_ball(ball: RigidBody3D, x: float) -> void:
	ball.freeze = true
	ball.linear_velocity = Vector3.ZERO    # stop it moving
	ball.angular_velocity = Vector3.ZERO   # stop it spinning
	ball.position = Vector3(x, TOP, 0)

# Helpers

# A solid platform the ball can land on: StaticBody3D = solid but never moves
func make_platform(planet_name: String, color: Color, pos: Vector3) -> void:
	var platform := StaticBody3D.new()
	platform.position = pos
	add_child(platform)

	var shape := BoxShape3D.new()   # the invisible solid shape physics uses
	shape.size = Vector3(0.16, 0.02, 0.1)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	platform.add_child(collision)

	var mesh := BoxMesh.new()       # what you actually see
	mesh.size = Vector3(0.16, 0.02, 0.1)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var look := MeshInstance3D.new()
	look.mesh = mesh
	look.material_override = material
	platform.add_child(look)

	make_label(planet_name, pos + Vector3(0, -0.035, 0)) #label under the platform


# A ball that falls with gravity: RigidBody3D = moved by Godot's physics
func make_ball(pos: Vector3, gravity: float) -> RigidBody3D:
	var ball := RigidBody3D.new()
	ball.position = pos
	# Slow motion: weaker gravity = slower fall. 0.2 x 0.2 makes the fall take 5x longer.
	ball.gravity_scale = gravity * SLOW_MOTION * SLOW_MOTION 
	ball.freeze = true                 # hold it still until Drop is pressed
	ball.can_sleep = false             # slow balls would otherwise "fall asleep" in mid-air
	ball.contact_monitor = true        # needed for body_entered to work
	ball.max_contacts_reported = 1
	add_child(ball)

	var shape := SphereShape3D.new()
	shape.radius = 0.02
	var collision := CollisionShape3D.new()
	collision.shape = shape
	ball.add_child(collision)

	var mesh := SphereMesh.new()
	mesh.radius = 0.02
	mesh.height = 0.04
	var look := MeshInstance3D.new()
	look.mesh = mesh
	ball.add_child(look)
	return ball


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
