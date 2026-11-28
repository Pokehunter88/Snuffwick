extends Node

var Command : CanvasLayer
var GuardState : String = "None"
var Health : String = "None"

var ScreenShake: float = 0.0
var ScreenShakeSpeed: float = 7.0

func _process(delta: float) -> void:
	ScreenShake = lerp(ScreenShake, 0.0, 1.0 - exp(-ScreenShakeSpeed * delta))
	
	print(ScreenShake)
