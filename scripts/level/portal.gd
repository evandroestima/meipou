@tool
class_name Portal
extends Node2D
## Portal entre mapas (como no MapleStory): o jogador fica sobre ele e aperta ↑ (`move_up`).
## Leva para `target_scene`, nascendo no portal de nome `target_portal` de lá (o NOME DO NÓ;
## "" = ponto inicial do mapa). Origem no chão (pés). Desenhado em código (redemoinho), com o
## nome do destino aparecendo quando o jogador está em cima.
## Grupo "portals" (o Player procura o portal de chegada por ele).

const GROUP := &"portals"
const SIZE := Vector2(26, 44)
const COLOR_OUTER := Color(0.45, 0.75, 1.0, 0.9)
const COLOR_INNER := Color(0.85, 0.95, 1.0, 0.9)
const LABEL_BG := Color(0.05, 0.03, 0.07, 0.75)
const LABEL_TEXT := Color(0.75, 0.9, 1.0)

@export_file("*.tscn") var target_scene: String = ""
@export var target_portal: String = ""
## Nome do destino mostrado sobre o portal (ex.: "VILA AURORA").
@export var label: String = ""
## Distância (x, y) dos pés do jogador ao portal para poder entrar.
@export var reach: Vector2 = Vector2(14, 24)

var _time: float = 0.0
var _near: bool = false


func _ready() -> void:
	add_to_group(GROUP)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if Engine.is_editor_hint():
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	_near = player != null and player.state == Player.State.NORMAL and not player.controls_locked \
			and absf(player.global_position.x - global_position.x) <= reach.x \
			and absf(player.global_position.y - global_position.y) <= reach.y


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not _near or not event.is_action_pressed("move_up"):
		return
	if target_scene == "":
		push_warning("%s: portal sem target_scene" % name)
		return
	get_viewport().set_input_as_handled()
	SaveGame.travel_to(target_scene, target_portal)


## O jogador está em cima (pode entrar)?
func is_player_near() -> bool:
	return _near


func _draw() -> void:
	# Redemoinho: elipses girando, mais claro no meio.
	var center := Vector2(0, -SIZE.y / 2.0)
	for i in 4:
		var t := _time * (2.0 + i * 0.6) + i * 1.7
		var radius := Vector2(SIZE.x / 2.0 - i * 3.0, SIZE.y / 2.0 - i * 5.0)
		var color := COLOR_OUTER.lerp(COLOR_INNER, i / 3.0)
		var points := PackedVector2Array()
		for k in 25:
			var a := t + k * TAU / 24.0
			var wobble := 1.0 + 0.08 * sin(a * 3.0 + _time * 4.0)
			points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y) * wobble)
		draw_polyline(points, color, 1.0)
	for k in 3:
		var a := _time * 3.0 + k * TAU / 3.0
		draw_rect(Rect2(center + Vector2(cos(a) * 6.0, sin(a) * 12.0) - Vector2.ONE, Vector2(2, 2)), COLOR_INNER)
	draw_rect(Rect2(-SIZE.x / 2.0 + 2, -2, SIZE.x - 4, 2), Color(COLOR_OUTER, 0.5))
	if _near and label != "":
		var w := PixelFont.text_width(label, 1)
		var box := Rect2(roundf(-w / 2.0) - 3, -SIZE.y - 40, w + 6, 9)  # acima da cabeça do jogador
		draw_rect(box, LABEL_BG)
		PixelFont.draw_text(self, box.position + Vector2(3, 2), label, LABEL_TEXT, 1)
