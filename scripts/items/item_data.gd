class_name ItemData
extends Resource
## Base de todo item (um .tres por item). Subclasses: EquipmentData (EQUIP),
## ConsumableData (USE). Itens Etc usam ItemData direto (category = ETC).
## A aba do inventário vem de `category`; itens com max_stack > 1 empilham.

enum Category { EQUIP, USE, ETC }

## Nome de cada categoria (aba do inventário), na ordem do enum.
const CATEGORY_NAMES := ["EQUIP", "USO", "ETC"]

## Identificador interno (sem espaços); é o que vai no save.
@export var id: StringName
## Nome mostrado ao jogador (sem acentos: a fonte pixel não tem).
@export var display_name: String = ""
@export_multiline var description: String = ""
## Ícone 32×32.
@export var icon: Texture2D
@export var category: Category = Category.ETC
## Quantos cabem num espaço do inventário (1 = não empilha).
@export_range(1, 9999) var max_stack: int = 100
## Preço de compra na loja (0 = não se compra).
@export var price: int = 0
## Preço de venda; -1 = metade do preço de compra.
@export var sell_price_override: int = -1


func sell_price() -> int:
	return sell_price_override if sell_price_override >= 0 else floori(price / 2.0)


## Linha de efeito no tooltip (ex.: "+50 HP"). Subclasses sobrescrevem.
func effect_text() -> String:
	return ""


func is_stackable() -> bool:
	return max_stack > 1
