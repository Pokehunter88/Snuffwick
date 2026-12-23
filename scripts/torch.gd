@tool
extends Sprite2D

@export var light_scale: float = 1.0:
	set(value):
		light_scale = value
		_update_child_scale()

func _ready() -> void:
	_update_child_scale()

func _update_child_scale() -> void:
	if not is_node_ready():
		return
	if has_node("MainLight"):
		$MainLight.scale = Vector2(light_scale, light_scale) / 2
		
		$MainLight.radius = 120 * light_scale
		$MainLight.alert_radius = 80 * light_scale
