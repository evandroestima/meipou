extends Node
## Autoload "Inventory": o que o personagem carrega e o que tem equipado (vale para o jogo
## todo, inclusive entre cenas, e é salvo pelo SaveGame).
##
## - 3 abas (ItemData.Category: EQUIP, USE, ETC) × SIZE espaços. Cada espaço é null ou uma
##   pilha {"item": ItemData, "count": int}; a aba vem da categoria do item e itens com
##   max_stack > 1 empilham (primeiro completam pilhas existentes, depois ocupam espaços vazios).
## - `equipped`: espelho do nó Equipment do Player (ele grava aqui a cada troca e, ao nascer
##   numa cena, reequipa o que estiver aqui).
## - `quick_slots`: itens de uso nos atalhos do rodapé (QuickSlots).
## Itens são comparados pelo id. Moedas ficam em PlayerStats.coins.

signal changed

const SIZE := 24
const TAB_COUNT := 3
const QUICK_SLOT_COUNT := 2

## tabs[aba][espaço] = null ou {"item": ItemData, "count": int}
var tabs: Array = []
## EquipmentData.Slot -> EquipmentData equipado.
var equipped: Dictionary = {}
## Item de uso em cada atalho (ou null).
var quick_slots: Array = []
## false = jogo novo: o Equipment ainda vai dar os itens iniciais.
var started: bool = false


func _ready() -> void:
	_clear()


func _clear() -> void:
	tabs.clear()
	for t in TAB_COUNT:
		var slots := []
		slots.resize(SIZE)
		tabs.append(slots)
	equipped.clear()
	quick_slots.clear()
	quick_slots.resize(QUICK_SLOT_COUNT)


static func tab_of(item: ItemData) -> int:
	return int(item.category)


# --- Consulta ----------------------------------------------------------------

## Pilha {"item", "count"} no espaço, ou null.
func stack_at(tab: int, index: int) -> Variant:
	if tab < 0 or tab >= TAB_COUNT or index < 0 or index >= SIZE:
		return null
	return tabs[tab][index]


func get_item(tab: int, index: int) -> ItemData:
	var stack: Variant = stack_at(tab, index)
	return stack.item if stack != null else null


func get_count(tab: int, index: int) -> int:
	var stack: Variant = stack_at(tab, index)
	return stack.count if stack != null else 0


## Total desse item somando todas as pilhas.
func count_of(item: ItemData) -> int:
	if item == null:
		return 0
	var total := 0
	for stack in tabs[tab_of(item)]:
		if stack != null and stack.item.id == item.id:
			total += stack.count
	return total


## Espaços ocupados (numa aba, ou em todas com tab = -1).
func count(tab: int = -1) -> int:
	var total := 0
	for t in TAB_COUNT:
		if tab == -1 or tab == t:
			total += tabs[t].filter(func(s: Variant) -> bool: return s != null).size()
	return total


func is_full(tab: int) -> bool:
	return tabs[tab].find(null) == -1


## Quantos desse item ainda cabem (até `limit`).
func room_for(item: ItemData, limit: int = 1 << 30) -> int:
	if item == null:
		return 0
	var room := 0
	for stack in tabs[tab_of(item)]:
		if stack == null:
			room += item.max_stack
		elif stack.item.id == item.id:
			room += item.max_stack - stack.count
		if room >= limit:
			return limit
	return room


func can_add(item: ItemData, amount: int = 1) -> bool:
	return room_for(item, amount) >= amount


# --- Alteração ---------------------------------------------------------------

## Adiciona `amount` do item; retorna quanto NÃO coube (0 = tudo entrou).
func add_item(item: ItemData, amount: int = 1) -> int:
	if item == null or amount <= 0:
		return amount
	var slots: Array = tabs[tab_of(item)]
	var left := amount
	if item.is_stackable():
		for stack in slots:
			if left > 0 and stack != null and stack.item.id == item.id and stack.count < item.max_stack:
				var put := mini(left, item.max_stack - stack.count)
				stack.count += put
				left -= put
	for i in SIZE:
		if left <= 0:
			break
		if slots[i] == null:
			var put := mini(left, item.max_stack)
			slots[i] = {"item": item, "count": put}
			left -= put
	if left != amount:
		changed.emit()
	return left


