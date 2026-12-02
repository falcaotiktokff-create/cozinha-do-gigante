extends Camera2D

@export var target_path: NodePath = NodePath("../Player")
@export var lookahead_x := 180.0
@export var min_camera_x := 640.0
@export var fixed_y := 360.0
@export var follow_speed := 7.0

var target: Node2D
var shake_timer := 0.0
var shake_duration := 0.0
var shake_intensity := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	enabled = true
	make_current()
	_resolve_target()
	global_position = Vector2(min_camera_x, fixed_y)


func _resolve_target() -> void:
	if target != null and is_instance_valid(target):
		return
	if target_path != NodePath():
		target = get_node_or_null(target_path) as Node2D
	if target == null and get_parent() != null:
		target = get_parent().get_node_or_null("Player") as Node2D


func shake(intensity: float = 8.0, duration: float = 0.18) -> void:
	shake_intensity = maxf(shake_intensity, intensity)
	shake_duration = maxf(duration, 0.01)
	shake_timer = shake_duration


func _physics_process(delta: float) -> void:
	_resolve_target()
	if target != null:
		var desired_x := maxf(min_camera_x, target.global_position.x + lookahead_x)
		var weight := 1.0 - exp(-follow_speed * delta)
		global_position.x = lerpf(global_position.x, desired_x, weight)
		global_position.y = fixed_y

	if shake_timer > 0.0:
		shake_timer = maxf(shake_timer - delta, 0.0)
		var factor := shake_timer / shake_duration
		var amp := shake_intensity * factor
		offset = Vector2(rng.randf_range(-amp, amp), rng.randf_range(-amp, amp))
		if shake_timer <= 0.0:
			offset = Vector2.ZERO
			shake_intensity = 0.0
