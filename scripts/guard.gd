extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = $GuardSprite
@onready var state_sprite: AnimatedSprite2D = $GuardSprite/StateSprite
@onready var player: CharacterBody2D = %Player
@onready var shader := $GuardSprite.material as ShaderMaterial

@onready var lantern_shader := $GuardSprite/StickLantern/Sprite.material as ShaderMaterial
@onready var lantern_sprite: AnimatedSprite2D = $GuardSprite/StickLantern/Sprite
@onready var lantern_body: RigidBody2D = $GuardSprite/StickLantern

@onready var main_light = $GuardSprite/StickLantern/Sprite/MainLight
@onready var purple_light = $GuardSprite/StickLantern/Sprite/MainLight/PurpleLight
@onready var shadow_light = $GuardSprite/StickLantern/Sprite/MainLight/ShadowLight
@onready var purple_start_color = purple_light.color
@onready var angle_occluder = $GuardSprite/StickLantern/Sprite/MainLight/AngleOccluder
@onready var start_light_angle = main_light.angle

@onready var default_color: Color = $GuardSprite/StickLantern/Sprite/MainLight.color

@onready var nav_offset: Node2D = $Offset
@onready var nav_agent: NavigationAgent2D = $Offset/NavigationAgent2D
@onready var patrol_points: Node2D = $PatrolPoints

@export var chase_speed: float = 120.0
@export var speed: float = 60.0
@export var deaccelertion: float = 1500.0

@export var marker_change_distance: float = 10.0

@export var suspicious_length: float = 1.0
@export var suspicious_linger_length: float = 3.0

@export var lose_interest_length: float = 15.0

@export var alert_color: Color = Color.RED
@export var shadow_energy_start: float = 1.0
@export var shadow_energy_speed: float = 8.0

@export var hit_range: float = 30.0

@export var particle_scene: PackedScene

@export var angle_occluder_turn_speed: float = 7.0
@export var alert_flare_speed: float = 10.0

var shadow_energy: float = shadow_energy_start

var is_vulnerable := true

var dead := false

var marker_index: int = 0

var ray_start := Vector2.ZERO
var ray_end := Vector2.ZERO
var is_colliding := false

enum State { PATROL, SUSPICIOUS, ALERT, RECOVERING }
var state: State = State.PATROL

enum SuspiciousState { WAITING, MOVING, LOOKING }
var suspicious_state: SuspiciousState = SuspiciousState.WAITING

var player_in_sight := false
var player_in_line_of_sight := false
var suspicious_time = 0.0
var suspicious_linger_time = 0.0

var looking_for_player := false

var alert_time = 0.0

var last_seen_player := Vector2.ZERO

var can_alert_move := false

var target := global_position

var markers: Array[Vector2] = []

var pulse_time: float = 0.0
var base_energy: float = shadow_energy_start

var angle_occluder_rotation: float = 0.0
var start_angle: float = 0.0
var angle_time: float = 0.0
var target_occluder_height: float = 1.0

var lighting_torch := false
var torch_target := Vector2.ZERO
var torch: Light
var light_time: float = 0.0

var stuck_time: float = 0.2

func _ready() -> void:
	state_sprite.play("none")
	shader.set_shader_parameter("amount", 0.0)
	lantern_shader.set_shader_parameter("off", false)
	
	if patrol_points == null:
		return
	for child in patrol_points.get_children():
		if child is Marker2D:
			markers.append(child.global_position)
	patrol_points.queue_free()
	
	Events.torch_snuffed.connect(_on_torch_snuffed)
	
	velocity = Vector2.LEFT * 100
	_turn_animation()
	velocity = Vector2.ZERO
	
	sprite.time = 0.01
	angle_time = 0.0

