extends StaticBody2D

@export var bounce_force := -940.0

@onready var visual: Node2D = $Visual
@onready var bounce_area: Area2D = $BounceArea


func _ready() -> void:
	bounce_area.body_entered.connect(_on_bounce_area_body_entered)


func _on_bounce_area_body_entered(body: Node) -> void:
	if body.has_method("bounce") and body is CharacterBody2D:
		if body.velocity.y >= -80.0:
			body.bounce(bounce_force)
			_play_squash()


func _play_squash() -> void:
	var tween := create_tween()
	tween.tween_property(visual, "scale", Vector2(1.22, 0.65), 0.07)
	tween.tween_property(visual, "scale", Vector2(0.92, 1.15), 0.09)
	tween.tween_property(visual, "scale", Vector2.ONE, 0.10)
