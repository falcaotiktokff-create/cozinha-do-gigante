extends Node2D

const PLATFORM_SCENE: PackedScene = preload("res://scenes/Platform.tscn")

const SPAWN_AHEAD_DISTANCE := 1800.0
const CLEANUP_BEHIND_DISTANCE := 950.0

const MIN_Y := 210.0
const MAX_Y := 580.0
const MAX_STEP_UP := 95.0
const MAX_STEP_DOWN := 140.0

const MIN_WIDTH := 140.0
const MAX_WIDTH := 290.0
const PLATFORM_HEIGHT := 28.0

const PALETTES := [
	[Color(0.55, 0.36, 0.22, 1.0), Color(0.78, 0.58, 0.38, 1.0)],
	[Color(0.45, 0.50, 0.55, 1.0), Color(0.72, 0.77, 0.82, 1.0)],
	[Color(0.62, 0.31, 0.24, 1.0), Color(0.84, 0.50, 0.38, 1.0)],
	[Color(0.38, 0.48, 0.36, 1.0), Color(0.58, 0.72, 0.54, 1.0)]
]

var rng := RandomNumberGenerator.new()
var next_spawn_x := 0.0
var last_y := 520.0
var active_platforms: Array[StaticBody2D] = []


func _ready() -> void:
	rng.randomize()
	_spawn_start_platform()


func update_generation(reference_x: float) -> void:
	while next_spawn_x < reference_x + SPAWN_AHEAD_DISTANCE:
		_spawn_next_platform()

	var cleanup_x := reference_x - CLEANUP_BEHIND_DISTANCE
	while active_platforms.size() > 0:
		var oldest := active_platforms[0]
		if not is_instance_valid(oldest):
			active_platforms.pop_front()
			continue
		if oldest.get_right_edge() < cleanup_x:
			active_platforms.pop_front()
			oldest.queue_free()
		else:
			break


func _spawn_start_platform() -> void:
	var start_plat := PLATFORM_SCENE.instantiate() as StaticBody2D
	add_child(start_plat)
	start_plat.global_position = Vector2(0.0, 520.0)
	start_plat.configure(460.0, 42.0, Color(0.46, 0.32, 0.20, 1.0), Color(0.76, 0.58, 0.38, 1.0))
	active_platforms.append(start_plat)
	next_spawn_x = 460.0
	last_y = 520.0


func _spawn_next_platform() -> void:
	var delta_y := rng.randf_range(-MAX_STEP_UP, MAX_STEP_DOWN)
	var new_y := clampf(last_y + delta_y, MIN_Y, MAX_Y)
	var actual_delta_y := new_y - last_y

	var max_gap := 225.0
	var min_gap := 80.0
	if actual_delta_y < -45.0:
		max_gap = 155.0
		min_gap = 70.0
	elif actual_delta_y > 60.0:
		max_gap = 250.0
		min_gap = 95.0

	var gap := rng.randf_range(min_gap, max_gap)
	var width := rng.randf_range(MIN_WIDTH, MAX_WIDTH)
	var palette: Array = PALETTES[rng.randi_range(0, PALETTES.size() - 1)]

	var plat := PLATFORM_SCENE.instantiate() as StaticBody2D
	add_child(plat)
	plat.global_position = Vector2(next_spawn_x + gap, new_y)
	plat.configure(width, PLATFORM_HEIGHT, palette[0], palette[1])
	active_platforms.append(plat)

	next_spawn_x += gap + width
	last_y = new_y