func _physics_process(delta: float) -> void:
	if !is_instance_valid(player) or dead:
		_stop_animation()
		return
	
	Global.GuardState = str(nav_agent.is_navigation_finished())
	
	$Marker.global_position = nav_agent.target_position
	$Marker2.global_position = target
	
	target = global_position
	
	if state == State.PATROL:
		if lighting_torch:
			target = torch_target
			if global_position.distance_to(torch_target) < marker_change_distance:
				light_time -= delta
				if light_time < 0.0:
					torch.enable()
					lighting_torch = false
			else:
				light_time = 0.5
		else:
			if markers.size() != 0:
				target = markers[marker_index]
			
				if global_position.distance_to(markers[marker_index]) < marker_change_distance:
					if markers.size() > 1:
						marker_index += 1
						if marker_index == markers.size():
							marker_index = 0
	elif state == State.SUSPICIOUS:
		if suspicious_state == SuspiciousState.WAITING:
			if !player_in_sight:
				suspicious_state = SuspiciousState.MOVING
		else:
			if suspicious_state == SuspiciousState.MOVING:
				target = last_seen_player
				
				if nav_agent.is_navigation_finished():
					stuck_time -= delta
				else:
					stuck_time = 0.2
				
				if global_position.distance_to(last_seen_player) < 10 or stuck_time < 0.0:
					suspicious_state = SuspiciousState.LOOKING
					suspicious_linger_time = suspicious_linger_length
			if player_in_sight:
				change_state(State.SUSPICIOUS)
	elif state == State.ALERT and can_alert_move:
		if global_position.distance_to(player.global_position) > 20:
			target = last_seen_player
			
			if global_position.distance_to(target) < 20 and not player_in_line_of_sight:
				change_state(State.SUSPICIOUS)
				looking_for_player = true
				print("reset")
			
			if not player_in_sight:
				alert_time += delta
			if alert_time > lose_interest_length:
				change_state(State.RECOVERING)
				get_tree().create_timer(1.5).timeout.connect(func(): if not dead:change_state(State.PATROL))
		else:
			if !is_instance_valid(player):
				return
			player.take_damage(1)
			player.velocity = (player.global_position - global_position).normalized() * 400
			change_state(State.RECOVERING)
			get_tree().create_timer(1.5).timeout.connect(func(): if not dead:change_state(State.SUSPICIOUS))
	
	# For controlling guard
	#move_dir = Vector2(Input.get_axis("move_left", "move_right"),
	#Input.get_axis("move_up", "move_down")) 
	
	var next_path_pos: Vector2 = nav_agent.get_next_path_position()
	var move_dir: Vector2 = Vector2.ZERO if nav_agent.is_navigation_finished() else nav_offset.global_position.direction_to(next_path_pos)
	
	if move_dir != Vector2.ZERO:
		velocity = (speed if state != State.ALERT else chase_speed) * move_dir.normalized()
	else:
		velocity.x = move_toward(velocity.x, 0, delta * deaccelertion)
		velocity.y = move_toward(velocity.y, 0, delta * deaccelertion)
	
	move_and_slide()
	_turn_animation()
	
	if velocity == Vector2.ZERO:
		_stop_animation()
	else:
		_start_animation()
	
	base_energy = lerp(base_energy, shadow_energy, 1.0 - exp(-shadow_energy_speed * delta))

	var pulse := 0.0
	if shadow_energy > 0.0:
		pulse_time += delta
		pulse = sin(pulse_time * 6.0) * 0.05 + 0.05

	purple_light.energy = base_energy - pulse
	shadow_light.energy = purple_light.energy
	
	purple_light.color = purple_start_color + Color(0, ((sin((pulse_time + PI / 2) * 6) * 0.5) + 0.4), 0)
	shadow_light.color = purple_light.color
	
	if angle_time > 0.0:
		angle_time -= delta
	
	main_light.rotation = lerp_angle(deg_to_rad(angle_occluder_rotation), start_angle, angle_time)
	
	angle_occluder.scale.y = lerp(angle_occluder.scale.y, target_occluder_height, delta * alert_flare_speed)
	
	main_light.angle = start_light_angle * (2 - angle_occluder.scale.y)
	
	var old_player_in_sight = player_in_sight
	_look_for_player()
	
	if state == State.PATROL:
		var facing_away = false
		
		if sprite.animation.contains("left") and player.global_position.x > global_position.x:
			facing_away = true
		elif sprite.animation.contains("right") and player.global_position.x < global_position.x:
			facing_away = true
		elif sprite.animation.contains("down") and player.global_position.y < global_position.y:
			facing_away = true
		elif sprite.animation.contains("up") and player.global_position.y > global_position.y:
			facing_away = true
		
		if player_in_sight and state == State.PATROL and suspicious_linger_time <= 0 and !facing_away:
			change_state(State.SUSPICIOUS)
	elif state == State.SUSPICIOUS:
		if looking_for_player and player_in_line_of_sight:
			change_state(State.ALERT)
			
			Global.ScreenShake = 1.5
			Global.ScreenShakeSpeed = 14
			can_alert_move = true 
		
		if player_in_sight:
			suspicious_time -= delta
			last_seen_player = player.global_position
			
			if suspicious_time <= 0:
				change_state(State.ALERT)
				
				Global.ScreenShake = 1.5
				Global.ScreenShakeSpeed = 14
		else:
			if suspicious_state == SuspiciousState.LOOKING:
				if suspicious_linger_time > 0:
					suspicious_linger_time -= delta
					state_sprite.modulate = Color(1, 1, 1, clamp(suspicious_linger_time, 0, 1))
				else:
					change_state(State.PATROL)
	elif state == State.RECOVERING and player_in_sight:
		last_seen_player = player.global_position
	elif state == State.ALERT and player_in_line_of_sight:
		last_seen_player = player.global_position

