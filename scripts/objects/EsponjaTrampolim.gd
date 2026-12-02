extends StaticBody2D

@export var bounce_force := -940.0
@export var compress_duration := 0.12

var is_compressing := false
var wobble_time := 0.0
var wobble_amount := 0.0
var shader_mat: ShaderMaterial

@onready var visual_pivot: Node2D = $VisualPivot
@onready var sprite: Sprite2D = $VisualPivot/Sprite2D
@onready var fallback_visual: Node2D = $VisualPivot/FallbackVisual
@onready var bounce_area: Area2D = $BounceArea


func _ready() -> void:
	bounce_area.body_entered.connect(_on_bounce_area_body_entered)

	if ResourceLoader.exists("res://assets/esponja.png"):
		sprite.texture = load("res://assets/esponja.png")
		sprite.visible = true
		fallback_visual.visible = false
	else:
		sprite.visible = false
		fallback_visual.visible = true

	if sprite.material is ShaderMaterial:
		shader_mat = sprite.material.duplicate() as ShaderMaterial
		sprite.material = shader_mat
		for child in fallback_visual.get_children():
			if child is CanvasItem:
				child.material = shader_mat


func _process(delta: float) -> void:
	if wobble_amount > 0.001:
		wobble_time += delta
		wobble_amount = maxf(wobble_amount - delta * 1.45, 0.0)
		if shader_mat:
			shader_mat.set_shader_parameter("wobble_time", wobble_time)
			shader_mat.set_shader_parameter("wobble_amount", wobble_amount)


func _on_bounce_area_body_entered(body: Node) -> void:
	if is_compressing:
		return
	if body.has_method("bounce") and body is CharacterBody2D:
		var player := body as CharacterBody2D
		if player.velocity.y >= -80.0:
			_trigger_malleable_bounce(player)


func _trigger_malleable_bounce(player: CharacterBody2D) -> void:
	is_compressing = true
	var impact_speed := clampf(absf(player.velocity.y), 180.0, 980.0)
	var ratio := clampf(impact_speed / 980.0, 0.35, 1.0)
	var hit_x := clampf((player.global_position.x - (global_position.x - 48.0)) / 96.0, 0.08, 0.92)

	if shader_mat:
		shader_mat.set_shader_parameter("impact_x", hit_x)

	var squash_scale := Vector2(1.0 + 0.24 * ratio, 1.0 - 0.36 * ratio)
	var dent_peak := 0.45 + 0.55 * ratio

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(visual_pivot, "scale", squash_scale, compress_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if shader_mat:
		tween.tween_method(_set_dent, 0.0, dent_peak, compress_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tween.chain().tween_callback(func() -> void:
		is_compressing = false
		if is_instance_valid(player):
			player.bounce(bounce_force)
		var parent_node := get_parent()
		if parent_node != null and parent_node.has_method("apply_downward_impulse"):
			parent_node.apply_downward_impulse(260.0 + 140.0 * ratio)
		wobble_time = 0.0
		wobble_amount = 0.65 + 0.35 * ratio

		var rebound := create_tween()
		rebound.set_parallel(true)
		rebound.tween_property(visual_pivot, "scale", Vector2(0.82, 1.32), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if shader_mat:
			rebound.tween_method(_set_dent, dent_peak, 0.0, 0.12)
		rebound.chain().tween_property(visual_pivot, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	)


func _set_dent(val: float) -> void:
	if shader_mat:
		shader_mat.set_shader_parameter("dent_amount", val)
