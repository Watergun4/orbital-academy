class_name AmbientMusic
extends AudioStreamPlayer
## Background space ambience for the main solar system view.
## Fades in when the app starts. Games can call fade_out() when they start
## and fade_in() when the player comes back to the solar system.

@export var target_volume_db := -12.0   # how loud it settles at
@export var fade_time := 2.0            # seconds to fade in or out

const SILENT_DB := -60.0

var _tween: Tween


func _ready() -> void:
	volume_db = SILENT_DB
	fade_in()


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
