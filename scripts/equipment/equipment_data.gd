class_name EquipmentData
extends ItemData
## Um item equipável (um .tres por item em res://data/equipment/).
## `spritesheet` segue o layout de PlayerSheet (48×80, mesmas linhas da base) e é desenhada
## na camada do slot (ver Equipment.SLOT_LAYERS). id, nome, ícone e preço vêm de ItemData.
## Requisitos (nível, classe) só valem para equipar pelo inventário; os bônus somam no
## Player (total_stat, dano, defesa, HP/MP máximos).

enum Slot { CHAPEU, CAPA, CALCA, TOPO, ARMA }

## Nome de cada slot, na ordem do enum (pasta em art/player/equipamentos/ e nome da camada).
const SLOT_NAMES := ["chapeu", "capa", "calca", "topo", "arma"]

@export var slot: Slot = Slot.CHAPEU
## Folha de animação do item, mesmo layout das camadas base.
@export var spritesheet: Texture2D

@export_group("Requisitos")
@export_range(1, 200) var required_level: int = 1
## Classe exigida (ou descendente dela; ver JobData). Vazio = qualquer.
@export var required_job: StringName = &""

@export_group("Bônus")
@export var bonus_str: int = 0
@export var bonus_dex: int = 0
@export var bonus_int: int = 0
@export var bonus_luk: int = 0
## Soma no dano máximo do ataque básico.
@export var weapon_attack: int = 0
## Soma no dano máximo da magia (básica e habilidades).
@export var magic_attack: int = 0
## Reduz o dano recebido (ver Player.defense_factor).
@export var defense: int = 0
@export var bonus_hp: int = 0
@export var bonus_mp: int = 0


func _init() -> void:
	category = Category.EQUIP
	max_stack = 1


## Bônus no atributo `stat` (PlayerStats.Stat).
func stat_bonus(stat: int) -> int:
	match stat:
		0:
			return bonus_str
		1:
			return bonus_dex
		2:
			return bonus_int
		3:
			return bonus_luk
	return 0


## Linhas de bônus para o tooltip, ex.: ["INT +2", "MAGIA +12", "DEF 3"].
func bonus_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for stat in 4:
		if stat_bonus(stat) != 0:
			lines.append("%s %+d" % [PlayerStats.STAT_NAMES[stat], stat_bonus(stat)])
	if weapon_attack != 0:
		lines.append("ATAQUE %+d" % weapon_attack)
	if magic_attack != 0:
		lines.append("MAGIA %+d" % magic_attack)
	if defense != 0:
		lines.append("DEFESA %+d" % defense)
	if bonus_hp != 0:
		lines.append("HP %+d" % bonus_hp)
	if bonus_mp != 0:
		lines.append("MP %+d" % bonus_mp)
	return lines
