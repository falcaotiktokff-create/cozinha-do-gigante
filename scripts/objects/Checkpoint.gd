extends Area2D

signal activated(spawn_pos: Vector2)

const COLOR_IDLE := Color(0.18, 0.62, 0.28, 1.0)
const COLOR_ACTIVE := Color(0.32, 0.96, 0.44, 1.0)

var is_activated := false

@onready var flag_rect: ColorRect = $FlagRect
@onready var status_label: Label = $StatusLabel


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	flag_rect.color = COLOR_IDLE


func _on_body_entered(body: Node) -> void:
	if is_activated:
		return
	if body is CharacterBody2D:
		is_activated = true
		flag_rect.color = COLOR_ACTIVE
		status_label.text = "ATIVO"
		activated.emit(global_position + Vector2(0.0, -32.0))
