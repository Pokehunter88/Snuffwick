extends Node2D

@onready var transition_rect: ColorRect = $Command/SceneTransition

var is_transitioning: bool = false

func _ready() -> void:
	transition_rect.modulate.a = 0.0
	transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

func change_scene(scene_path: String, fade_duration: float = 0.4) -> void:
	if is_transitioning:
		return
	
	is_transitioning = true
	transition_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	var tween := create_tween()
	tween.tween_property(transition_rect, "modulate:a", 1.0, fade_duration)
	await tween.finished

	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("Failed to load scene: " + scene_path)

	var fade_in_tween := create_tween()
	fade_in_tween.tween_property(transition_rect, "modulate:a", 0.0, fade_duration)
	await fade_in_tween.finished

	transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_transitioning = false
