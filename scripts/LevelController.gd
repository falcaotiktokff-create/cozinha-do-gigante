extends Node2D

@export var level_name := "Fase 1: Pia e Balcao"
@export var next_level_path := "res://scenes/fase_2_fogao.tscn"
@export var reset_equipment_on_start := false
@export var fall_restart_y := 780.0

var current_checkpoint_pos := Vector2.ZERO
var changing_level := false

@onready var player: CharacterBody2D = $World/Player
@onready var camera: Camera2D = $World/HorizontalCamera
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	if reset_equipment_on_start:
		GameState.set_equipment(GameState.EQUIP_NONE)

	current_checkpoint_pos = player.global_position
	hud.set_level_name(level_name)
	player.dash_state_changed.connect(hud.update_dash_status)
	player.died.connect(_on_player_died)
	hud.update_dash_status(player.can_dash)

	var world_root := get_node_or_null("World")
	if world_root:
		_connect_world_signals(world_root)


func _connect_world_signals(node: Node) -> void:
	for child in node.get_children():
		if child.has_signal("activated"):
			child.activated.connect(_on_checkpoint_activated)
		if child.has_signal("collected"):
			child.collected.connect(_on_equipment_collected)
		if child.has_signal("reached"):
			child.reached.connect(_on_finish_reached)
		_connect_world_signals(child)


func _physics_process(_delta: float) -> void:
	if changing_level:
		return
	if player.global_position.y > fall_restart_y:
		player.trigger_hazard("abyss", current_checkpoint_pos)


func _on_player_died() -> void:
	player.respawn_at(current_checkpoint_pos)
	camera.global_position.x = maxf(camera.min_camera_x, current_checkpoint_pos.x + camera.lookahead_x)


func _on_checkpoint_activated(spawn_pos: Vector2) -> void:
	current_checkpoint_pos = spawn_pos
	hud.show_toast("Checkpoint salvo!", 1.5)


func _on_equipment_collected(message: String) -> void:
	hud.show_toast(message, 2.0)


func _on_finish_reached() -> void:
	if changing_level or next_level_path == "":
		return
	changing_level = true
	call_deferred("_load_next_level")


func _load_next_level() -> void:
	get_tree().change_scene_to_file(next_level_path)
