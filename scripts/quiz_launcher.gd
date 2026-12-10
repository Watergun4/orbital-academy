extends Node3D
## The quiz button in the main view. Always available, even before playing any games.
## Opens the quiz through the mini game manager, which hides the solar system while it's open.

func _ready() -> void:
	var label := Label3D.new()
	label.text = "Test what you've learned"
	label.position = Vector3(0, 0.07, 0)
	label.pixel_size = 0.0005
	label.font_size = 40
	label.outline_size = 10
	add_child(label)

	var button := VRButton.new()
	add_child(button)
	button.setup("Take the Quiz", Vector2(0.3, 0.07), Color(0.16, 0.52, 0.32, 0.95))
	button.pressed.connect(_on_pressed)


func _on_pressed() -> void:
	var manager := get_tree().get_first_node_in_group("minigame_manager") as MiniGameManager
	if manager:
		manager.start_minigame("Quiz")
