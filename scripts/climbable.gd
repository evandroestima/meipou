@tool
class_name Climbable
extends Node2D
## Corda ou escada. A origem é o topo (normalmente alinhado ao topo de uma plataforma)
## e ela se estende `length` pixels para baixo. Deixe a ponta de baixo alguns pixels
## acima do piso, para o jogador soltar e pousar.
## Não usa física: o Player encontra os Climbables pelo grupo "climbable".

enum Kind { ROPE, LADDER }

const GROUP := &"climbable"

@export var kind: Kind = Kind.ROPE:
	set(value):
		kind = value
		queue_redraw()
@export_range(8, 1000, 1, "suffix:px") var length: float = 96.0:
	set(value):
		length = value
		queue_redraw()
## Desenha a corda/escada provisória. Desligue quando a arte vem de outro lugar (tiles).
@export var draw_visual: bool = true:
	set(value):
		draw_visual = value
		queue_redraw()

const ROPE_COLOR := Color(0.78, 0.62, 0.38)
const ROPE_KNOT_COLOR := Color(0.56, 0.42, 0.24)
const LADDER_COLOR := Color(0.6, 0.4, 0.22)


func _ready() -> void:
	add_to_group(GROUP)


func get_top() -> float:
	return global_position.y


func get_bottom() -> float:
	return global_position.y + length


func _draw() -> void:
	if not draw_visual:
		return
	match kind:
		Kind.ROPE:
			draw_rect(Rect2(-1, -2, 2, length + 2), ROPE_COLOR)
			var y := 6.0
			while y < length:
				draw_rect(Rect2(-2, y, 4, 2), ROPE_KNOT_COLOR)
				y += 12.0
		Kind.LADDER:
			draw_rect(Rect2(-7, -2, 2, length + 2), LADDER_COLOR)
			draw_rect(Rect2(5, -2, 2, length + 2), LADDER_COLOR)
			var y := 4.0
			while y < length:
				draw_rect(Rect2(-5, y, 10, 2), LADDER_COLOR)
				y += 8.0
