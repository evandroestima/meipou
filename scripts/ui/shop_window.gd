extends NpcWindow
## Loja de NPC (aberta pelo Npc com open(shop, npc)).
## - Esquerda, COMPRAR: itens da loja com preço. Clique compra 1; Shift+clique compra 10.
## - Direita, VENDER: abas do inventário. Clique vende 1; Shift+clique vende a pilha toda.
## Trava o jogador e fecha ao se afastar (ver NpcWindow). Chame bind(player) uma vez.

const ROW_H := 34
const LIST_Y := 30
const SELL_X := 182
const SELL_TABS_Y := 30
const SELL_GRID_Y := 44
const COLUMNS := 6
const GAP := 2
const MAX_ROWS := 6
const SHIFT_BUY := 10

const PRICE := Color(1.0, 0.85, 0.3)
const TOO_EXPENSIVE := Color(0.9, 0.35, 0.35)

var tab: int = ItemData.Category.USE

var _shop: ShopData


func _ready() -> void:
	super._ready()
	add_to_group(&"shop_window")


func bind(player: Player) -> void:
	super.bind(player)
	Inventory.changed.connect(queue_redraw)
	PlayerStats.coins_changed.connect(func(_c: int) -> void: queue_redraw())


func open(shop: ShopData, npc: Node2D) -> void:
	_shop = shop
	title = shop.shop_name
	open_for(npc)


# --- Slots: primeiro os da loja, depois a grade de venda ----------------------

func _buy_count() -> int:
	return mini(_shop.items.size(), MAX_ROWS) if _shop != null else 0


func _slot_count() -> int:
	return _buy_count() + Inventory.SIZE


func _slot_rect(index: int) -> Rect2:
	var buy := _buy_count()
	if index < buy:
		return Rect2(8, LIST_Y + index * ROW_H, SLOT, SLOT)
	var i := index - buy
	@warning_ignore("integer_division")
	var row := i / COLUMNS
	return Rect2(SELL_X + (i % COLUMNS) * (SLOT + GAP), SELL_GRID_Y + row * (SLOT + GAP), SLOT, SLOT)


func _tab_rect(t: int) -> Rect2:
	return Rect2(SELL_X + t * 42, SELL_TABS_Y, 40, 11)


func _slot_item(index: int) -> ItemData:
	var buy := _buy_count()
	if index < buy:
		return _shop.items[index]
	return Inventory.get_item(tab, index - buy)


func _slot_amount(index: int) -> int:
	var buy := _buy_count()
	return 1 if index < buy else Inventory.get_count(tab, index - buy)


func _on_slot_clicked(index: int) -> void:
	var buy := _buy_count()
	if index < buy:
		_buy(_shop.items[index], SHIFT_BUY if _click_shift else 1)
	else:
		_sell(index - buy, _click_shift)


func _on_background_clicked(pos: Vector2) -> void:
	for t in Inventory.TAB_COUNT:
		if _tab_rect(t).has_point(pos):
			tab = t
			_hover = -1


func _tooltip_hint(index: int) -> String:
	if index < _buy_count():
		return "CLIQUE: COMPRAR 1  SHIFT: %d" % SHIFT_BUY
	return "CLIQUE: VENDER 1  SHIFT: TUDO"


func _buy(item: ItemData, amount: int) -> void:
	var cost := item.price * amount
	if PlayerStats.coins < cost:
		show_message("SEM MOEDAS")
	elif not Inventory.can_add(item, amount):
		show_message("INVENTARIO CHEIO")
	else:
		PlayerStats.spend_coins(cost)
		Inventory.add_item(item, amount)
		show_message("COMPROU %s X%d" % [item.display_name.to_upper(), amount])


func _sell(slot: int, whole_stack: bool) -> void:
	var item := Inventory.get_item(tab, slot)
	if item == null:
		return
	if item.sell_price() <= 0:
		show_message("ESTE ITEM NAO SE VENDE")
		return
	var sold := Inventory.remove_at(tab, slot, -1 if whole_stack else 1)
	var earned: int = item.sell_price() * int(sold.get("count", 0))
	PlayerStats.add_coins(earned)
	show_message("+%d MOEDAS" % earned)


func _draw_extra() -> void:
	PixelFont.draw_text(self, Vector2(8, 19), "COMPRAR", DIM, 1, OUTLINE)
	PixelFont.draw_text(self, Vector2(SELL_X, 19), "VENDER", DIM, 1, OUTLINE)
	for i in _buy_count():
		var item: ItemData = _shop.items[i]
		var rect := _slot_rect(i)
		PixelFont.draw_text(self, rect.position + Vector2(SLOT + 6, 7), item.display_name.to_upper(), TEXT, 1, OUTLINE)
		var price_color := PRICE if PlayerStats.coins >= item.price else TOO_EXPENSIVE
		PixelFont.draw_text(self, rect.position + Vector2(SLOT + 6, 19), "%d MOEDAS" % item.price, price_color, 1, OUTLINE)
	for t in Inventory.TAB_COUNT:
		var rect := _tab_rect(t)
		draw_rect(rect, SLOT_HOVER if t == tab else SLOT_BG)
		_draw_centered(ItemData.CATEGORY_NAMES[t], rect, OUTLINE if t == tab else DIM)
	var y := SELL_GRID_Y + 4 * (SLOT + GAP) + 6
	Drop.draw_coin(self, Vector2(SELL_X, y - 1), 999)
	PixelFont.draw_text(self, Vector2(SELL_X + 11, y), str(PlayerStats.coins), TEXT, 1, OUTLINE)
	PixelFont.draw_text(self, Vector2(8, window_size.y - 20), "ESC: SAIR", DIM, 1, OUTLINE)
