extends AnimatableBody2D

@export var plate_width := 200.0
@export var plate_height := 22.0
@export var max_sink_depth := 44.0
@export var sink_speed := 40.0
@export var float_back_speed := 55.0
@export var max_tilt_degrees := 18.0
@export var bob_amplitude := 4.5
@export var bob_speed := 2.2

var base_position := Vector2.ZERO
var bob_time := 0.0
var bob_phase := 0.0
var sink_offset := 0.0
var impulse_offset := 0.0
var impulse_vel := 0.0

var tracked_player: CharacterBody2D = null

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var rim_rect: ColorRect = $Visual/RimRect
@onready var inner_rect: ColorRect = $Visual/InnerRect
@onready var underside_rect: ColorRect = $Visual/UndersideRect
@onready var weight_area: Area2D = $WeightDetector
@onready var weight_shape: CollisionShape2D = $WeightDetector/CollisionShape2D


func _ready() -> void:
	sync_to_physics = true
	base_position = global_position
	bob_phase = fmod(global_position.x * 0.011, TAU)
	_apply_geometry()
	weight_area.body_entered.connect(_on_weight_entered)
	weight_area.body_exited.connect(_on_weight_exited)


func _apply_geometry() -> void:
	var half_w := plate_width * 0.5

	var col_rect := RectangleShape2D.new()
	col_rect.size = Vector2(plate_width, plate_height)
	collision_shape.shape = col_rect
	collision_shape.position = Vector2(0.0, plate_height * 0.5)

	var det_rect := RectangleShape2D.new()
	det_rect.size = Vector2(plate_width + 6.0, 36.0)
	weight_shape.shape = det_rect
	weight_shape.position = Vector2(0.0, -14.0)

	rim_rect.position = Vector2(-half_w, 0.0)
	rim_rect.size = Vector2(plate_width, plate_height * 0.55)

	inner_rect.position = Vector2(-half_w + 18.0, 3.0)
	inner_rect.size = Vector2(maxf(20.0, plate_width - 36.0), 6.0)

	underside_rect.position = Vector2(-half_w + 14.0, plate_height * 0.55)
	underside_rect.size = Vector2(maxf(20.0, plate_width - 28.0), plate_height * 0.45)


func _physics_process(delta: float) -> void:
	bob_time += delta

	var spring_k := 85.0
	var damping := 10.5
	var accel := -spring_k * impulse_offset - damping * impulse_vel
	impulse_vel += accel * delta
	impulse_offset += impulse_vel * delta
	impulse_offset = clampf(impulse_offset, -18.0, 58.0)

	var bob_y := sin(bob_time * bob_speed + bob_phase) * bob_amplitude
	var target_rot := sin(bob_time * 1.4 + bob_phase) * 0.025

	var player_on_plate := tracked_player != null and is_instance_valid(tracked_player)
	if player_on_plate:
		sink_offset = move_toward(sink_offset, max_sink_depth, sink_speed * delta)
		var half_w := maxf(plate_width * 0.5, 1.0)
		var offset_x := clampf((tracked_player.global_position.x - global_position.x) / half_w, -1.0, 1.0)
		target_rot = offset_x * deg_to_rad(max_tilt_degrees)
	else:
		sink_offset = move_toward(sink_offset, 0.0, float_back_speed * delta)

	var target_y := base_position.y + bob_y + sink_offset + impulse_offset
	var pos_smooth := 1.0 - exp(-12.0 * delta)
	var rot_smooth := 1.0 - exp(-7.5 * delta)

	global_position = Vector2(base_position.x, lerpf(global_position.y, target_y, pos_smooth))
	rotation = lerpf(rotation, target_rot, rot_smooth)


func apply_downward_impulse(strength: float = 280.0) -> void:
	impulse_vel += strength


func _on_weight_entered(body: Node) -> void:
	if body is CharacterBody2D:
		tracked_player = body as CharacterBody2D
		if tracked_player.velocity.y > 120.0:
			apply_downward_impulse(clampf(tracked_player.velocity.y * 0.25, 45.0, 180.0))


func _on_weight_exited(body: Node) -> void:
	if body == tracked_player:
		tracked_player = null
