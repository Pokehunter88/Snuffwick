extends PointLight2D
class_name Light
signal disabled
signal light_enabled

@onready var shader: ShaderMaterial = null

@export var radius: float = 120.0
@export var alert_radius: float = 80.0
@export var is_object: bool = true
@export var can_disable: bool = true
@export var can_enable: bool = true
@export var angle: float = 0.0

var in_light := false

func _ready() -> void:
	$ObjectLight.color = color
	
	shader = get_parent().material as ShaderMaterial

func enable():
	enabled = true
	$ObjectLight.enabled = true
	if is_object:
		get_parent().frame = 0
	light_enabled.emit()

func disable():
	if can_disable and enabled:
		enabled = false
		$ObjectLight.enabled = false
		if is_object:
			if get_parent().hframes > 1:
				get_parent().frame = 1
			
		Events.torch_snuffed.emit(self)
		
		disabled.emit()
