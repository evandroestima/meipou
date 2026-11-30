extends GameWindow
## Janela de equipamentos (ação `equipment_window`, padrão U): os 5 slots no formato do corpo
##         [chapeu]
##   [capa] [topo] [arma]
##         [calca]
## Clique num item equipado tira e manda para o Inventory (se houver espaço).
## Chame bind(player) uma vez.

const GAP := 6
## Posição de cada slot na grade 3×3, na ordem de EquipmentData.Slot.
const GRID := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 2), Vector2i(1, 1), Vector2i(2, 1)]

var _player: Player


func bind(player: Player) -> void:
	_player = player
	player.equipment.equipment_changed.connect(func(_s: int, _i: EquipmentData) -> void: queue_redraw())
	Inventory.changed.connect(queue_redraw)


func _slot_count() -> int:
	return EquipmentData.Slot.size()


func _slot_rect(index: int) -> Rect2:
	var grid_w := 3 * SLOT + 2 * GAP
	var origin := Vector2(roundf((window_size.x - grid_w) / 2.0), 20)
	var cell: Vector2i = GRID[index]
	return Rect2(origin + Vector2(cell.x * (SLOT + GAP), cell.y * (SLOT + GAP)), Vector2(SLOT, SLOT))


func _slot_item(index: int) -> ItemData:
	return _player.equipment.get_item(index) if _player != null else null


func _on_slot_clicked(index: int) -> void:
	if _player == null or _slot_item(index) == null:
		return
	if not _player.equipment.unequip_to_inventory(index):
		show_message("INVENTARIO CHEIO")


func _tooltip_hint(_index: int) -> String:
	return "CLIQUE: TIRAR"


func _draw_slot_empty(index: int, rect: Rect2) -> void:
	_draw_centered(String(EquipmentData.SLOT_NAMES[index]).to_upper(), rect, SLOT_BORDER)
