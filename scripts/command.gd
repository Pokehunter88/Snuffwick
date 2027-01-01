extends CanvasLayer

@onready var health_indicator := $Control/HealthIndicator

func _ready() -> void:
	Global.Command = self

func _process(_delta: float) -> void:
	$Control/Level.text = "Level: " + str(SceneManager.current_level)
	$Control/Health.text = Global.Health
	$Control/Label.text = Global.GuardState
