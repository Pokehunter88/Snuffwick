extends Node2D

@onready var transition_rect: ColorRect = $Command/SceneTransition

@export var levels: Array[String] = []
@export var current_level: int = 1

var is_transitioning: bool = false
var scene_path := "res://scenes/"

func _ready() -> void:
	transition_rect.modulate.a = 0.0
	transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	get_tree().change_scene_to_file(scene_path + levels[current_level] + ".tscn")

func next_level() -> void:
	if is_transitioning:
		return
	
	current_level += 1
	if current_level >= levels.size():
		current_level = 0
	
	change_scene(levels[current_level])

func previous_level() -> void:
	if is_transitioning:
		return
	
	current_level -= 1
	if current_level < 0:
		current_level = levels.size() - 1
	
	change_scene(levels[current_level])

func reload_level() -> void:
	if is_transitioning:
		return
	
	change_scene(levels[current_level])

func change_scene(scene_name: String, fade_duration: float = 0.4) -> void:
	if is_transitioning:
		return
	
	is_transitioning = true
	transition_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	var tween := create_tween()
	tween.tween_property(transition_rect, "modulate:a", 1.0, fade_duration)
	await tween.finished

	var error := get_tree().change_scene_to_file(scene_path + scene_name + ".tscn")
	if error != OK:
		push_error("Failed to load scene: " + scene_name)
	
	Global.Command.health_indicator.change_health(3)

	var fade_in_tween := create_tween()
	fade_in_tween.tween_property(transition_rect, "modulate:a", 0.0, fade_duration)
	await fade_in_tween.finished

	transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_transitioning = false
