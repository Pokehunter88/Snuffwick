extends Area2D

@export var scene: String = "test_scene"

var scene_path := "res://scenes/"

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		SceneManager.change_scene(scene_path + scene + ".tscn")
