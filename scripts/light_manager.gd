extends Node2D
class_name LightManager

signal player_in_light
signal player_in_dark

@onready var light_sources := get_tree().get_nodes_in_group("light_sources")

@export var interact_distance: float = 40.0
@export var light_close_distance: float = 8.0

var show_debug_lines := false

var ray_start := []
var ray_end := []
var is_colliding := []

var in_light := false
var in_alert_light := false

var collision_mask: int = (1 << 0) | (1 << 1) | (1 << 2)
var dash_collision_mask: int = (1 << 0) | (1 << 5) | (1 << 2)

func _process(_delta: float) -> void:
	var currently_in_light := false
	
	ray_start = []
	ray_end = []
	is_colliding = []
	in_alert_light = false
	
	#lights = []
	for light_source in light_sources:
		var origin = light_source.global_position
		var end = global_position + Vector2(0, 17)
		
		var distance = origin.distance_to(end)
		
		if distance > light_source.radius or !light_source.enabled or !light_source.is_visible_in_tree():
			light_source.in_light = false
			continue
		
		if distance < interact_distance:
			_check_interact(light_source)
			if light_source.shader != null and light_source.can_disable and light_source.enabled:
				light_source.shader.set_shader_parameter("type", 1)
		else:
			if light_source.shader != null and light_source.can_disable:
				light_source.shader.set_shader_parameter("type", 0)
		
		var space_state = get_world_2d().direct_space_state
		ray_start.append(origin)
		
		var query = PhysicsRayQueryParameters2D.create(origin, end)
		query.hit_from_inside = true
		query.collision_mask = collision_mask
		
		var result = space_state.intersect_ray(query)
		
		var angle_allowed = true
		
		if light_source.angle != 0:
			var angle = rad_to_deg(angle_difference(light_source.global_position.angle_to_point(result.position), light_source.global_rotation + PI / 2))
			var angle_radius = light_source.angle / 2
			
			if angle <  -angle_radius or angle > angle_radius:
				angle_allowed = false
		
		if (result and angle_allowed) or distance < light_close_distance:
			ray_end.append(result.position)
			
			var hit_player = result.collider.name == "LightHitbox" or result.collider.name == "Player"
			
			currently_in_light = currently_in_light or hit_player
			#lights.append(light_source)
			is_colliding.append(hit_player)
			
			in_alert_light = in_alert_light or (distance < light_source.alert_radius and hit_player)
			light_source.in_light = hit_player
		else:
			ray_end.append(end)
			is_colliding.append(false)
			light_source.in_light = false
	
	if currently_in_light and !in_light:
		player_in_light.emit()
	elif !currently_in_light and in_light:
		player_in_dark.emit()
	
	in_light = currently_in_light
	
	if Input.is_action_just_pressed("debug"):
		show_debug_lines = !show_debug_lines
		queue_redraw()
	if show_debug_lines:
		queue_redraw()

func check_dash_position(dash_position: Vector2):
	var currently_in_light := false
	
	for light_source in light_sources:
		var origin = light_source.global_position
		var end = dash_position + Vector2(0, 17)
		
		var distance = origin.distance_to(end)
		
		if distance > light_source.radius or !light_source.enabled or !light_source.is_visible_in_tree():
			continue
		
		var space_state = get_world_2d().direct_space_state
		
		var query = PhysicsRayQueryParameters2D.create(origin, end)
		query.hit_from_inside = true
		query.collision_mask = dash_collision_mask
		
		var result = space_state.intersect_ray(query)
		
		var angle_allowed = true
		
		if result and light_source.angle != 0:
			var angle = rad_to_deg(angle_difference(light_source.global_position.angle_to_point(result.position), light_source.global_rotation + PI / 2))
			var angle_radius = light_source.angle / 2
			
			if angle <  -angle_radius or angle > angle_radius:
				angle_allowed = false
		
		if result and angle_allowed:
			currently_in_light = currently_in_light or (result.collider.name == "LightHitbox"  or result.collider.name == "Player")
	
	return currently_in_light

func _check_interact(light_source: PointLight2D):
	if Input.is_action_just_pressed("interact"):
		light_source.disable()
		if light_source.shader != null and light_source.can_disable:
			light_source.shader.set_shader_parameter("type", 0)
			get_parent().stagger_time = 0.01

func _draw() -> void:
	if show_debug_lines:
		for i in ray_start.size():
			var local_start = to_local(ray_start[i])
			var local_end = to_local(ray_end[i])
			var color = Color.GREEN if is_colliding[i] else Color.RED
			
			draw_line(local_start, local_end, color, 2.0)
			if is_colliding[i]:
				draw_circle(local_end, 4.0, Color.YELLOW)
