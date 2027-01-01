@tool
extends Sprite2D

@onready var main_light = $MainLight
@onready var pupil = $Pupil
@onready var state_sprite = $StateSprite
var player

@onready var guards = get_tree().get_nodes_in_group("guards")

@onready var start_color = main_light.color
@onready var purple_light = $PurpleLight
@onready var shadow_light = $ShadowLight
@onready var purple_start_color = purple_light.color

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

@export var shadow_energy_start: float = 1.0
@export var shadow_energy_speed: float = 8.

@export var hit_range: float = 30.0
@export var particle_scene: PackedScene

var turn_time: float = 0.0
var side_amount: float = ((turn_amount * 2) / 3) - turn_amount

enum State { PATROL, SUSPICIOUS, LINGER, ALERT }
var state: State = State.PATROL

var suspicious_time: float = 0.0

var suspicious_linger_time: float = 0.0

var last_player_in_sight := true
var alert_move_time: float = 0.0

var pulse_time: float = 0.0
var base_energy: float = shadow_energy_start
var shadow_energy: float = shadow_energy_start

var dead := false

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
	if Engine.is_editor_hint() or !is_instance_valid(player) or dead:
		return
	
	var time_moduluo = fmod(turn_time, PI / 2)
	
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
		var time_scale = 1
		
		if time_moduluo < PI / 4:
			time_scale = 1 - ((time_moduluo / 2) / (PI / 8))
		else:
			time_scale = (((time_moduluo - (PI / 4)) / 2) / (PI / 8))
		turn_time += delta * ((time_scale * 0.5) + 0.5)
	
	var angle = sin(turn_time * turn_speed) * turn_amount
	
	var time_frame = PI / 8
	
	if time_moduluo > time_frame and time_moduluo < time_frame * 3 and state != State.ALERT:
		shadow_energy = shadow_energy_start
	else:
		shadow_energy = 0.0
	
	base_energy = lerp(base_energy, shadow_energy, 1.0 - exp(-shadow_energy_speed * delta))

	var pulse := 0.0
	if shadow_energy > 0.0:
		pulse_time += delta
		pulse = sin(pulse_time * 6.0) * 0.05 + 0.05

	purple_light.energy = base_energy - pulse
	shadow_light.energy = purple_light.energy
	
	purple_light.color = purple_start_color + Color(0, ((sin((pulse_time + PI / 2) * 6) * 0.5) + 0.4), 0)
	shadow_light.color = purple_light.color
	
	if base_energy > 0.05 and state != State.ALERT and !player.in_light and global_position.distance_to(player.global_position) < hit_range and player.dash_time > 0:
		die()
	
	main_light.rotation = deg_to_rad(angle)
	
	if angle > side_amount and angle < -side_amount:
		pupil.play("middle" + ("_alert" if state == State.ALERT else ""))
	elif angle < side_amount:
		pupil.play("right" + ("_alert" if state == State.ALERT else ""))
	else:
		pupil.play("left" + ("_alert" if state == State.ALERT else ""))

func die():
	dead = true
	print("die")
	
	state_sprite.play("none")
	pupil.play("middle")
	
	var color = Color(0.3, 0.3, 0.3)
	
	pupil.modulate = color
	modulate = color
	
	main_light.can_disable = true
	main_light.disable()
	main_light.can_disable = false
	
	var fx = particle_scene.instantiate()
	fx.global_position = player.global_position
	get_tree().current_scene.add_child(fx)
	fx.restart()
	fx.finished.connect(fx.queue_free)
	
	purple_light.energy = 0.0
	shadow_light.energy = 0.0
	
	Global.ScreenShake = 2
	Global.ScreenShakeSpeed = 7
