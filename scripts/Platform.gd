extends StaticBody2D

@export var platform_width := 200.0
@export var platform_height := 28.0
@export var base_color := Color(0.55, 0.36, 0.22, 1.0)
@export var top_color := Color(0.76, 0.56, 0.36, 1.0)
@export var one_way := false

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var base_rect: ColorRect = $BaseRect
@onready var top_rect: ColorRect = $TopRect


func _ready() -> void:
	configure(platform_width, platform_height, base_color, top_color, one_way)


func configure(width: float, height: float, p_base_color: Color, p_top_color: Color, p_one_way: bool = false) -> void:
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(width, height)
	collision_shape.shape = rect_shape
	collision_shape.position = Vector2(width * 0.5, height * 0.5)
	collision_shape.one_way_collision = p_one_way

	base_rect.position = Vector2.ZERO
	base_rect.size = Vector2(width, height)
	base_rect.color = p_base_color

	top_rect.position = Vector2.ZERO
	top_rect.size = Vector2(width, minf(8.0, height * 0.35))
	top_rect.color = p_top_color
