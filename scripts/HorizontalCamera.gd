extends Camera2D

@export var target_path: NodePath
@export var lookahead_x := 180.0
@export var min_camera_x := 640.0
@export var fixed_y := 360.0
@export var follow_speed := 7.0

var target: Node2D


func _ready() -> void:
	if target_path != NodePath():
		target = get_node_or_null(target_path) as Node2D
	global_position = Vector2(min_camera_x, fixed_y)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var desired_x := maxf(min_camera_x, target.global_position.x + lookahead_x)
	var weight := 1.0 - exp(-follow_speed * delta)
	global_position.x = lerpf(global_position.x, desired_x, weight)
	global_position.y = fixed_y
