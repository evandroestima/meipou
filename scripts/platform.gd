@tool
class_name Platform
extends StaticBody2D
## Plataforma retangular reutilizável. A origem fica no canto superior esquerdo.
## Com one_way ligado, o jogador atravessa por baixo e pousa por cima.

@export var size: Vector2 = Vector2(96, 8):
	set(value):
		size = value
		_rebuild()
@export var one_way: bool = true:
	set(value):
		one_way = value
		_rebuild()
@export var color: Color = Color(0.55, 0.36, 0.22):
	set(value):
		color = value
		queue_redraw()
@export var top_color: Color = Color(0.42, 0.72, 0.32):
	set(value):
		top_color = value
		queue_redraw()

var _shape_node: CollisionShape2D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_node_ready():
		return
	if _shape_node == null:
		# Nó interno, criado em código: não é salvo na cena.
		_shape_node = CollisionShape2D.new()
		add_child(_shape_node)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape_node.shape = rect
	_shape_node.position = size / 2.0
	_shape_node.one_way_collision = one_way
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color)
	draw_rect(Rect2(0, 0, size.x, minf(3.0, size.y)), top_color)
