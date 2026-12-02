extends CharacterBody2D

signal dash_state_changed(available: bool)
signal died

enum State {
	IDLE,
	WALK,
	SPRINT,
	CROUCH,
	JUMP,
	FALL,
	DASH
}

const STATE_ANIM_NAMES := {
	State.IDLE: "idle",
	State.WALK: "walk",
	State.SPRINT: "sprint",
	State.CROUCH: "crouch",
	State.JUMP: "jump",
	State.FALL: "fall",
	State.DASH: "dash"
}

const WALK_SPEED := 320.0
const SPRINT_SPEED := 480.0
const CROUCH_SPEED := 135.0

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

const STAND_COLLISION_SIZE := Vector2(32.0, 48.0)
const STAND_COLLISION_POS := Vector2(0.0, 0.0)
const CROUCH_COLLISION_SIZE := Vector2(32.0, 24.0)
const CROUCH_COLLISION_POS := Vector2(0.0, 12.0)

const COLOR_DASHING := Color(1.0, 0.94, 0.65, 1.0)
const COLOR_SUPER_DASH := Color(1.0, 0.55, 0.35, 1.0)
const COLOR_TRAPPED := Color(1.0, 0.78, 0.45, 1.0)

var state: State = State.IDLE
var facing_dir := 1
var is_crouching := false

var sprite_base_tint := Color.WHITE

var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var extra_jumps_remaining := 0
var can_dash := true
var dash_timer := 0.0
var dash_direction := Vector2.RIGHT
var current_dash_speed := DASH_SPEED

var is_locked_in_toaster := false
var toaster_timer := 0.0
var toaster_anchor := Vector2.ZERO
var toaster_launch_velocity := Vector2.ZERO

var on_hot_surface := false
var was_on_floor := true
var last_fall_speed := 0.0

var visual_scale := Vector2.ONE

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var visual_pivot: Node2D = $VisualPivot
@onready var anim_sprite: AnimatedSprite2D = $VisualPivot/AnimatedSprite2D
@onready var fallback_visual: Node2D = $VisualPivot/FallbackVisual


func _ready() -> void:
	collision_shape.shape = collision_shape.shape.duplicate()
	extra_jumps_remaining = 1 if GameState.has_double_jump() else 0
	GameState.equipment_changed.connect(_on_equipment_changed)
	SaveManager.skin_changed.connect(_on_skin_changed)
	fallback_visual.visible = false
	anim_sprite.visible = true
	anim_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_apply_equipped_skin()
	_update_visuals(0.0)
	dash_state_changed.emit(can_dash)


func _apply_equipped_skin() -> void:
	if SaveManager.equipped_skin == "padrao":
		sprite_base_tint = Color.WHITE
	else:
		var skin := SaveManager.get_equipped_skin_data()
		sprite_base_tint = Color.WHITE.lerp(skin["color"], 0.28)


func _on_skin_changed(_skin_id: String) -> void:
	_apply_equipped_skin()
	_update_visuals(0.0)


func _on_equipment_changed(_equipment_id: String) -> void:
	extra_jumps_remaining = 1 if GameState.has_double_jump() else 0
	_update_visuals(0.0)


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
			_apply_squash_stretch(Vector2(0.78, 1.24))
			state = State.JUMP
		_update_visuals(delta)
		return

	var on_floor := is_on_floor()

	if on_floor and not was_on_floor:
		var impact := clampf(last_fall_speed / MAX_FALL_SPEED, 0.25, 1.0)
		_apply_squash_stretch(Vector2(1.0 + 0.24 * impact, 1.0 - 0.22 * impact))

	if on_floor:
		coyote_timer = COYOTE_TIME
		extra_jumps_remaining = 1 if GameState.has_double_jump() else 0
		if not can_dash and state != State.DASH:
			can_dash = true
			dash_state_changed.emit(true)
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)
		if velocity.y > 0.0:
			last_fall_speed = velocity.y

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)

	var input_x := Input.get_axis("move_left", "move_right")
	if input_x != 0.0:
		facing_dir = 1 if input_x > 0.0 else -1

	var wants_crouch := Input.is_action_pressed("crouch") and on_floor and state != State.DASH
	var wants_sprint := Input.is_action_pressed("sprint") and not wants_crouch

	if Input.is_action_just_pressed("dash") and can_dash and state != State.DASH:
		_enter_dash(input_x)

	if state == State.DASH:
		_set_crouch_collision(false)
		dash_timer -= delta
		velocity = dash_direction * current_dash_speed
		if dash_timer <= 0.0:
			velocity *= DASH_END_DAMP
			state = State.FALL if not on_floor else State.IDLE
	else:
		_update_crouch_state(wants_crouch, on_floor)

		var target_speed := WALK_SPEED
		if is_crouching:
			target_speed = CROUCH_SPEED
		elif wants_sprint:
			target_speed = SPRINT_SPEED

		var accel := GROUND_ACCEL if on_floor else AIR_ACCEL
		var decel := GROUND_DECEL if on_floor else AIR_DECEL
		if input_x != 0.0:
			velocity.x = move_toward(velocity.x, input_x * target_speed, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, decel * delta)

		if jump_buffer_timer > 0.0:
			if coyote_timer > 0.0 and _can_stand_up():
				_set_crouch_collision(false)
				velocity.y = JUMP_VELOCITY
				jump_buffer_timer = 0.0
				coyote_timer = 0.0
				_apply_squash_stretch(Vector2(0.82, 1.22))
			elif extra_jumps_remaining > 0:
				_set_crouch_collision(false)
				velocity.y = DOUBLE_JUMP_VELOCITY
				extra_jumps_remaining -= 1
				jump_buffer_timer = 0.0
				_apply_squash_stretch(Vector2(0.84, 1.20))

		if Input.is_action_just_released("jump") and velocity.y < 0.0:
			velocity.y *= JUMP_CUT_MULT

		var grav := GRAVITY * (FALL_GRAVITY_MULT if velocity.y > 0.0 else 1.0)
		velocity.y = minf(velocity.y + grav * delta, MAX_FALL_SPEED)

	move_and_slide()

	if global_position.x < 24.0:
		global_position.x = 24.0
		velocity.x = maxf(velocity.x, 0.0)

	var now_on_floor := is_on_floor()
	_resolve_state(now_on_floor, input_x, wants_sprint)
	was_on_floor = now_on_floor
	if now_on_floor:
		last_fall_speed = 0.0

	_update_visuals(delta)


