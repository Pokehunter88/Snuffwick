extends Sprite2D

@onready var main_light = $MainLight
@onready var pupil = $Pupil
@onready var state_sprite = $StateSprite
@onready var player = %Player

@onready var guards = get_tree().get_nodes_in_group("guards")

@onready var start_color = main_light.color

@export var turn_amount: float = 30.0
@export var turn_speed: float = 2.0

@export var suspicious_length: float = 1.0
@export var suspicious_linger_length: float = 1.0

@export var alert_distance: float = 450.0

var turn_time: float = 0.0
var side_amount: float = ((turn_amount * 2) / 3) - turn_amount

enum State { PATROL, SUSPICIOUS, LINGER, ALERT }
var state: State = State.PATROL

var suspicious_time: float = 0.0

var suspicious_linger_time: float = 0.0

func _ready() -> void:
	pupil.play("middle")
	state_sprite.play("none")

func _process(delta: float) -> void:
	if state == State.PATROL and main_light.in_light and player.in_light:
		state = State.SUSPICIOUS
		suspicious_time = suspicious_length
		state_sprite.play("suspicious")
		state_sprite.modulate = Color.WHITE
	
	if state == State.SUSPICIOUS:
		suspicious_time -= delta
		
		if not main_light.in_light or not player.in_light:
			state = State.LINGER
			suspicious_linger_time = suspicious_linger_length
		
		if suspicious_time < 0.0:
			state = State.ALERT
			state_sprite.play("alert")
			state_sprite.modulate = Color.WHITE
		
			main_light.color = Color.RED
			main_light.get_child(0).color = Color.RED
			
			Global.ScreenShake = 1.5
			Global.ScreenShakeSpeed = 14
		
			for guard in guards:
				if guard.state != guard.State.ALERT and guard.global_position.distance_to(global_position) < alert_distance:
					guard.change_state(guard.State.ALERT)
					guard.last_seen_player = player.global_position
	elif state == State.LINGER:
		suspicious_linger_time -= delta
		state_sprite.modulate = Color(1, 1, 1, clamp(suspicious_linger_time, 0, 1))
		
		if main_light.in_light and player.in_light:
			state = State.SUSPICIOUS
			state_sprite.modulate = Color.WHITE
			suspicious_time = suspicious_length
		
		if suspicious_linger_time < 0.0:
			state = State.PATROL
			state_sprite.play("none")
			state_sprite.modulate = Color.WHITE
	elif state == State.ALERT:
		var alert_guard = false
		for guard in guards:
			if guard.state == guard.State.ALERT:
				if main_light.in_light:
					guard.alert_time = 0.0
					guard.last_seen_player = player.global_position
				alert_guard = true
		
		if not main_light.in_light:
			turn_time += delta * 3
			
			if not alert_guard:
				state = State.PATROL
				main_light.color = start_color
				main_light.get_child(0).color = start_color
				state_sprite.play("none")
	elif state == State.PATROL:
		turn_time += delta
	
	var angle = sin(turn_time * turn_speed) * turn_amount
	
	main_light.rotation = deg_to_rad(angle)
	
	if angle > side_amount and angle < -side_amount:
		pupil.play("middle" + ("_alert" if state == State.ALERT else ""))
	elif angle < side_amount:
		pupil.play("right" + ("_alert" if state == State.ALERT else ""))
	else:
		pupil.play("left" + ("_alert" if state == State.ALERT else ""))
