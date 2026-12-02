extends CharacterBody2D

signal dash_state_changed(available: bool)
signal died

const MOVE_SPEED := 360.0
const GROUND_ACCEL := 2800.0
const GROUND_DECEL := 3200.0
const AIR_ACCEL := 2000.0
const AIR_DECEL := 1100.0

const JUMP_VELOCITY := -620.0
const DOUBLE_JUMP_VELOCITY := -600.0
const GRAVITY := 1550.0
const FALL_GRAVITY_MULT := 1.25
const MAX_FALL_SPEED := 980.0
const JUMP_CUT_MULT := 0.45

const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.10

const DASH_SPEED := 780.0
const DASH_DURATION := 0.14
const SUPER_DASH_SPEED := 1080.0
const SUPER_DASH_DURATION := 0.22
const DASH_END_DAMP := 0.55

const COLOR_DASHING := Color(1.0, 0.92, 0.45, 1.0)
const COLOR_SUPER_DASH := Color(1.0, 0.24, 0.12, 1.0)
const COLOR_TRAPPED := Color(1.0, 0.65, 0.18, 1.0)
const COLOR_BADGE_GELATINA := Color(0.92, 0.32, 0.72, 1.0)
const COLOR_BADGE_PIMENTA := Color(0.96, 0.22, 0.14, 1.0)

var skin_color_normal := Color(0.24, 0.56, 0.96, 1.0)
var skin_color_no_dash := Color(0.16, 0.36, 0.64, 1.0)

var facing_dir := 1
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var extra_jumps_remaining := 0
var can_dash := true
var is_dashing := false
var dash_timer := 0.0
var dash_direction := Vector2.RIGHT
var current_dash_speed := DASH_SPEED

var is_locked_in_toaster := false
var toaster_timer := 0.0
var toaster_anchor := Vector2.ZERO
var toaster_launch_velocity := Vector2.ZERO

var on_hot_surface := false

@onready var body_rect: ColorRect = $BodyRect
@onready var visor_rect: ColorRect = $VisorRect
@onready var equip_badge: ColorRect = $EquipBadgeRect


func _ready() -> void:
	extra_jumps_remaining = 1 if GameState.has_double_jump() else 0
	GameState.equipment_changed.connect(_on_equipment_changed)
	SaveManager.skin_changed.connect(_on_skin_changed)
	_apply_equipped_skin()
	_update_visuals()
	dash_state_changed.emit(can_dash)


func _apply_equipped_skin() -> void:
	var skin := SaveManager.get_equipped_skin_data()
	skin_color_normal = skin["color"]
	skin_color_no_dash = skin["no_dash_color"]


func _on_skin_changed(_skin_id: String) -> void:
	_apply_equipped_skin()
	_update_visuals()


func _on_equipment_changed(_equipment_id: String) -> void:
	extra_jumps_remaining = 1 if GameState.has_double_jump() else 0
	_update_visuals()


func _physics_process(delta: float) -> void:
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

	var on_floor := is_on_floor()

	if on_floor:
		coyote_timer = COYOTE_TIME
		extra_jumps_remaining = 1 if GameState.has_double_jump() else 0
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
		velocity = dash_direction * current_dash_speed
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

		if jump_buffer_timer > 0.0:
			if coyote_timer > 0.0:
				velocity.y = JUMP_VELOCITY
				jump_buffer_timer = 0.0
				coyote_timer = 0.0
			elif extra_jumps_remaining > 0:
				velocity.y = DOUBLE_JUMP_VELOCITY
				extra_jumps_remaining -= 1
				jump_buffer_timer = 0.0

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

	var is_super := GameState.has_super_dash()
	current_dash_speed = SUPER_DASH_SPEED if is_super else DASH_SPEED
	dash_timer = SUPER_DASH_DURATION if is_super else DASH_DURATION
	dash_direction = dir
	is_dashing = true
	can_dash = false
	jump_buffer_timer = 0.0
	velocity = dash_direction * current_dash_speed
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


func trigger_hazard(_reason: String, _fallback_pos: Vector2 = Vector2.ZERO) -> void:
	died.emit()


func respawn_at(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	is_dashing = false
	is_locked_in_toaster = false
	on_hot_surface = false
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	_recharge_air_moves()
	_update_visuals()


func _recharge_air_moves() -> void:
	extra_jumps_remaining = 1 if GameState.has_double_jump() else 0
	if not can_dash:
		can_dash = true
		dash_state_changed.emit(true)


func _update_visuals() -> void:
	if GameState.has_double_jump():
		equip_badge.visible = true
		equip_badge.color = COLOR_BADGE_GELATINA
	elif GameState.has_super_dash():
		equip_badge.visible = true
		equip_badge.color = COLOR_BADGE_PIMENTA
	else:
		equip_badge.visible = false

	if is_locked_in_toaster:
		body_rect.color = COLOR_TRAPPED
	elif is_dashing:
		body_rect.color = COLOR_SUPER_DASH if GameState.has_super_dash() else COLOR_DASHING
	elif can_dash:
		body_rect.color = skin_color_normal
	else:
		body_rect.color = skin_color_no_dash

	if facing_dir >= 0:
		visor_rect.position.x = 4.0
		equip_badge.position.x = -22.0
	else:
		visor_rect.position.x = -14.0
		equip_badge.position.x = 14.0
