extends Area2D

var collected := false
var bob_time := 0.0
var base_y := 0.0

@onready var visual: Node2D = $Visual


func _ready() -> void:
	base_y = visual.position.y
	bob_time = fmod(global_position.x * 0.015, TAU)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if not collected:
		bob_time += delta * 4.5
		visual.position.y = base_y + sin(bob_time) * 4.0


func _on_body_entered(body: Node) -> void:
	if collected:
		return
	if body is CharacterBody2D:
		collected = true
		set_deferred("monitoring", false)
		SaveManager.add_sugar(1)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(visual, "scale", Vector2(1.6, 1.6), 0.14)
		tween.tween_property(visual, "modulate:a", 0.0, 0.14)
		tween.chain().tween_callback(queue_free)
