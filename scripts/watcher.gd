extends Sprite2D

@onready var main_light = $MainLight
@onready var pupil = $Pupil
@onready var player = %Player

@export var turn_amount: float = 30.0
@export var turn_speed: float = 2.0

var turn_time: float = 0.0

var side_amount: float = ((turn_amount * 2) / 3) - turn_amount

func _ready() -> void:
	pupil.play("middle")

func _process(delta: float) -> void:
	turn_time += delta
	
	var angle = sin(turn_time * turn_speed) * turn_amount
	
	main_light.rotation = deg_to_rad(angle)
	
	if angle > side_amount and angle < -side_amount:
		pupil.play("middle")
	elif angle < side_amount:
		pupil.play("right")
	else:
		pupil.play("left")
	
	print(main_light.in_light and player.in_light)
