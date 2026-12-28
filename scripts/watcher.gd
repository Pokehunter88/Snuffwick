@tool
extends Sprite2D

@onready var main_light = $MainLight
@onready var pupil = $Pupil
@onready var state_sprite = $StateSprite
var player

@onready var guards = get_tree().get_nodes_in_group("guards")

@onready var start_color = main_light.color

@export var turn_amount: float = 30.0
@export var turn_speed: float = 2.0

@export var suspicious_length: float = 1.0
@export var suspicious_linger_length: float = 1.0
@export var suspicious_color: Color

@export var alert_distance: float = 450.0

@export var light_scale: float = 1.0:
	set(value):
		light_scale = value
		_update_child_scale()

var turn_time: float = 0.0
var side_amount: float = ((turn_amount * 2) / 3) - turn_amount

enum State { PATROL, SUSPICIOUS, LINGER, ALERT }
var state: State = State.PATROL

var suspicious_time: float = 0.0

var suspicious_linger_time: float = 0.0

var last_player_in_sight := true
var alert_move_time: float = 0.0

func _update_child_scale() -> void:
	if not is_node_ready():
		return
	if has_node("MainLight"):
		$MainLight.scale = Vector2(light_scale, light_scale) / 2
		
		$MainLight.radius = 120 * light_scale
		$MainLight.alert_radius = 80 * light_scale
		#if $MainLight.has_node("LightOccluder2D"):
			#$MainLight/LightOccluder2D.global_scale = Vector2(2, 2)

func _ready() -> void:
	_update_child_scale()
		
	if Engine.is_editor_hint():
		return
	
	player = %Player
	pupil.play("middle")
	state_sprite.play("none")

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or !is_instance_valid(player):
		return
	
	if state == State.PATROL and main_light.in_light and player.in_light:
		state = State.SUSPICIOUS
		suspicious_time = suspicious_length
		state_sprite.play("suspicious")
		state_sprite.modulate = Color.WHITE
		main_light.color = suspicious_color
		main_light.get_child(0).color = suspicious_color
	
	if state == State.SUSPICIOUS:
		suspicious_time -= delta
		
		if not main_light.in_light or not player.in_light:
			state = State.LINGER
			suspicious_linger_time = suspicious_linger_length
			main_light.color = start_color
			main_light.get_child(0).color = start_color
		
		if suspicious_time < 0.0:
			state = State.ALERT
			last_player_in_sight = true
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
			main_light.color = suspicious_color
			main_light.get_child(0).color = suspicious_color
		
		if suspicious_linger_time < 0.0:
			state = State.PATROL
			state_sprite.play("none")
			state_sprite.modulate = Color.WHITE
	elif state == State.ALERT:
		var alert_guard = false
		for guard in guards:
			if guard.state == guard.State.ALERT:
				if main_light.in_light and player.in_light:
					guard.alert_time = 0.0
					guard.last_seen_player = player.global_position
				alert_guard = true
		
		var player_in_sight = main_light.in_light and player.in_light
		
		if not player_in_sight:
			if last_player_in_sight:
				alert_move_time = 0.5
			
			if alert_move_time > 0:
				alert_move_time -= delta
			else:
				turn_time += delta * 3
				
				if not alert_guard:
					state = State.PATROL
					main_light.color = start_color
					main_light.get_child(0).color = start_color
					state_sprite.play("none")
		
		last_player_in_sight = player_in_sight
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
