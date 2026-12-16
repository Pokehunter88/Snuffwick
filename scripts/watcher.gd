extends Sprite2D

@onready var main_light = $MainLight
@onready var pupil = $Pupil
@onready var player = %Player

@onready var start_color = main_light.color

@export var turn_amount: float = 30.0
@export var turn_speed: float = 2.0

var turn_time: float = 0.0

var side_amount: float = ((turn_amount * 2) / 3) - turn_amount

var alert := false

func _ready() -> void:
	pupil.play("middle")

func _process(delta: float) -> void:
	if not alert and main_light.in_light and player.in_light:
		alert = true
		main_light.color = Color.RED
		main_light.get_child(0).color = Color.RED
		
		var guards = get_tree().get_nodes_in_group("guards")
		
		for guard in guards:
			guard.change_state(guard.State.ALERT)
	
	if alert and not main_light.in_light:
		alert = false
		main_light.color = start_color
		main_light.get_child(0).color = start_color
	
	#if not alert:
	turn_time += delta * (0.1 if alert else 1.0)
	
	var angle = sin(turn_time * turn_speed) * turn_amount
	
	main_light.rotation = deg_to_rad(angle)
	
	if angle > side_amount and angle < -side_amount:
		pupil.play("middle" + ("_alert" if alert else ""))
	elif angle < side_amount:
		pupil.play("right" + ("_alert" if alert else ""))
	else:
		pupil.play("left" + ("_alert" if alert else ""))
