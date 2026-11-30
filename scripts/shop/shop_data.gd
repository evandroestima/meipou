class_name ShopData
extends Resource
## O que uma loja de NPC vende (um .tres por loja em res://data/shops/).
## O preço de compra é o `price` de cada item; a venda usa `ItemData.sell_price()`.

@export var shop_name: String = "LOJA"
@export var items: Array[ItemData] = []
