extends StaticBody2D

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var base_rect: ColorRect = $BaseRect
@onready var top_rect: ColorRect = $TopRect


func configure(width: float, height: float, base_color: Color, top_color: Color) -> void:
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(width, height)
	collision_shape.shape = rect_shape
	collision_shape.position = Vector2(width * 0.5, height * 0.5)
	collision_shape.one_way_collision = true

	base_rect.position = Vector2.ZERO
	base_rect.size = Vector2(width, height)
	base_rect.color = base_color

	top_rect.position = Vector2.ZERO
	top_rect.size = Vector2(width, minf(8.0, height * 0.35))
	top_rect.color = top_color


func get_right_edge() -> float:
	return global_position.x + base_rect.size.x
