class_name AmbientMusic
extends AudioStreamPlayer
## Background space ambience for the main solar system view.
## Fades in when the app starts, gets quieter during mini games and the quiz,
## and comes back to normal when the player returns to the solar system.

@export var target_volume_db := -12.0   # how loud it settles at
@export var fade_time := 2.0            # seconds to fade in or out

const SILENT_DB := -60.0

var _tween: Tween


func _ready() -> void:
	volume_db = SILENT_DB
	fade_in()
	_connect_manager.call_deferred()   # wait a frame so the manager is ready


func fade_in() -> void:
	if not playing:
		play()
	_fade_to(target_volume_db)


func fade_out() -> void:
	_fade_to(SILENT_DB, true)


func _fade_to(target_db: float, stop_after := false) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "volume_db", target_db, fade_time)
	if stop_after:
		_tween.tween_callback(stop)


# Quieter during mini games and the quiz, back to normal afterwards
func _connect_manager() -> void:
	var manager := get_tree().get_first_node_in_group("minigame_manager")
	if manager:
		manager.minigame_started.connect(func(_planet): _fade_to(target_volume_db - 10.0))
		manager.minigame_ended.connect(func(_planet, _score): fade_in())