## Tira `amount` do espaço (-1 = a pilha inteira). Retorna a pilha retirada ({} se nada).
func remove_at(tab: int, index: int, amount: int = -1) -> Dictionary:
	var stack: Variant = stack_at(tab, index)
	if stack == null:
		return {}
	var taken: int = stack.count if amount < 0 else mini(amount, stack.count)
	stack.count -= taken
	if stack.count <= 0:
		tabs[tab][index] = null
	changed.emit()
	return {"item": stack.item, "count": taken}


## Tira `amount` desse item (das últimas pilhas para as primeiras). False se não houver tudo.
func remove_item(item: ItemData, amount: int = 1) -> bool:
	if count_of(item) < amount:
		return false
	var slots: Array = tabs[tab_of(item)]
	var left := amount
	for i in range(SIZE - 1, -1, -1):
		var stack: Variant = slots[i]
		if left > 0 and stack != null and stack.item.id == item.id:
			var taken := mini(left, stack.count)
			stack.count -= taken
			left -= taken
			if stack.count <= 0:
				slots[i] = null
	changed.emit()
	return true


## Põe a pilha (ou null) no espaço, substituindo o que houver.
func set_at(tab: int, index: int, item: ItemData, amount: int = 1) -> void:
	if tab < 0 or tab >= TAB_COUNT or index < 0 or index >= SIZE:
		return
	tabs[tab][index] = {"item": item, "count": amount} if item != null else null
	changed.emit()


func set_equipped(slot: int, item: EquipmentData) -> void:
	if item == null:
		equipped.erase(slot)
	else:
		equipped[slot] = item
	changed.emit()


func set_quick_slot(index: int, item: ItemData) -> void:
	if index < 0 or index >= QUICK_SLOT_COUNT:
		return
	quick_slots[index] = item
	changed.emit()


# --- Save --------------------------------------------------------------------

## Estado para o save: abas com [id, quantidade] (null = vazio), equipados por nome de slot
## e atalhos por id.
func to_dict() -> Dictionary:
	var saved_tabs := []
	for t in TAB_COUNT:
		saved_tabs.append(tabs[t].map(func(s: Variant) -> Variant:
			return [String(s.item.id), s.count] if s != null else null))
	var equipped_ids := {}
	for slot in equipped:
		equipped_ids[EquipmentData.SLOT_NAMES[slot]] = String(equipped[slot].id)
	return {
		"tabs": saved_tabs,
		"equipped": equipped_ids,
		"quick_slots": quick_slots.map(func(i: Variant) -> Variant: return String(i.id) if i != null else null),
	}


## Restaura do save. `resolve` converte id -> ItemData (null se não existir mais).
## Aceita também o formato v1 ("slots": lista de ids de equipamento, sem abas).
func from_dict(data: Dictionary, resolve: Callable) -> void:
	_clear()
	if data.has("tabs"):
		var saved_tabs: Array = data.tabs
		for t in mini(saved_tabs.size(), TAB_COUNT):
			var saved: Array = saved_tabs[t]
			for i in mini(saved.size(), SIZE):
				if saved[i] is Array and saved[i].size() == 2:
					var item: ItemData = resolve.call(String(saved[i][0]))
					if item == null:
						continue
					if tab_of(item) == t:
						_place(t, i, item, mini(int(saved[i][1]), item.max_stack))
					else:  # o item mudou de categoria: vai para a aba certa
						add_item(item, maxi(int(saved[i][1]), 1))
	elif data.has("slots"):  # v1
		for id in data.slots:
			if id is String:
				var item: ItemData = resolve.call(id)
				if item != null:
					add_item(item, 1)
	var saved_equipped: Dictionary = data.get("equipped", {})
	for slot_name in saved_equipped:
		var slot := EquipmentData.SLOT_NAMES.find(slot_name)
		var item: EquipmentData = null
		if saved_equipped[slot_name] is String:
			item = resolve.call(saved_equipped[slot_name]) as EquipmentData
		if slot != -1 and item != null and item.slot == slot:
			equipped[slot] = item
	var saved_quick: Array = data.get("quick_slots", [])
	for i in mini(saved_quick.size(), QUICK_SLOT_COUNT):
		if saved_quick[i] is String:
			quick_slots[i] = resolve.call(saved_quick[i])
	started = true
	changed.emit()


func _place(tab: int, index: int, item: ItemData, amount: int) -> void:
	if tabs[tab][index] == null and amount > 0:
		tabs[tab][index] = {"item": item, "count": amount}
	else:
		add_item(item, amount)


## Volta ao estado inicial (novo jogo).
func reset() -> void:
	_clear()
	started = false
	changed.emit()
