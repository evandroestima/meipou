extends Control
## Atalhos de item (2) no painel do rodapé, à esquerda da hotbar de habilidades.
## - Arraste um item de USO da janela de inventário até um atalho para colocá-lo ali.
## - Tecla (quick_item_1 / quick_item_2, configuráveis) ou clique: usa o item.
## - Clique com o botão direito: limpa o atalho.
## Mostra o ícone, a tecla e o total desse item no inventário (escurece quando acaba).
## O Control cobre só a área dos slots (não bloqueia o mouse no resto da tela).
## Chame bind(player) uma vez.

const SLOT := 32
const GAP := 3
## Distância até a hotbar de habilidades (à direita).
const HOTBAR_GAP := 12

const FRAME := Color(0.12, 0.08, 0.14)
const BORDER := Color(0.32, 0.26, 0.45)
const DROP_OK := Color(0.85, 0.75, 1.0)
const EMPTY := Color(0.0, 0.0, 0.0, 0.65)
const TEXT := Color(1, 1, 1)
const HINT := Color(0.45, 0.42, 0.55)

var _player: Player
var _drop_hover: int = -1


func bind(player: Player) -> void:
	_player = player
	Inventory.changed.connect(queue_redraw)
	Settings.bindings_changed.connect(queue_redraw)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var screen := get_viewport_rect().size
	var hotbar_w := 6 * SLOT + 5 * 3  # mesmo layout de hotbar.gd
	var hotbar_x := screen.x - 8 - hotbar_w
	var w := Inventory.QUICK_SLOT_COUNT * SLOT + (Inventory.QUICK_SLOT_COUNT - 1) * GAP
	position = Vector2(hotbar_x - HOTBAR_GAP - w, screen.y - 14 - SLOT)
	size = Vector2(w, SLOT)


func _slot_rect(index: int) -> Rect2:
	return Rect2(index * (SLOT + GAP), 0, SLOT, SLOT)


func _slot_at(pos: Vector2) -> int:
	for i in Inventory.QUICK_SLOT_COUNT:
		if _slot_rect(i).has_point(pos):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	var slot := _slot_at(button.position)
	if slot < 0:
		return
	if button.button_index == MOUSE_BUTTON_LEFT and _player != null and Inventory.quick_slots[slot] != null:
		_player.use_item(Inventory.quick_slots[slot])
	elif button.button_index == MOUSE_BUTTON_RIGHT:
		Inventory.set_quick_slot(slot, null)
	accept_event()


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	var ok: bool = data is Dictionary and data.get("type") == "item" \
			and data.get("item") is ItemData and data.item.category == ItemData.Category.USE \
			and _slot_at(at_position) >= 0
	var hover := _slot_at(at_position) if ok else -1
	if hover != _drop_hover:
		_drop_hover = hover
		queue_redraw()
	return ok


func _drop_data(at_position: Vector2, data: Variant) -> void:
	Inventory.set_quick_slot(_slot_at(at_position), data.item)
	_drop_hover = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		if _drop_hover != -1:
			_drop_hover = -1
			queue_redraw()


func _draw() -> void:
	for i in Inventory.QUICK_SLOT_COUNT:
		var rect := _slot_rect(i)
		draw_rect(rect.grow(1), FRAME)
		draw_rect(rect.grow(1), DROP_OK if i == _drop_hover else BORDER, false, 1.0)
		var item: ItemData = Inventory.quick_slots[i]
		if item != null and item.icon != null:
			draw_texture_rect(item.icon, rect, false)
			var amount := Inventory.count_of(item)
			if amount <= 0:
				draw_rect(rect, EMPTY)
			var label := str(amount)
			PixelFont.draw_text(self, rect.end - Vector2(PixelFont.text_width(label, 1) + 1, 6), label, TEXT, 1, FRAME)
		else:
			PixelFont.draw_text(self, rect.position + Vector2(6, 13), "ITEM", HINT, 1)
		var key := Settings.short_key_label(StringName("quick_item_%d" % (i + 1)))
		PixelFont.draw_text(self, rect.position + Vector2(2, 2), key, TEXT, 1, FRAME)
