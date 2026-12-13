extends CharacterBody2D

@export var speed: float = 150.0
@export var target: Node2D

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D

func _ready() -> void:
	target = %Player
	call_deferred("actor_setup")

func actor_setup() -> void:
	await get_tree().physics_frame
	if target:
		nav_agent.target_position = target.global_position

func _physics_process(_delta: float) -> void:
	if nav_agent.is_navigation_finished():
		return

	var next_path_pos: Vector2 = nav_agent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_path_pos)
	velocity = direction * speed
	move_and_slide()

func _on_timer_timeout() -> void:
	if target and target.light_manager.show_debug_lines:
		nav_agent.target_position = target.global_position
