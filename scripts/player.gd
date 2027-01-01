extends CharacterBody2D
class_name Player

#signal died

@onready var player_sprite: AnimatedSprite2D = $PlayerSprite
@onready var shader := $PlayerSprite.material as ShaderMaterial
@onready var dash_image := $DashImage

@export var light_manager: LightManager

@export var in_dark_speed: float = 100.0
@export var in_light_speed: float = 60.0
@export var stagger_speed: float = 10.0
@export var deaccelertion: float = 1500.0

@export var dash_length: float = 0.225
@export var dash_cooldown_length: float = 0.2
@export var dash_speed: float = 500.0
@export var stagger_length: float = 0.5
@export var after_image_fade_speed: float = 1.0

@export var health: int = 3

@export var iframe_length: float = 1.5

@onready var speed: float = in_dark_speed

@export var simplification_epsilon: float = 0.0

var dash_time: float = 0.0
var stagger_time: float = 0.0

var dash_cooldown_time: float = 0.0
var dash_direction := Vector2.ZERO

var in_light := false
var dash_collision_mask: int = (1 << 0) | (1 << 4)

var old_move_dir := Vector2.ZERO

var iframe_time = 0.0

func _ready() -> void:
	player_sprite.play("down_idle")
	shader.set_shader_parameter("light_amount", 0.3)
	shader.set_shader_parameter("alpha_amount", 1.0)
	shader.set_shader_parameter("squint", false)
	generate_occluder()
	
func generate_occluder() -> void:
	if not player_sprite.sprite_frames.get_frame_texture(player_sprite.animation, player_sprite.frame):
		return

	var image: Image = player_sprite.sprite_frames.get_frame_texture(player_sprite.animation, player_sprite.frame).get_image()
	var bitmap := BitMap.new()
	bitmap.create_from_image_alpha(image)

	var rect := Rect2(Vector2.ZERO, bitmap.get_size())
	var polygons: Array[PackedVector2Array] = bitmap.opaque_to_polygons(rect, simplification_epsilon)

	for poly in polygons:
		if player_sprite.centered:
			var offset_poly := PackedVector2Array()
			var half_size := Vector2(bitmap.get_size()) / 2.0
			for point in poly:
				offset_poly.append((point - half_size) * 2)
			poly = offset_poly

		var occluder_poly := OccluderPolygon2D.new()
		occluder_poly.polygon = poly
		#occluder_poly.cull_mode = OccluderPolygon2D.CULL_COUNTER_CLOCKWISE
		

		var occluder_node := $LightOccluder2D
		occluder_node.occluder = occluder_poly

func take_damage(amount: int):
	if iframe_time > 0:
		return
	
	Global.ScreenShake = 2
	Global.ScreenShakeSpeed = 14
	health -= amount
	Global.Command.health_indicator.change_health(health)
	iframe_time = iframe_length
	shader.set_shader_parameter("alpha_amount", 0.5)
	if health <= 0:
		queue_free()
		get_tree().create_timer(1).timeout.connect(SceneManager.reload_level)

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("quit"):
		get_tree().quit()
	if Input.is_action_just_pressed("restart"):
		#get_tree().reload_current_scene()
		SceneManager.reload_level()
	if Input.is_action_just_pressed("previous_level"):
		SceneManager.previous_level()
	if Input.is_action_just_pressed("next_level"):
		SceneManager.next_level()
	
	Global.Health = "Health: " + str(health)

