extends Area2D

@export var hold_duration := 0.6
@export var launch_velocity := Vector2(640.0, -780.0)

const COLOR_TOP_IDLE := Color(0.96, 0.48, 0.12, 1.0)
const COLOR_TOP_CHARGING := Color(1.0, 0.88, 0.24, 1.0)

var cooldown_timer := 0.0
var charging_timer := 0.0

@onready var top_rect: ColorRect = $TopOrange
@onready var body_rect: ColorRect = $BodyGray


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if cooldown_timer > 0.0:
		cooldown_timer = maxf(cooldown_timer - delta, 0.0)

	if charging_timer > 0.0:
		charging_timer = maxf(charging_timer - delta, 0.0)
		var pulse := int(charging_timer * 18.0) % 2 == 0
		top_rect.color = COLOR_TOP_CHARGING if pulse else COLOR_TOP_IDLE
		body_rect.position.y = 4.0
	else:
		top_rect.color = COLOR_TOP_IDLE
		body_rect.position.y = 0.0


func _on_body_entered(body: Node) -> void:
	if cooldown_timer > 0.0:
		return
	if body.has_method("lock_in_toaster"):
		cooldown_timer = hold_duration + 0.35
		charging_timer = hold_duration
		var anchor := global_position + Vector2(0.0, -28.0)
		body.lock_in_toaster(anchor, hold_duration, launch_velocity)
