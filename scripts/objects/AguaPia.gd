extends Area2D

@export var water_width := 6200.0
@export var water_depth := 260.0

var wave_time := 0.0
var trigger_cooldown := 0.0

@onready var water_body: ColorRect = $WaterBody
@onready var foam_line: ColorRect = $FoamLine
@onready var deep_shade: ColorRect = $DeepShade
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var splash_particles: CPUParticles2D = $SplashParticles


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_configure_bounds()


func _configure_bounds() -> void:
	water_body.position = Vector2(-400.0, 0.0)
	water_body.size = Vector2(water_width, water_depth)

	foam_line.position = Vector2(-400.0, -4.0)
	foam_line.size = Vector2(water_width, 10.0)

	deep_shade.position = Vector2(-400.0, 72.0)
	deep_shade.size = Vector2(water_width, water_depth - 72.0)

	var shape := RectangleShape2D.new()
	shape.size = Vector2(water_width, water_depth)
	collision_shape.shape = shape
	collision_shape.position = Vector2(-400.0 + water_width * 0.5, 42.0 + water_depth * 0.5)


func _process(delta: float) -> void:
	wave_time += delta * 2.6
	foam_line.position.y = -4.0 + sin(wave_time) * 2.5
	if trigger_cooldown > 0.0:
		trigger_cooldown = maxf(trigger_cooldown - delta, 0.0)


func _on_body_entered(body: Node) -> void:
	if trigger_cooldown > 0.0:
		return
	if body is CharacterBody2D and body.has_method("trigger_hazard"):
		trigger_cooldown = 0.25
		splash_particles.global_position = Vector2(body.global_position.x, global_position.y)
		splash_particles.restart()
		splash_particles.emitting = true
		body.trigger_hazard("water")
