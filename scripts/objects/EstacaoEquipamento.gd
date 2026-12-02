extends Area2D

signal collected(message: String)

@export_enum("batedor_gelatina", "espatula_pimenta") var equipment_id := "batedor_gelatina"
@export var display_name := "Batedor de Gelatina"
@export var pickup_message := "Batedor de Gelatina equipado! Pulo Duplo liberado!"

const COLOR_ACTIVE_CORE := Color(0.76, 0.24, 1.0, 1.0)
const COLOR_USED_CORE := Color(0.34, 0.22, 0.42, 0.45)

var is_collected := false
var bob_time := 0.0

@onready var core_rect: ColorRect = $CoreRect
@onready var halo_rect: ColorRect = $HaloRect
@onready var title_label: Label = $TitleLabel


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	title_label.text = display_name
	core_rect.color = COLOR_ACTIVE_CORE


func _process(delta: float) -> void:
	if not is_collected:
		bob_time += delta * 4.0
		var offset_y := sin(bob_time) * 5.0
		core_rect.position.y = -62.0 + offset_y
		halo_rect.position.y = -70.0 + offset_y


func _on_body_entered(body: Node) -> void:
	if is_collected:
		return
	if body is CharacterBody2D:
		is_collected = true
		GameState.set_equipment(equipment_id)
		core_rect.color = COLOR_USED_CORE
		halo_rect.visible = false
		title_label.text = "EQUIPADO"
		collected.emit(pickup_message)
