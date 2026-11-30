extends GameWindow
## Janela de inventário (ação `inventory_window`, padrão I): abas EQUIP / USO / ETC com a
## grade da aba atual, quantidades e as moedas.
## - EQUIP: clique equipa (o que estava no slot volta para o mesmo espaço). Itens cujo nível
##   ou classe o personagem ainda não tem ficam avermelhados e mostram o motivo ao clicar.
## - USO: clique usa; arraste o item para um atalho do rodapé (QuickSlots).
## - ETC: só informação (venda na loja).
## Chame bind(player) uma vez.

const COLUMNS := 6
const GAP := 2
const TABS_Y := 18
const TAB_W := 40
const GRID_Y := 32
const CANT_USE := Color(0.8, 0.1, 0.1, 0.35)

var tab: int = ItemData.Category.EQUIP

var _player: Player


func bind(player: Player) -> void:
	_player = player
	Inventory.changed.connect(queue_redraw)
	PlayerStats.coins_changed.connect(func(_c: int) -> void: queue_redraw())
	PlayerStats.stats_changed.connect(queue_redraw)


func _slot_count() -> int:
	return Inventory.SIZE


func _slot_rect(index: int) -> Rect2:
	var col := index % COLUMNS
	@warning_ignore("integer_division")
	var row := index / COLUMNS
	return Rect2(Vector2(8 + col * (SLOT + GAP), GRID_Y + row * (SLOT + GAP)), Vector2(SLOT, SLOT))


func _tab_rect(t: int) -> Rect2:
	return Rect2(8 + t * (TAB_W + 2), TABS_Y, TAB_W, 11)


func _slot_item(index: int) -> ItemData:
	return Inventory.get_item(tab, index)


func _slot_amount(index: int) -> int:
	return Inventory.get_count(tab, index)


func _on_slot_clicked(index: int) -> void:
	var item := _slot_item(index)
	if _player == null or item == null:
		return
	match item.category:
		ItemData.Category.EQUIP:
			var problem := _player.equipment.equip_from_inventory(index)
			if problem != "":
				show_message("PRECISA " + problem)
		ItemData.Category.USE:
			_player.use_item(item)


func _on_background_clicked(pos: Vector2) -> void:
	for t in Inventory.TAB_COUNT:
		if _tab_rect(t).has_point(pos):
			tab = t
			_hover = -1


func _tooltip_hint(index: int) -> String:
	var item := _slot_item(index)
	if item == null:
		return ""
	match item.category:
		ItemData.Category.EQUIP:
			return "CLIQUE: EQUIPAR"
		ItemData.Category.USE:
			return "CLIQUE: USAR  ARRASTE: ATALHO"
	return ""


## Arrastar um item de uso para um atalho (QuickSlots aceita {"type": "item"}).
func _get_drag_data(at_position: Vector2) -> Variant:
	var index := _slot_at(at_position)
	var item := _slot_item(index) if index >= 0 else null
	if item == null or item.category != ItemData.Category.USE:
		return null
	var preview := TextureRect.new()
	preview.texture = item.icon
	preview.position = -Vector2(SLOT, SLOT) / 2.0
	var holder := Control.new()
	holder.add_child(preview)
	set_drag_preview(holder)
	return {"type": "item", "item": item}


func _draw_extra() -> void:
	if tab == ItemData.Category.EQUIP:
		for i in Inventory.SIZE:
			var equip := _slot_item(i) as EquipmentData
			if equip != null and Equipment.equip_problem(equip) != "":
				draw_rect(_slot_rect(i), CANT_USE)
	for t in Inventory.TAB_COUNT:
		var rect := _tab_rect(t)
		draw_rect(rect, SLOT_HOVER if t == tab else SLOT_BG)
		_draw_centered(ItemData.CATEGORY_NAMES[t], rect, OUTLINE if t == tab else DIM)
	var last := _slot_rect(Inventory.SIZE - 1)
	var y := last.end.y + 6
	Drop.draw_coin(self, Vector2(8, y - 1), 999)
	PixelFont.draw_text(self, Vector2(19, y), str(PlayerStats.coins), TEXT, 1, OUTLINE)
	_draw_right("%d/%d" % [Inventory.count(tab), Inventory.SIZE], Vector2(window_size.x - 8, y), DIM)
