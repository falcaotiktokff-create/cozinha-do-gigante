extends CharacterBody2D

signal dash_state_changed(available: bool)
signal died

const BASE_MOVE_SPEED := 360.0
const GROUND_ACCEL := 2800.0
const GROUND_DECEL := 3200.0
const AIR_ACCEL := 2000.0
const AIR_DECEL := 1100.0

const BASE_JUMP_VELOCITY := -620.0
const GRAVITY := 1550.0
const BASE_FALL_GRAVITY_MULT := 1.25
const MAX_FALL_SPEED := 980.0
const JUMP_CUT_MULT := 0.45

const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.10

const BASE_DASH_SPEED := 780.0
const DASH_DURATION := 0.14
const DASH_END_DAMP := 0.55

const COLOR_NORMAL := Color(0.95, 0.42, 0.24, 1.0)
const COLOR_NO_DASH := Color(0.62, 0.34, 0.28, 1.0)
const COLOR_DASHING := Color(1.0, 0.92, 0.45, 1.0)
const COLOR_TRAPPED := Color(1.0, 0.65, 0.18, 1.0)

var facing_dir := 1
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var extra_jumps_remaining := 0
var can_dash := true
var is_dashing := false
var dash_timer := 0.0
var dash_direction := Vector2.RIGHT

var is_locked_in_toaster := false
var toaster_timer := 0.0
var toaster_anchor := Vector2.ZERO
var toaster_launch_velocity := Vector2.ZERO

var invulnerable_timer := 0.0
var last_safe_pos := Vector2.ZERO
var on_hot_surface := false

@onready var shield_rect: ColorRect = $ShieldRect
@onready var body_rect: ColorRect = $BodyRect
@onready var visor_rect: ColorRect = $VisorRect


func _ready() -> void:
	last_safe_pos = global_position
	extra_jumps_remaining = GameState.gelatina_stacks
	GameState.temperos_changed.connect(_on_temperos_changed)
	_update_visuals()
	dash_state_changed.emit(can_dash)


func _on_temperos_changed() -> void:
	if is_on_floor():
		extra_jumps_remaining = GameState.gelatina_stacks
	_update_visuals()


func _physics_process(delta: float) -> void:
	if invulnerable_timer > 0.0:
		invulnerable_timer = maxf(invulnerable_timer - delta, 0.0)

	if is_locked_in_toaster:
		toaster_timer -= delta
		global_position = toaster_anchor
		velocity = Vector2.ZERO
		if toaster_timer <= 0.0:
			is_locked_in_toaster = false
			velocity = toaster_launch_velocity
			facing_dir = 1 if toaster_launch_velocity.x >= 0.0 else -1
			_recharge_air_moves()
		_update_visuals()
		return

	var move_speed := BASE_MOVE_SPEED * (1.0 + 0.20 * float(GameState.pimenta_stacks))
	var jump_velocity := BASE_JUMP_VELOCITY * sqrt(1.0 + 0.20 * float(GameState.fermento_stacks))
	var fall_gravity_mult := maxf(0.55, BASE_FALL_GRAVITY_MULT - 0.22 * float(GameState.fermento_stacks))

	var on_floor := is_on_floor()

	if on_floor:
		coyote_timer = COYOTE_TIME
		extra_jumps_remaining = GameState.gelatina_stacks
		if not on_hot_surface:
			last_safe_pos = global_position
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
		var dash_speed := BASE_DASH_SPEED * (1.0 + 0.20 * float(GameState.pimenta_stacks))
		velocity = dash_direction * dash_speed
		if dash_timer <= 0.0:
			is_dashing = false
			velocity *= DASH_END_DAMP
	else:
		var accel := GROUND_ACCEL if on_floor else AIR_ACCEL
		var decel := GROUND_DECEL if on_floor else AIR_DECEL
		if input_x != 0.0:
			velocity.x = move_toward(velocity.x, input_x * move_speed, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, decel * delta)

		if jump_buffer_timer > 0.0:
			if coyote_timer > 0.0:
				velocity.y = jump_velocity
				jump_buffer_timer = 0.0
				coyote_timer = 0.0
			elif extra_jumps_remaining > 0:
				velocity.y = jump_velocity * 0.94
				extra_jumps_remaining -= 1
				jump_buffer_timer = 0.0

		if Input.is_action_just_released("jump") and velocity.y < 0.0:
			velocity.y *= JUMP_CUT_MULT

		var grav := GRAVITY * (fall_gravity_mult if velocity.y > 0.0 else 1.0)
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

	var dash_speed := BASE_DASH_SPEED * (1.0 + 0.20 * float(GameState.pimenta_stacks))
	dash_direction = dir
	is_dashing = true
	can_dash = false
	dash_timer = DASH_DURATION
	jump_buffer_timer = 0.0
	velocity = dash_direction * dash_speed
	dash_state_changed.emit(false)


func bounce(force_y: float) -> void:
	is_dashing = false
	is_locked_in_toaster = false
	velocity.y = force_y
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	_recharge_air_moves()


func lock_in_toaster(anchor_pos: Vector2, duration: float, launch_vel: Vector2) -> void:
	if is_locked_in_toaster:
		return
	is_dashing = false
	is_locked_in_toaster = true
	toaster_anchor = anchor_pos
	toaster_timer = duration
	toaster_launch_velocity = launch_vel
	velocity = Vector2.ZERO
	global_position = anchor_pos


func trigger_hazard(reason: String, fallback_pos: Vector2 = Vector2.ZERO) -> void:
	if invulnerable_timer > 0.0 and reason == "stove":
		return

	if GameState.consume_shield():
		invulnerable_timer = 1.2
		is_dashing = false
		is_locked_in_toaster = false
		_recharge_air_moves()
		if reason == "abyss":
			var rescue_pos := last_safe_pos if last_safe_pos != Vector2.ZERO else fallback_pos
			global_position = rescue_pos + Vector2(0.0, -32.0)
			velocity = Vector2(0.0, -420.0)
		else:
			velocity = Vector2(-float(facing_dir) * 140.0, -520.0)
		_update_visuals()
		return

	died.emit()


func respawn_at(pos: Vector2) -> void:
	global_position = pos
	last_safe_pos = pos
	velocity = Vector2.ZERO
	is_dashing = false
	is_locked_in_toaster = false
	on_hot_surface = false
	invulnerable_timer = 0.5
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	_recharge_air_moves()
	_update_visuals()


func _recharge_air_moves() -> void:
	extra_jumps_remaining = GameState.gelatina_stacks
	if not can_dash:
		can_dash = true
		dash_state_changed.emit(true)


func _update_visuals() -> void:
	shield_rect.visible = GameState.sal_grosso_charges > 0

	if is_locked_in_toaster:
		body_rect.color = COLOR_TRAPPED
	elif is_dashing:
		body_rect.color = COLOR_DASHING
	elif can_dash:
		body_rect.color = COLOR_NORMAL
	else:
		body_rect.color = COLOR_NO_DASH

	if invulnerable_timer > 0.0:
		body_rect.modulate.a = 0.55 if int(invulnerable_timer * 16.0) % 2 == 0 else 1.0
	else:
		body_rect.modulate.a = 1.0

	if facing_dir >= 0:
		visor_rect.position.x = 4.0
	else:
		visor_rect.position.x = -14.0
