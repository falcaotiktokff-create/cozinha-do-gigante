extends StaticBody2D

@export var plate_width := 180.0
@export var plate_height := 28.0
@export var burn_time := 1.0

const COLOR_DARK_RED := Color(0.54, 0.08, 0.08, 1.0)
const COLOR_BRIGHT_RED := Color(1.0, 0.18, 0.12, 1.0)
const COLOR_TOP_IDLE := Color(0.72, 0.14, 0.12, 1.0)

var tracked_player: CharacterBody2D = null
var heat_timer := 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var base_rect: ColorRect = $BaseRect
@onready var top_rect: ColorRect = $TopRect
@onready var heat_area: Area2D = $HeatArea
@onready var heat_shape: CollisionShape2D = $HeatArea/CollisionShape2D


func _ready() -> void:
	_apply_size()
	heat_area.body_entered.connect(_on_heat_area_body_entered)
	heat_area.body_exited.connect(_on_heat_area_body_exited)


func _apply_size() -> void:
	var base_shape := RectangleShape2D.new()
	base_shape.size = Vector2(plate_width, plate_height)
	collision_shape.shape = base_shape
	collision_shape.position = Vector2(plate_width * 0.5, plate_height * 0.5)

	var top_shape := RectangleShape2D.new()
	top_shape.size = Vector2(maxf(20.0, plate_width - 8.0), 14.0)
	heat_shape.shape = top_shape
	heat_shape.position = Vector2(plate_width * 0.5, -5.0)

	base_rect.position = Vector2.ZERO
	base_rect.size = Vector2(plate_width, plate_height)
	base_rect.color = COLOR_DARK_RED

	top_rect.position = Vector2.ZERO
	top_rect.size = Vector2(plate_width, 8.0)
	top_rect.color = COLOR_TOP_IDLE


func _physics_process(delta: float) -> void:
	if tracked_player != null and is_instance_valid(tracked_player):
		heat_timer += delta
		var flash_speed := lerpf(10.0, 26.0, clampf(heat_timer / burn_time, 0.0, 1.0))
		var bright := sin(heat_timer * flash_speed) > 0.0
		base_rect.color = COLOR_BRIGHT_RED if bright else COLOR_DARK_RED
		top_rect.color = COLOR_BRIGHT_RED if bright else COLOR_TOP_IDLE

		if heat_timer >= burn_time:
			heat_timer = 0.0
			var victim := tracked_player
			tracked_player = null
			victim.on_hot_surface = false
			victim.trigger_hazard("stove")
	else:
		if heat_timer > 0.0:
			heat_timer = maxf(heat_timer - delta * 2.5, 0.0)
		base_rect.color = COLOR_DARK_RED
		top_rect.color = COLOR_TOP_IDLE


func _on_heat_area_body_entered(body: Node) -> void:
	if body is CharacterBody2D and body.has_method("trigger_hazard"):
		tracked_player = body as CharacterBody2D
		tracked_player.on_hot_surface = true


func _on_heat_area_body_exited(body: Node) -> void:
	if body == tracked_player:
		tracked_player.on_hot_surface = false
		tracked_player = null
		heat_timer = 0.0
