class_name Equipment
extends Node
## Equipamento do Player: um item por slot (chapeu, capa, calca, topo, arma).
## Equipar troca a textura da camada do slot no LayeredSprite (SpriteFrames montados da
## spritesheet do item via PlayerSheet) e a mostra; desequipar esconde a camada.
## Fica depois do nó Visual na cena, para as camadas já existirem no _ready.
## Bônus somados de tudo que está equipado: stat_bonus(), total("defense"), etc. O Player
## recalcula HP/MP máximos em equipment_changed.

signal equipment_changed(slot: EquipmentData.Slot, item: EquipmentData)

## Nome do nó AnimatedSprite2D (filho do Visual) de cada slot, na ordem de EquipmentData.Slot.
const SLOT_LAYERS := ["Chapeu", "Capa", "Calca", "Topo", "Arma"]

@export var visual_path: NodePath = ^"../Visual"
## Itens equipados ao iniciar.
@export var starting_items: Array[EquipmentData] = []
## Itens colocados no Inventory no início de um jogo novo (qualquer categoria).
@export var starting_inventory: Array[ItemData] = []
## Quantidade de cada item de starting_inventory (mesma ordem; faltando = 1).
@export var starting_inventory_amounts: Array[int] = []
## Itens de uso postos nos atalhos do rodapé no início de um jogo novo.
@export var starting_quick_slots: Array[ItemData] = []

var _equipped: Dictionary = {}  # Slot -> EquipmentData

@onready var _visual: LayeredSprite = get_node(visual_path)


func _ready() -> void:
	for slot in EquipmentData.Slot.values():
		_layer(slot).visible = false
	if Inventory.started:
		# Jogo carregado ou troca de cena: reequipa o que está no Inventory.
		for item in Inventory.equipped.values():
			equip(item)
	else:
		# Jogo novo: itens iniciais.
		for item in starting_items:
			if item != null:
				equip(item)
		for i in starting_inventory.size():
			var amount := starting_inventory_amounts[i] if i < starting_inventory_amounts.size() else 1
			Inventory.add_item(starting_inventory[i], amount)
		for i in starting_quick_slots.size():
			Inventory.set_quick_slot(i, starting_quick_slots[i])
		Inventory.started = true


## Equipa `item` no slot dele (substitui o que estiver lá). Retorna o item que saiu, ou null.
func equip(item: EquipmentData) -> EquipmentData:
	if item == null or item.spritesheet == null:
		push_warning("Equipment: item inválido ou sem spritesheet")
		return null
	var previous: EquipmentData = _equipped.get(item.slot)
	var layer := _layer(item.slot)
	layer.sprite_frames = PlayerSheet.frames_for(item.spritesheet)
	layer.visible = true
	_equipped[item.slot] = item
	Inventory.set_equipped(item.slot, item)
	_visual.refresh()
	equipment_changed.emit(item.slot, item)
	return previous


## Tira o item do slot e esconde a camada. Retorna o item que saiu, ou null.
func unequip(slot: EquipmentData.Slot) -> EquipmentData:
	var previous: EquipmentData = _equipped.get(slot)
	_equipped.erase(slot)
	Inventory.set_equipped(slot, null)
	var layer := _layer(slot)
	layer.visible = false
	layer.sprite_frames = null
	equipment_changed.emit(slot, null)
	return previous


## Por que o personagem não pode equipar `item` ("" = pode). Ex.: "LV 12", "SO MAGO".
static func equip_problem(item: EquipmentData) -> String:
	if item == null:
		return "?"
	if PlayerStats.level < item.required_level:
		return "LV %d" % item.required_level
	if not PlayerStats.has_job(item.required_job):
		var job := JobData.find(item.required_job)
		return "SO " + (job.display_name.to_upper() if job != null else String(item.required_job).to_upper())
	return ""


## Equipa o item do espaço `index` da aba EQUIP do Inventory; o que estava equipado volta
## para esse espaço. Retorna "" ou o motivo de não poder (equip_problem).
func equip_from_inventory(index: int) -> String:
	var item := Inventory.get_item(ItemData.Category.EQUIP, index) as EquipmentData
	if item == null:
		return "?"
	var problem := equip_problem(item)
	if problem != "":
		return problem
	var previous := equip(item)
	Inventory.set_at(ItemData.Category.EQUIP, index, previous)
	return ""


## Tira o item do slot e o põe no Inventory. Falha (false) se não houver item ou espaço.
func unequip_to_inventory(slot: EquipmentData.Slot) -> bool:
	if get_item(slot) == null or Inventory.is_full(ItemData.Category.EQUIP):
		return false
	Inventory.add_item(unequip(slot))
	return true


func get_item(slot: EquipmentData.Slot) -> EquipmentData:
	return _equipped.get(slot)


func is_equipped(item: EquipmentData) -> bool:
	return item != null and _equipped.get(item.slot) == item


## Soma do bônus de atributo (PlayerStats.Stat) de todos os itens equipados.
func stat_bonus(stat: int) -> int:
	var sum := 0
	for item: EquipmentData in _equipped.values():
		sum += item.stat_bonus(stat)
	return sum


## Soma de uma propriedade numérica dos itens equipados ("defense", "magic_attack",
## "weapon_attack", "bonus_hp", "bonus_mp").
func total(property: StringName) -> int:
	var sum := 0
	for item: EquipmentData in _equipped.values():
		sum += int(item.get(property))
	return sum


func _layer(slot: EquipmentData.Slot) -> AnimatedSprite2D:
	return _visual.get_node(SLOT_LAYERS[slot]) as AnimatedSprite2D
