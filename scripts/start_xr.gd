extends Node3D
## Starts XR, turns on passthrough, and centres the experience on the player.
## Whatever direction you face when the app starts becomes "in front",
## and holding the Meta button recenters it again.

var xr_interface: XRInterface

@onready var origin := $XROrigin3D as XROrigin3D
@onready var camera := $XROrigin3D/XRCamera3D as XRCamera3D


func _ready() -> void:
	xr_interface = XRServer.find_interface("OpenXR")

	if xr_interface and xr_interface.is_initialized():
		print("OpenXR started")
		# The headset controls the frame rate, so turn off vsync
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		get_viewport().use_xr = true
		_enable_passthrough()

		# Recenter when the player holds the Meta button
		xr_interface.pose_recentered.connect(_recenter)
		# Recenter once at the start, after tracking has had a moment to settle
		await get_tree().create_timer(0.5).timeout
		_recenter()
	else:
		print("No headset found - running desktop preview")
		camera.position = Vector3(0, 1.4, 0.3)


# Moves and turns the player (XROrigin3D) so the head is at the centre, facing the content.
# We move the origin node instead of the headset's tracking, so the hands and laser stay lined up.
func _recenter() -> void:
	var head := camera.transform   # where the head is, relative to the origin

	# Which way the head faces, flattened to the floor (ignore looking up or down)
	var forward := -head.basis.z
	var facing_angle := atan2(-forward.x, -forward.z)

	# Turn the origin so the head faces forward (-Z), then slide it so the head is at x = 0, z = 0.
	# Height is left alone, so things stay at table height.
	var turn := Basis(Vector3.UP, -facing_angle)
	var head_offset := turn * head.origin
	origin.global_transform = Transform3D(turn, Vector3(-head_offset.x, 0, -head_offset.z))


func _enable_passthrough() -> void:
	var modes := xr_interface.get_supported_environment_blend_modes()

	if XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND in modes:
		xr_interface.environment_blend_mode = XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND
		get_viewport().transparent_bg = true

		# Make the background see-through so the real room shows
		var env: Environment = $WorldEnvironment.environment
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0, 0, 0, 0)
		print("Passthrough on")
	else:
		print("Passthrough not supported")
