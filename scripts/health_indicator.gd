@tool
class_name AnimatedTextureRect
extends TextureRect

@export var sprite_frames: SpriteFrames
@export var current_animation: String = "default"

var playing: bool = false
var frame_index: int = 0
var frame_delta: float = 0.0

func _ready() -> void:
	if sprite_frames:
		play(current_animation)

func play(anim_name: String = current_animation) -> void:
	current_animation = anim_name
	_update_texture()

func change_health(health: int):
	if health < int(current_animation):
		$AnimationPlayer.play("take_damage")
	play(str(health))

func _update_texture() -> void:
	if sprite_frames and sprite_frames.has_animation(current_animation):
		texture = sprite_frames.get_frame_texture(current_animation, frame_index)
