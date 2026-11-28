extends CanvasLayer

func _ready() -> void:
	Global.Command = self

func _process(_delta: float) -> void:
	$Control/Label.text = Global.GuardState
	$Control/Health.text = Global.Health
