extends Camera2D

@export var player: CharacterBody2D

func _ready() -> void:
	global_position = player.global_position
	position_smoothing_enabled = false
	(func(): position_smoothing_enabled = true).call_deferred()

func _process(_delta: float) -> void:
	offset.x = Global.ScreenShake * randf_range(-1,1) * 3
	offset.y = Global.ScreenShake * randf_range(-1,1) * 3

func _physics_process(delta: float) -> void:
	if is_instance_valid(player):
		global_position = player.global_position