func _physics_process(delta: float) -> void:
	var move_dir = Vector2(Input.get_axis("move_left", "move_right"),
	Input.get_axis("move_up", "move_down")) 
	
	if SceneManager.is_transitioning:
		move_dir = Vector2.ZERO
	
	# for disabling player movement
	#if light_manager.show_debug_lines:
		#move_dir = Vector2.ZERO
	
	if move_dir != Vector2.ZERO:
		if velocity.length() > speed:
			velocity.x = move_toward(velocity.x, speed * move_dir.normalized().x, delta * deaccelertion)
			velocity.y = move_toward(velocity.y, speed * move_dir.normalized().y, delta * deaccelertion)
		else:
			velocity = speed * move_dir.normalized()
	else:
		velocity.x = move_toward(velocity.x, 0, delta * deaccelertion)
		velocity.y = move_toward(velocity.y, 0, delta * deaccelertion)
	
	if move_dir != Vector2.ZERO and !light_manager.in_light and dash_time <= 0 and dash_cooldown_time <= 0:
		var dash_position = move_dir.normalized() * dash_speed * dash_length
		
		dash_image.global_position = _dash_cast(global_position + dash_position + Vector2(0, 17)) - Vector2(0, 17)
		
		if dash_image.global_position.distance_to(global_position) > 10:
			if light_manager.check_dash_position(dash_image.global_position):
				dash_image.color_initial_ramp.set_color(0, Color.RED)
			else:
				dash_image.color_initial_ramp.set_color(0, Color.WHITE)
			
			dash_image.emitting = true
			
			if velocity == Vector2.ZERO:
				velocity = move_dir
				_turn_animation(false)
				velocity = Vector2.ZERO
		else:
			dash_image.emitting = false
	else:
		dash_image.emitting = false
	
	if Input.is_action_just_pressed("dash") and !light_manager.in_light and dash_time <= 0 and dash_cooldown_time <= 0:
		dash_time = dash_length
		if move_dir != Vector2.ZERO:
			dash_direction = move_dir.normalized()
		else:
			dash_direction = old_move_dir.normalized()
		
		velocity = dash_direction * dash_speed
		
		_dash_animation()
		
		var after_image = Sprite2D.new()
		
		after_image.texture = player_sprite.sprite_frames.get_frame_texture(player_sprite.animation, player_sprite.frame)
		
		after_image.transform = player_sprite.transform
		after_image.global_position = global_position
		after_image.self_modulate = Color(0.5, 0.5, 0.5, 1.0)
		
		var tween = create_tween()
		tween.tween_property(after_image, "modulate:a", 0.0, 0.5)
		
		tween.tween_callback(after_image.queue_free)
		
		get_tree().current_scene.add_child(after_image)
		
		$DashTrail.emitting = true
	
	if dash_time > 0:
		if velocity == Vector2.ZERO:
			dash_time = 0;
		velocity = dash_direction * dash_speed
		dash_time -= delta
		if dash_time <= 0:
			$DashTrail.emitting = false
			if light_manager.in_light:
				_on_light_manager_player_in_light()
				stagger_time = stagger_length
				player_sprite.speed_scale = stagger_speed / in_dark_speed
			else:
				_on_light_manager_player_in_dark()
			velocity = speed * move_dir.normalized()
			dash_cooldown_time = dash_cooldown_length
	else:
		_turn_animation(false)
	
	if stagger_time > 0:
		speed = stagger_speed
		stagger_time -= delta
		if stagger_time <= 0:
			if light_manager.in_light:
				speed = in_light_speed
				player_sprite.speed_scale = in_light_speed / in_dark_speed
			else:
				speed = in_dark_speed
				player_sprite.speed_scale = 1.0
	
	if dash_cooldown_time > 0:
		dash_cooldown_time -= delta
	
	if iframe_time > 0:
		iframe_time -= delta
		if iframe_time <= 0:
			shader.set_shader_parameter("alpha_amount", 1.0)
	
	move_and_slide()
	
	if move_dir != Vector2.ZERO:
		old_move_dir = move_dir

func _dash_cast(end: Vector2):
	var origin = global_position + Vector2(0, 17)
	
	var space_state = get_world_2d().direct_space_state
	
	var query = PhysicsRayQueryParameters2D.create(origin, end)
	query.collision_mask = dash_collision_mask
	
	var result = space_state.intersect_ray(query)
	
	if result:
		return result.position - (origin.direction_to(result.position) * 12.0)
	else:
		return end

func _dash_animation():
	if player_sprite.animation.contains("right"):
		player_sprite.play("right_dash")
	if player_sprite.animation.contains("left"):
		player_sprite.play("left_dash")
	if player_sprite.animation.contains("down"):
		player_sprite.play("down_dash")
	if player_sprite.animation.contains("up"):
		player_sprite.play("up_dash")

func _turn_animation(turn: bool):
	if velocity != Vector2.ZERO:
		if abs(velocity.x) >= abs(velocity.y):
			if velocity.x > 0:
				if player_sprite.animation.contains("left"):
					player_sprite.play("turn_right")
				elif !player_sprite.animation.contains("turn")  or turn:
					player_sprite.play("right_walk")
			else:
				if player_sprite.animation.contains("right"):
					player_sprite.play("turn_left")
				elif !player_sprite.animation.contains("turn") or turn:
					player_sprite.play("left_walk")
		else:
			if velocity.y > 0:
				player_sprite.play("down_walk")
			else:
				player_sprite.play("up_walk")
	else:
		if !player_sprite.animation.contains("idle"):
			if player_sprite.animation.contains("right"):
				player_sprite.play("right_idle")
			if player_sprite.animation.contains("left"):
				player_sprite.play("left_idle")
			if player_sprite.animation.contains("down"):
				player_sprite.play("down_idle")
			if player_sprite.animation.contains("up"):
				player_sprite.play("up_idle")

func _on_player_sprite_animation_looped() -> void:
	var finished_animation = player_sprite.animation
	if finished_animation.contains("turn"):
		_turn_animation(true)

func _on_light_manager_player_in_light() -> void:
	#return
	if dash_time <= 0 and !in_light:
		in_light = true
		#$PlayerSprite.self_modulate = Color(1, 0, 0)
		shader.set_shader_parameter("light_amount", 1.0)
		shader.set_shader_parameter("squint", true)
		player_sprite.speed_scale = in_light_speed / in_dark_speed
		speed = in_light_speed

func _on_light_manager_player_in_dark() -> void:
	if dash_time <= 0 and in_light:
		in_light = false
		#$PlayerSprite.self_modulate = Color(1, 1, 1)
		shader.set_shader_parameter("light_amount", 0.3)
		shader.set_shader_parameter("squint", false)
		player_sprite.speed_scale = 1.0
		speed = in_dark_speed

func _on_player_sprite_frame_changed() -> void:
	generate_occluder()

func _on_player_sprite_animation_changed() -> void:
	_on_player_sprite_frame_changed()
