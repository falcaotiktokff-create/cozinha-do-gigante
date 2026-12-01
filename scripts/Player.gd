extends CharacterBody2D

signal dash_state_changed(available: bool)

const MOVE_SPEED := 360.0
const GROUND_ACCEL := 2800.0
const GROUND_DECEL := 3200.0
const AIR_ACCEL := 2000.0
const AIR_DECEL := 1100.0

const JUMP_VELOCITY := -620.0
const GRAVITY := 1550.0
const FALL_GRAVITY_MULT := 1.25
const MAX_FALL_SPEED := 980.0
const JUMP_CUT_MULT := 0.45

const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.10

const DASH_SPEED := 780.0
const DASH_DURATION := 0.14
const DASH_END_DAMP := 0.55

const COLOR_NORMAL := Color(0.95, 0.42, 0.24, 1.0)
const COLOR_NO_DASH := Color(0.62, 0.34, 0.28, 1.0)
const COLOR_DASHING := Color(1.0, 0.92, 0.45, 1.0)

var facing_dir := 1
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var can_dash := true
var is_dashing := false
var dash_timer := 0.0
var dash_direction := Vector2.RIGHT

@onready var body_rect: ColorRect = $BodyRect
@onready var visor_rect: ColorRect = $VisorRect


func _ready() -> void:
	_update_visuals()
	dash_state_changed.emit(can_dash)


func _physics_process(delta: float) -> void:
	var on_floor := is_on_floor()

	if on_floor:
		coyote_timer = COYOTE_TIME
		if not can_dash and not is_dashing:
			can_dash = true
			dash_state_changed.emit(true)
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)

	var input_x := Input.get_axis("move_left", "move_right")
	if input_x != 0.0:
		facing_dir = 1 if input_x > 0.0 else -1

	if Input.is_action_just_pressed("dash") and can_dash and not is_dashing:
		_start_dash(input_x)

	if is_dashing:
		dash_timer -= delta
		velocity = dash_direction * DASH_SPEED
		if dash_timer <= 0.0:
			is_dashing = false
			velocity *= DASH_END_DAMP
	else:
		var accel := GROUND_ACCEL if on_floor else AIR_ACCEL
		var decel := GROUND_DECEL if on_floor else AIR_DECEL
		if input_x != 0.0:
			velocity.x = move_toward(velocity.x, input_x * MOVE_SPEED, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, decel * delta)

		if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
			velocity.y = JUMP_VELOCITY
			jump_buffer_timer = 0.0
			coyote_timer = 0.0

		if Input.is_action_just_released("jump") and velocity.y < 0.0:
			velocity.y *= JUMP_CUT_MULT

		var grav := GRAVITY * (FALL_GRAVITY_MULT if velocity.y > 0.0 else 1.0)
		velocity.y = minf(velocity.y + grav * delta, MAX_FALL_SPEED)

	move_and_slide()

	if global_position.x < 24.0:
		global_position.x = 24.0
		velocity.x = maxf(velocity.x, 0.0)

	_update_visuals()


func _start_dash(input_x: float) -> void:
	var input_y := Input.get_axis("move_up", "move_down")
	var dir := Vector2(input_x, input_y)
	if dir.length_squared() < 0.01:
		dir = Vector2(float(facing_dir), 0.0)
	else:
		dir = dir.normalized()

	dash_direction = dir
	is_dashing = true
	can_dash = false
	dash_timer = DASH_DURATION
	jump_buffer_timer = 0.0
	velocity = dash_direction * DASH_SPEED
	dash_state_changed.emit(false)


func _update_visuals() -> void:
	if is_dashing:
		body_rect.color = COLOR_DASHING
	elif can_dash:
		body_rect.color = COLOR_NORMAL
	else:
		body_rect.color = COLOR_NO_DASH

	if facing_dir >= 0:
		visor_rect.position.x = 4.0
	else:
		visor_rect.position.x = -14.0
