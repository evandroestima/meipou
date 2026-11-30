class_name DamageNumber
extends Node2D
## Texto flutuante que sobe e some (dano, "+5 EXP", "LEVEL UP").
## Use DamageNumber.spawn(...) para números de dano ou spawn_text(...) para qualquer texto.

const COLOR_TO_MONSTER := Color(1.0, 0.78, 0.25)
const COLOR_TO_PLAYER := Color(0.85, 0.45, 1.0)
const COLOR_EXP := Color(0.55, 0.9, 1.0)
const COLOR_LEVEL_UP := Color(1.0, 0.9, 0.3)
const COLOR_SHIELD := Color(0.6, 0.85, 1.0)
const COLOR_HEAL := Color(0.45, 1.0, 0.45)
## Crítico: maior e avermelhado.
const COLOR_CRIT := Color(1.0, 0.42, 0.25)
## "MISS" (erro do jogador ou esquiva).
const COLOR_MISS := Color(0.85, 0.85, 0.95)
const OUTLINE := Color(0.12, 0.08, 0.14)
const RISE_SPEED := 26.0

var text: String = ""
var color: Color = COLOR_TO_MONSTER
## Tamanho de cada pixel da fonte.
var px: int = 2
var lifetime: float = 0.9
var _age: float = 0.0


static func spawn(tree: SceneTree, at: Vector2, amount: int, text_color: Color) -> void:
	spawn_text(tree, at + Vector2(randf_range(-3.0, 3.0), 0.0), str(amount), text_color)


## Número de crítico: maior, com outra cor e subindo mais devagar.
static func spawn_crit(tree: SceneTree, at: Vector2, amount: int) -> void:
	spawn_text(tree, at + Vector2(randf_range(-3.0, 3.0), -4.0), str(amount), COLOR_CRIT, 3, 1.1)


static func spawn_text(tree: SceneTree, at: Vector2, label: String, text_color: Color,
		pixel_size: int = 2, duration: float = 0.9) -> void:
	var n := DamageNumber.new()
	n.text = label
	n.color = text_color
	n.px = pixel_size
	n.lifetime = duration
	n.z_index = 20
	var parent: Node = tree.current_scene if tree.current_scene != null else tree.root
	parent.add_child(n)
	n.global_position = at


func _process(delta: float) -> void:
	_age += delta
	position.y -= RISE_SPEED * delta
	var fade_start := lifetime * 0.55
	modulate.a = 1.0 if _age < fade_start else clampf(1.0 - (_age - fade_start) / (lifetime - fade_start), 0.0, 1.0)
	if _age >= lifetime:
		queue_free()


func _draw() -> void:
	var w := PixelFont.text_width(text, px)
	PixelFont.draw_text(self, Vector2(-w / 2.0, 0.0).round(), text, color, px, OUTLINE)
