extends Area2D

@onready var light_sources := get_tree().get_nodes_in_group("light_sources")

var last_enabled := true

func _ready() -> void:
	Events.torch_snuffed.connect(_on_torch_snuffed)

func _get_enabled():
	for light_source in light_sources:
		if light_source.enabled:
			return true
	
	return false

func _on_torch_snuffed(light: Light):
	var light_enabled = _get_enabled()
	
	if light_enabled:
		$DoorSprite.frame = 0
	else:
		$DoorSprite.frame = 1
		if last_enabled:
			Global.ScreenShake = 2
			Global.ScreenShakeSpeed = 7
	
	last_enabled = light_enabled

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player" and not _get_enabled():
		SceneManager.next_level()
