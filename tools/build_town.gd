extends SceneTree
## Gera a vila (res://scenes/levels/town.tscn, "VILA AURORA") com o LevelBuilder.
##   godot --headless --path . --script res://tools/build_town.gd
## ATENÇÃO: rodar de novo SOBRESCREVE a cena (edições feitas no editor se perdem).
## Vila = sem monstros; NPCs (loja, avanço de classe, missões) e o portal para o campo.

const B := preload("res://tools/level_builder.gd")

const LAYOUT := {
	"root_name": "Town",
	"path": "res://scenes/levels/town.tscn",
	"map": Vector2i(70, 30),  # em tiles (1120×480 px)
	"ground_row": 27,         # linha do topo do chão (y = 432)
	"map_name": "VILA AURORA",
	"decor_tiles": [
		[2, 26, B.TUFT_YELLOW], [9, 26, B.TUFT], [17, 26, B.TUFT_RED], [33, 26, B.TUFT],
		[44, 26, B.MUSHROOM], [52, 26, B.TUFT_YELLOW], [58, 26, B.TUFT_RED], [66, 26, B.TUFT],
	],
	## Decoração (sprites, pé no chão): [arquivo de art/mapa/decoracao ou caminho, x, y do chão].
	"decor_sprites": [
		["res://assets/sprites/decor/casa_azul.png", 120, 432],
		["res://assets/sprites/decor/poste.png", 268, 432],
		["res://assets/sprites/decor/poco.png", 380, 432],
		["res://assets/sprites/decor/casa_vermelha.png", 560, 432],
		["res://assets/sprites/decor/poste.png", 700, 432],
		["arvore", 760, 432], ["arbusto", 880, 432],
		["cerca", 1000, 432], ["cerca", 1032, 432],
	],
	"npcs": [
		["res://scenes/npc/job_npc.tscn", "MestraIria", 196, 432],
		["res://scenes/npc/shop_npc.tscn", "Mercador", 460, 432],
		["res://scenes/npc/herbalist_npc.tscn", "HerboristaLua", 620, 432],
		["res://scenes/npc/guard_npc.tscn", "GuardaBreno", 950, 432],
	],
	## Portais: [nome do nó, x, y do chão, cena destino, portal destino, rótulo].
	"portals": [
		["PortalCampo", 1092, 432, "res://scenes/levels/test_level.tscn", "PortalVila", "CAMPO DO MUSGO"],
	],
	## Chegadas sem portal: [nome do nó, x, y do chão].
	"spawn_points": [
		["ChegadaProva", 228, 432],  # volta da Sala da Prova, ao lado da Mestra Iria
	],
	"player_spawn": Vector2(72, 432),
}


func _initialize() -> void:
	B.new().build(LAYOUT)
	quit()