func _update_crouch_state(wants_crouch: bool, on_floor: bool) -> void:
	if wants_crouch and on_floor:
		if not is_crouching:
			_set_crouch_collision(true)
			_apply_squash_stretch(Vector2(1.14, 0.86))
	elif is_crouching:
		if _can_stand_up():
			_set_crouch_collision(false)
			_apply_squash_stretch(Vector2(0.92, 1.10))


func _set_crouch_collision(enable: bool) -> void:
	is_crouching = enable
	var rect := collision_shape.shape as RectangleShape2D
	if rect == null:
		return
	if enable:
		rect.size = CROUCH_COLLISION_SIZE
		collision_shape.position = CROUCH_COLLISION_POS
	else:
		rect.size = STAND_COLLISION_SIZE
		collision_shape.position = STAND_COLLISION_POS


func _can_stand_up() -> bool:
	if not is_crouching:
		return true
	return not test_move(global_transform, Vector2(0.0, -24.0))


func _enter_dash(input_x: float) -> void:
	_set_crouch_collision(false)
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
	state = State.DASH
	can_dash = false
	jump_buffer_timer = 0.0
	velocity = dash_direction * current_dash_speed
	_apply_squash_stretch(Vector2(1.24, 0.78))
	dash_state_changed.emit(false)


func _resolve_state(on_floor: bool, input_x: float, wants_sprint: bool) -> void:
	if state == State.DASH:
		return
	if not on_floor:
		state = State.JUMP if velocity.y < 0.0 else State.FALL
	elif is_crouching:
		state = State.CROUCH
	elif absf(input_x) > 0.05 or absf(velocity.x) > 25.0:
		state = State.SPRINT if wants_sprint else State.WALK
	else:
		state = State.IDLE


func _apply_squash_stretch(target: Vector2) -> void:
	visual_scale = target


func _update_visuals(delta: float) -> void:
	var anim_name: String = STATE_ANIM_NAMES[state]

	if delta > 0.0:
		var smooth := 1.0 - exp(-14.0 * delta)
		visual_scale = visual_scale.lerp(Vector2.ONE, smooth)
	else:
		visual_scale = Vector2.ONE

	visual_pivot.scale = visual_scale
	visual_pivot.rotation = lerpf(
		visual_pivot.rotation,
		(float(facing_dir) * 0.05) if state == State.DASH else 0.0,
		1.0 - exp(-16.0 * maxf(delta, 0.016))
	)

	anim_sprite.flip_h = facing_dir < 0

	if is_locked_in_toaster:
		anim_sprite.modulate = COLOR_TRAPPED
	elif state == State.DASH:
		anim_sprite.modulate = COLOR_SUPER_DASH if GameState.has_super_dash() else COLOR_DASHING
	else:
		anim_sprite.modulate = sprite_base_tint

	if state == State.CROUCH and absf(velocity.x) <= 15.0:
		if anim_sprite.animation != anim_name:
			anim_sprite.animation = anim_name
		anim_sprite.pause()
		anim_sprite.frame = 0
	elif anim_sprite.animation != anim_name:
		anim_sprite.play(anim_name)
	elif not anim_sprite.is_playing() and state not in [State.JUMP, State.FALL]:
		anim_sprite.play(anim_name)


func bounce(force_y: float) -> void:
	_set_crouch_collision(false)
	is_locked_in_toaster = false
	state = State.JUMP
	velocity.y = force_y
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	_recharge_air_moves()
	_apply_squash_stretch(Vector2(0.76, 1.28))


func lock_in_toaster(anchor_pos: Vector2, duration: float, launch_vel: Vector2) -> void:
	if is_locked_in_toaster:
		return
	_set_crouch_collision(false)
	is_locked_in_toaster = true
	toaster_anchor = anchor_pos
	toaster_timer = duration
	toaster_launch_velocity = launch_vel
	velocity = Vector2.ZERO
	global_position = anchor_pos
	_apply_squash_stretch(Vector2(1.18, 0.80))


func trigger_hazard(_reason: String, _fallback_pos: Vector2 = Vector2.ZERO) -> void:
	died.emit()


func respawn_at(pos: Vector2) -> void:
	_set_crouch_collision(false)
	global_position = pos
	velocity = Vector2.ZERO
	state = State.IDLE
	is_locked_in_toaster = false
	on_hot_surface = false
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	visual_scale = Vector2.ONE
	_recharge_air_moves()
	_update_visuals(0.0)


func _recharge_air_moves() -> void:
	extra_jumps_remaining = 1 if GameState.has_double_jump() else 0
	if not can_dash:
		can_dash = true
		dash_state_changed.emit(true)
