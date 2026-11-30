class_name DropEntry
extends Resource
## Uma linha da tabela de drops de um monstro. Cada entrada é sorteada de forma
## independente quando o monstro morre.
## COINS: `amount_min..amount_max` moedas.
## ITEM: um item sorteado de `items` (chance igual), `amount_min..amount_max` unidades
## (equipamentos não empilham: use 1).

enum Kind { COINS, ITEM }

@export var kind: Kind = Kind.COINS
## Chance de cair (0 = nunca, 1 = sempre).
@export_range(0.0, 1.0, 0.01) var chance: float = 1.0
@export var amount_min: int = 1
@export var amount_max: int = 1
## Itens possíveis (Kind.ITEM).
@export var items: Array[ItemData] = []
## Só cai com esta missão em andamento (itens de missão). null = sempre pode cair.
@export var required_quest: QuestData


## Pode cair agora? (missão exigida em andamento)
func is_active() -> bool:
	return required_quest == null or Quests.status(required_quest) == Quests.Status.ACTIVE


func roll_amount() -> int:
	return randi_range(amount_min, maxi(amount_min, amount_max))


func roll_item() -> ItemData:
	return items.pick_random() if not items.is_empty() else null