func _on_torch_snuffed(light: Light):
	if light.can_enable:
		lighting_torch = true
		torch_target = light.global_position + Vector2(0, 40)
		torch = light
	else:
		change_state(State.SUSPICIOUS)
		last_seen_player = light.global_position + Vector2(0, 40)

func _start_animation():
	sprite.speed_scale = 1.0
	lantern_sprite.speed_scale = 1.0
	#print("start")
	
func _stop_animation():
	sprite.speed_scale = 0.0
	sprite.frame = 0
	lantern_sprite.speed_scale = 0.0
	lantern_sprite.frame = 0
	#print("stop")

func change_state(new_state: State):
	if !is_instance_valid(player) or dead:
		return
	
	looking_for_player = false
	
	if new_state == State.PATROL:
		state_sprite.play("none")
		shader.set_shader_parameter("amount", 0.0)
	elif new_state == State.SUSPICIOUS:
		state_sprite.play("suspicious")
		if state != State.SUSPICIOUS:
			suspicious_time = 1
		suspicious_state = SuspiciousState.WAITING
		
		velocity = player.global_position - global_position
		_turn_animation()
		velocity = Vector2.ZERO
		shader.set_shader_parameter("amount", 0.0)
	elif new_state == State.ALERT:
		state_sprite.play("alert")
		
		target_occluder_height = 0.4
		
		main_light.color = default_color.lerp(Color.RED, 0.5)
		main_light.get_child(0).color = main_light.color
		
		shader.set_shader_parameter("amount", 1.0)
		
		can_alert_move = false 
		get_tree().create_timer(0.5).timeout.connect(func(): 
			can_alert_move = true 
			)
			
		shadow_energy = 0.0
		is_vulnerable = false
		alert_time = 0.0
	elif new_state == State.RECOVERING:
		state_sprite.play("none")
	if new_state != State.ALERT and new_state != State.RECOVERING:
		target_occluder_height = 1.0
		
		if shadow_energy == 0.0:
			pulse_time = 0.0
		
		shadow_energy = shadow_energy_start
		if !is_vulnerable:
			get_tree().create_timer(1).timeout.connect(func(): is_vulnerable = true)
	
	if new_state != State.ALERT:
		main_light.color = default_color
		main_light.get_child(0).color = main_light.color
	
	state_sprite.modulate = Color(1, 1, 1, 1)
	state = new_state

