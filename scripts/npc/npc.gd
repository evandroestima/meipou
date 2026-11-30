class_name Npc
extends Node2D
## NPC parado com nome embaixo dos pés (como no MapleStory). Quando o jogador aperta
## `interact` (padrão F) perto dele, ou clica nele: com `shop`, abre a loja; com
## `job_advancer`, abre a janela de avanço de classe (JobWindow).
## Mostra um balão com a tecla quando o jogador está ao alcance.
## Origem nos pés. Precisa de um Sprite2D e de um Area2D "ClickArea" (camada "interact").

@export var npc_name: String = "NPC"
@export var shop: ShopData
## Mestre de classe: oferece o avanço para as classes seguintes à do jogador.
@export var job_advancer: bool = false
## Distância (horizontal, vertical) para a tecla de interagir funcionar.
@export var interact_range: Vector2 = Vector2(40, 48)
## Distância máxima para o clique do mouse funcionar.
@export var click_range: float = 220.0

const NAME_BG := Color(0.05, 0.03, 0.07, 0.75)
const NAME_TEXT := Color(1.0, 0.9, 0.45)
const BUBBLE_BG := Color(1, 1, 1)
const BUBBLE_TEXT := Color(0.12, 0.08, 0.14)

var _near: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var click_area: Area2D = $ClickArea


func _ready() -> void:
	click_area.input_event.connect(_on_click_area_input)
	get_viewport().physics_object_picking = true
	Settings.bindings_changed.connect(queue_redraw)


func _process(_delta: float) -> void:
	var near := _player_in_range(interact_range)
	if near != _near:
		_near = near
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _near and event.is_action_pressed("interact"):
		interact()
		get_viewport().set_input_as_handled()


func interact() -> void:
	if shop != null:
		var window := get_tree().get_first_node_in_group(&"shop_window")
		if window != null and not window.visible:
			window.open(shop, self)
	elif job_advancer:
		var window := get_tree().get_first_node_in_group(&"job_window")
		if window != null and not window.visible:
			window.open(self, npc_name)


func has_service() -> bool:
	return shop != null or job_advancer


func _on_click_area_input(_viewport: Node, event: InputEvent, _shape: int) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		var player := _player()
		if player != null and player.global_position.distance_to(global_position) <= click_range:
			interact()


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _player_in_range(reach: Vector2) -> bool:
	var player := _player()
	if player == null or player.state != Player.State.NORMAL:
		return false
	var offset := player.global_position - global_position
	return absf(offset.x) <= reach.x and absf(offset.y) <= reach.y


func _draw() -> void:
	# Nome embaixo dos pés.
	var w := PixelFont.text_width(npc_name, 1)
	var tag := Rect2(-w / 2.0 - 3, 3, w + 6, 9).abs()
	tag.position = tag.position.round()
	draw_rect(tag, NAME_BG)
	PixelFont.draw_text(self, tag.position + Vector2(3, 2), npc_name, NAME_TEXT, 1)
	# Balão com a tecla quando o jogador está perto.
	if _near and has_service():
		var key := Settings.short_key_label(&"interact", 6)
		var kw := PixelFont.text_width(key, 1)
		var top := -sprite.texture.get_height() - 16.0 if sprite.texture else -80.0
		var bubble := Rect2(roundf(-kw / 2.0 - 4), top, kw + 8, 11)
		draw_rect(bubble.grow(1), BUBBLE_TEXT)
		draw_rect(bubble, BUBBLE_BG)
		draw_colored_polygon(PackedVector2Array([Vector2(-3, bubble.end.y), Vector2(3, bubble.end.y), Vector2(0, bubble.end.y + 3)]), BUBBLE_BG)
		PixelFont.draw_text(self, bubble.position + Vector2(4, 3), key, BUBBLE_TEXT, 1)
