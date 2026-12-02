extends Area2D

@export var hold_duration := 0.6
@export var launch_velocity := Vector2(640.0, -780.0)

const COLOR_IDLE := Color(1.0, 1.0, 1.0, 1.0)
const COLOR_HOT := Color(1.38, 0.52, 0.22, 1.0)

var cooldown_timer := 0.0
var charging_timer := 0.0
var is_charging := false
var base_pivot_x := 0.0
var rng := RandomNumberGenerator.new()

@onready var visual_pivot: Node2D = $VisualPivot
@onready var sprite: Sprite2D = $VisualPivot/Sprite2D
@onready var fallback_visual: Node2D = $VisualPivot/FallbackVisual
@onready var smoke_particles: CPUParticles2D = $SmokeParticles
@onready var spark_particles: CPUParticles2D = $SparkBurstParticles


func _ready() -> void:
	rng.randomize()
	base_pivot_x = visual_pivot.position.x
	body_entered.connect(_on_body_entered)

	if ResourceLoader.exists("res://assets/torradeira.png"):
		sprite.texture = load("res://assets/torradeira.png")
		sprite.visible = true
		fallback_visual.visible = false
	else:
		sprite.visible = false
		fallback_visual.visible = true


func _physics_process(delta: float) -> void:
	if cooldown_timer > 0.0:
		cooldown_timer = maxf(cooldown_timer - delta, 0.0)

	if is_charging:
		charging_timer -= delta
		var progress := clampf(1.0 - (charging_timer / hold_duration), 0.0, 1.0)

		var vib_amp := lerpf(1.2, 6.0, progress * progress)
		visual_pivot.position.x = base_pivot_x + rng.randf_range(-vib_amp, vib_amp)
		visual_pivot.modulate = COLOR_IDLE.lerp(COLOR_HOT, progress)

		if charging_timer <= 0.0:
			_fire_recoil()


func _on_body_entered(body: Node) -> void:
	if cooldown_timer > 0.0 or is_charging:
		return
	if body.has_method("lock_in_toaster"):
		cooldown_timer = hold_duration + 0.35
		charging_timer = hold_duration
		is_charging = true

		# Etapa 1: Engate — encaixa jogador levemente afundado na fenda superior e comprime base fixa no chao
		var anchor := global_position + Vector2(0.0, -14.0)
		body.lock_in_toaster(anchor, hold_duration, launch_velocity)

		var engage_tween := create_tween()
		engage_tween.tween_property(visual_pivot, "scale", Vector2(1.15, 0.85), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		# Etapa 2: Inicia fumaca leve durante os 0.6s de tensao e calor
		smoke_particles.emitting = true


func _fire_recoil() -> void:
	is_charging = false
	visual_pivot.position.x = base_pivot_x
	visual_pivot.modulate = COLOR_IDLE
	smoke_particles.emitting = false

	# Etapa 3: Disparo e Recuo — estica para cima e retorna com TRANS_ELASTIC + explosao de faiscas/migalhas + camera shake
	visual_pivot.scale = Vector2(0.75, 1.35)
	var recoil_tween := create_tween()
	recoil_tween.tween_property(visual_pivot, "scale", Vector2.ONE, 0.52).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	spark_particles.restart()
	spark_particles.emitting = true

	var cam := get_viewport().get_camera_2d()
	if cam != null and cam.has_method("shake"):
		cam.shake(7.5, 0.18)
