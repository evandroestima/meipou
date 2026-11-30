class_name CharacterPreview
extends LayeredSprite
## Personagem desenhado fora do jogo (tela inicial): as 4 camadas base + os equipamentos
## dados, na mesma ordem de camadas do Player (art/LEIA-ME.txt). Origem nos pés.
## Uso: CharacterPreview.create({"topo": "tunica_de_aprendiz", ...}) e adicionar à árvore.

## [nó, SpriteFrames base ou "" = camada de equipamento (nome do slot)], de baixo para cima.
const LAYERS := [
	["Capa", "capa"],
	["Corpo", "res://art/player/frames/corpo.tres"],
	["Calca", "calca"],
	["Topo", "topo"],
	["Arma", "arma"],
	["Mao", "res://art/player/frames/mao.tres"],
	["Rosto", "res://art/player/frames/rosto.tres"],
	["Cabelo", "res://art/player/frames/cabelo.tres"],
	["Chapeu", "chapeu"],
]


## `equipped`: nome do slot (EquipmentData.SLOT_NAMES) -> id do item (como no save).
static func create(equipped: Dictionary) -> CharacterPreview:
	var preview := CharacterPreview.new()
	preview.master_layer = ^"Corpo"
	for layer: Array in LAYERS:
		var sprite := AnimatedSprite2D.new()
		sprite.name = layer[0]
		sprite.offset = PlayerSheet.OFFSET
		var source: String = layer[1]
		if source.begins_with("res://"):
			sprite.sprite_frames = load(source)
		elif equipped.get(source) is String:
			var item := ItemDB.find(equipped[source]) as EquipmentData
			if item != null and item.spritesheet != null:
				sprite.sprite_frames = PlayerSheet.frames_for(item.spritesheet)
		sprite.visible = sprite.sprite_frames != null
		preview.add_child(sprite)
	return preview
