extends Node2D

@export var level_name := "Fase 1: Pia e Balcao"
@export var next_level_path := "res://scenes/fase_2_fogao.tscn"
@export var fall_restart_y := 780.0

var current_checkpoint_pos := Vector2.ZERO
var pending_next_level := false

@onready var player: CharacterBody2D = $World/Player
@onready var camera: Camera2D = $World/HorizontalCamera
@onready var hud: CanvasLayer = $HUD
@onready var tempero_modal: CanvasLayer = $TemperoModal


func _ready() -> void:
	current_checkpoint_pos = player.global_position
	hud.set_level_name(level_name)
	player.dash_state_changed.connect(hud.update_dash_status)
	player.died.connect(_on_player_died)
	hud.update_dash_status(player.can_dash)
	tempero_modal.tempero_chosen.connect(_on_tempero_chosen)

	var objects_root := get_node_or_null("World/Objects")
	if objects_root:
		for child in objects_root.get_children():
			if child.has_signal("activated"):
				child.activated.connect(_on_checkpoint_activated)
			if child.has_signal("reached"):
				child.reached.connect(_on_finish_reached)


func _physics_process(_delta: float) -> void:
	if player.global_position.y > fall_restart_y:
		player.trigger_hazard("abyss", current_checkpoint_pos)


func _on_player_died() -> void:
	player.respawn_at(current_checkpoint_pos)
	camera.global_position.x = maxf(camera.min_camera_x, current_checkpoint_pos.x + camera.lookahead_x)


func _on_checkpoint_activated(spawn_pos: Vector2) -> void:
	current_checkpoint_pos = spawn_pos
	pending_next_level = false
	tempero_modal.open_selection(
		"Checkpoint Alcancado!",
		"Escolha 1 tempero para fortalecer sua corrida:"
	)


func _on_finish_reached() -> void:
	pending_next_level = true
	var subtitle := "Escolha 1 tempero antes de seguir para a proxima fase:"
	if next_level_path == "res://scenes/fase_1_pia.tscn":
		subtitle = "Voce venceu a Cozinha do Gigante! Escolha um tempero para jogar de novo:"
	tempero_modal.open_selection("Fase Concluida!", subtitle)


func _on_tempero_chosen(_tempero_id: String) -> void:
	if pending_next_level and next_level_path != "":
		pending_next_level = false
		get_tree().change_scene_to_file(next_level_path)
