extends Area2D

signal reached

var triggered := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if triggered:
		return
	if body is CharacterBody2D:
		triggered = true
		reached.emit()
