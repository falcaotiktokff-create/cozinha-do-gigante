extends Node2D

const PIXELS_PER_METER := 64.0
const FALL_RESTART_Y := 780.0

static var best_distance_m := 0

var start_x := 160.0
var max_distance_m := 0
var restarting := false

@onready var player: CharacterBody2D = $World/Player
@onready var spawner: Node2D = $World/PlatformSpawner
@onready var camera: Camera2D = $World/HorizontalCamera
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	start_x = player.global_position.x
	player.dash_state_changed.connect(hud.update_dash_status)
	hud.update_dash_status(player.can_dash)
	hud.update_distance(0, best_distance_m)
	spawner.update_generation(player.global_position.x)


func _physics_process(_delta: float) -> void:
	if restarting:
		return

	spawner.update_generation(maxf(player.global_position.x, camera.global_position.x))

	var dist_m := int(maxf(0.0, (player.global_position.x - start_x) / PIXELS_PER_METER))
	if dist_m > max_distance_m:
		max_distance_m = dist_m
		if max_distance_m > best_distance_m:
			best_distance_m = max_distance_m
		hud.update_distance(max_distance_m, best_distance_m)

	if player.global_position.y > FALL_RESTART_Y:
		restarting = true
		get_tree().reload_current_scene()
