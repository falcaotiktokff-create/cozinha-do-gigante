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

const COLOR_DASHING := Color(1.0, 0.92, 0.45, 1.0)
const COLOR_SUPER_DASH := Color(1.0, 0.24, 0.12, 1.0)
const COLOR_TRAPPED := Color(1.0, 0.65, 0.18, 1.0)
const COLOR_BADGE_GELATINA := Color(0.92, 0.32, 0.72, 1.0)
const COLOR_BADGE_PIMENTA := Color(0.96, 0.22, 0.14, 1.0)

const PLAYER_ASSETS_DIR := "res://assets/player/"
const MAX_FRAMES_PER_ANIM := 16

var state: State = State.IDLE
var facing_dir := 1
var is_crouching := false

var skin_color_normal := Color(0.24, 0.56, 0.96, 1.0)
var skin_color_no_dash := Color(0.16, 0.36, 0.64, 1.0)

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
var loaded_anims: Dictionary = {}

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var visual_pivot: Node2D = $VisualPivot
@onready var anim_sprite: AnimatedSprite2D = $VisualPivot/AnimatedSprite2D
@onready var fallback_visual: Node2D = $VisualPivot/FallbackVisual
@onready var body_rect: ColorRect = $VisualPivot/FallbackVisual/BodyRect
@onready var visor_rect: ColorRect = $VisualPivot/FallbackVisual/VisorRect
@onready var equip_badge: ColorRect = $VisualPivot/FallbackVisual/EquipBadgeRect


func _ready() -> void:
	collision_shape.shape = collision_shape.shape.duplicate()
	extra_jumps_remaining = 1 if GameState.has_double_jump() else 0
	GameState.equipment_changed.connect(_on_equipment_changed)
	SaveManager.skin_changed.connect(_on_skin_changed)
	_apply_equipped_skin()
	_load_hand_painted_sprites()
	_update_visuals(0.0)
	dash_state_changed.emit(can_dash)


func _load_hand_painted_sprites() -> void:
	var sf := anim_sprite.sprite_frames
	if sf == null:
		sf = SpriteFrames.new()
		anim_sprite.sprite_frames = sf

	for anim_name in STATE_ANIM_NAMES.values():
		if not sf.has_animation(anim_name):
			sf.add_animation(anim_name)
		sf.clear(anim_name)

		var found_frames: Array[Texture2D] = []
		for i in range(1, MAX_FRAMES_PER_ANIM + 1):
			var seq_path := "%s%s_%d.png" % [PLAYER_ASSETS_DIR, anim_name, i]
			if ResourceLoader.exists(seq_path):
				var tex := load(seq_path) as Texture2D
				if tex != null:
					found_frames.append(tex)
			elif i == 1:
				var single_path := "%s%s.png" % [PLAYER_ASSETS_DIR, anim_name]
				if ResourceLoader.exists(single_path):
					var tex := load(single_path) as Texture2D
					if tex != null:
						found_frames.append(tex)
				break
			else:
				break

		for tex in found_frames:
			sf.add_frame(anim_name, tex)
		loaded_anims[anim_name] = found_frames.size() > 0


func _apply_equipped_skin() -> void:
	var skin := SaveManager.get_equipped_skin_data()
	skin_color_normal = skin["color"]
	skin_color_no_dash = skin["no_dash_color"]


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
			_apply_squash_stretch(Vector2(0.76, 1.28))
			state = State.JUMP
		_update_visuals(delta)
		return

	var on_floor := is_on_floor()

	if on_floor and not was_on_floor:
		var impact := clampf(last_fall_speed / MAX_FALL_SPEED, 0.25, 1.0)
		_apply_squash_stretch(Vector2(1.0 + 0.28 * impact, 1.0 - 0.26 * impact))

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
				_apply_squash_stretch(Vector2(0.80, 1.24))
			elif extra_jumps_remaining > 0:
				_set_crouch_collision(false)
				velocity.y = DOUBLE_JUMP_VELOCITY
				extra_jumps_remaining -= 1
				jump_buffer_timer = 0.0
				_apply_squash_stretch(Vector2(0.82, 1.22))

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
			_apply_squash_stretch(Vector2(1.16, 0.84))
	elif is_crouching:
		if _can_stand_up():
			_set_crouch_collision(false)
			_apply_squash_stretch(Vector2(0.90, 1.12))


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
	_apply_squash_stretch(Vector2(1.28, 0.76))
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


func _get_state_target_scale() -> Vector2:
	match state:
		State.CROUCH:
			return Vector2(1.16, 0.52)
		State.JUMP:
			return Vector2(0.88, 1.14)
		State.FALL:
			return Vector2(0.92, 1.08)
		State.DASH:
			return Vector2(1.22, 0.80)
		State.SPRINT:
			return Vector2(1.06, 0.96)
		_:
			return Vector2.ONE


func _update_visuals(delta: float) -> void:
	var anim_name: String = STATE_ANIM_NAMES[state]
	var has_png: bool = loaded_anims.get(anim_name, false)

	var target_scale := _get_state_target_scale()
	if has_png:
		target_scale = Vector2.ONE
	if delta > 0.0:
		var smooth := 1.0 - exp(-14.0 * delta)
		visual_scale = visual_scale.lerp(target_scale, smooth)
	else:
		visual_scale = target_scale

	visual_pivot.scale = visual_scale
	visual_pivot.rotation = lerpf(
		visual_pivot.rotation,
		(float(facing_dir) * 0.08) if state == State.SPRINT else 0.0,
		1.0 - exp(-16.0 * maxf(delta, 0.016))
	)

	if has_png:
		anim_sprite.visible = true
		fallback_visual.visible = false
		anim_sprite.flip_h = facing_dir < 0
		if anim_sprite.animation != anim_name or not anim_sprite.is_playing():
			anim_sprite.play(anim_name)
	else:
		anim_sprite.visible = false
		fallback_visual.visible = true
		_update_fallback_colors()


func _update_fallback_colors() -> void:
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
	elif state == State.DASH:
		body_rect.color = COLOR_SUPER_DASH if GameState.has_super_dash() else COLOR_DASHING
	elif state == State.SPRINT:
		body_rect.color = skin_color_normal.lightened(0.16)
	elif state == State.CROUCH:
		body_rect.color = skin_color_normal.darkened(0.14)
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


func bounce(force_y: float) -> void:
	_set_crouch_collision(false)
	is_locked_in_toaster = false
	state = State.JUMP
	velocity.y = force_y
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	_recharge_air_moves()
	_apply_squash_stretch(Vector2(0.76, 1.30))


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
	_apply_squash_stretch(Vector2(1.20, 0.78))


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