func _turn_animation():
	if velocity != Vector2.ZERO:
		var previous_angle = angle_occluder_rotation
		if abs(velocity.x) >= abs(velocity.y):
			if velocity.x > 0:
				sprite.play("right_walk")
				angle_occluder_rotation = -89
			else:
				sprite.play("left_walk")
				angle_occluder_rotation = 89
		else:
			if velocity.y > 0:
				sprite.play("down_walk")
				angle_occluder_rotation = 0
			else:
				sprite.play("up_walk")
				angle_occluder_rotation = 180
		if previous_angle != angle_occluder_rotation:
			angle_time = 0.3
			start_angle = main_light.rotation

func _look_for_player():
	var origin = global_position + nav_offset.position
	var player_position = player.global_position + Vector2(0, 17)
	var end = player_position + (origin.direction_to(player_position) * 64.0)
	
	var space_state = get_world_2d().direct_space_state
	
	var query = PhysicsRayQueryParameters2D.create(origin, end)
	query.collision_mask = 0xFFFFFFFF ^ (1 << 2) ^ (1 << 3)
	
	var result = space_state.intersect_ray(query)
	
	ray_start = origin
	ray_end = end
	
	if result:
		ray_end = result.position
		is_colliding = result.collider.name == "LightHitbox" || result.collider.name == "Player"
	else:
		is_colliding = false
		
	 #and player.light_manager.lights.has($GuardSprite/MainLight)
	if is_colliding:
		player_in_line_of_sight = true
	else:
		player_in_line_of_sight = false
		
	if is_colliding and player.in_light:
		player_in_sight = true
		if player.light_manager.in_alert_light and state != State.ALERT and state != State.RECOVERING and main_light.in_light:
			change_state(State.ALERT)
	else:
		player_in_sight = false
	
	if is_colliding and !player.in_light and is_vulnerable and global_position.distance_to(player.global_position) < hit_range and player.dash_time > 0:
		die()
	
	if player.light_manager.show_debug_lines:
		queue_redraw()
		nav_agent.debug_enabled = true

func die():
	dead = true
	print("die")
	
	state_sprite.play("none")
	shader.set_shader_parameter("amount", 0.0)
	
	sprite.modulate = Color.GRAY
	
	var fx = particle_scene.instantiate()
	fx.global_position = player.global_position
	get_tree().current_scene.add_child(fx)
	fx.restart()
	fx.finished.connect(fx.queue_free)
	
	lantern_body.reparent(get_parent())
	lantern_body.detach(player)
	
	main_light.can_disable = true
	
	purple_light.energy = 0.0
	shadow_light.energy = 0.0
	
	Global.ScreenShake = 2
	Global.ScreenShakeSpeed = 7
	
	if player.dash_direction.x < 0:
		sprite.play("left_dead")
	else:
		sprite.play("right_dead")
	
	$GuardLightHitbox/GuardCollider.disabled = true
	$FeetCollider.disabled = true
	$GuardSprite/LightOccluder2D.visible = false

func _draw() -> void:
	if player.light_manager.show_debug_lines and not dead:
		var color = Color.BLUE if is_colliding else Color.ORANGE
		color = Color.PURPLE if player.in_light and player.light_manager.in_alert_light else color
		
		draw_line(to_local(ray_start), to_local(ray_end), color, 2.0)
		if is_colliding:
			draw_circle(to_local(ray_end), 4.0, Color.GREEN if player_in_sight else Color.YELLOW)

func _on_main_light_disabled() -> void:
	lantern_shader.set_shader_parameter("off", true)

func _on_main_light_light_enabled() -> void:
	lantern_shader.set_shader_parameter("off", false)

func _on_timer_timeout() -> void:
	if target:
		nav_agent.target_position = target + nav_offset.position
