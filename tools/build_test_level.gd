extends SceneTree
## Gera o campo (res://scenes/levels/test_level.tscn, "CAMPO DO MUSGO") com o LevelBuilder.
##   godot --headless --path . --script res://tools/build_test_level.gd
## ATENÇÃO: rodar de novo SOBRESCREVE a cena (edições feitas no editor se perdem).
## Para mudar a fase, edite no editor; para mudar o layout-base, edite LAYOUT abaixo.

const B := preload("res://tools/level_builder.gd")

const LAYOUT := {
	"root_name": "TestLevel",
	"path": "res://scenes/levels/test_level.tscn",
	"map": Vector2i(100, 30),  # em tiles (1600×480 px)
	"ground_row": 27,          # linha do topo do chão (y = 432)
	"map_name": "CAMPO DO MUSGO",
	# Morreu aqui: renasce na vila.
	"return_scene": "res://scenes/levels/town.tscn",
	"return_portal": "",
	## Blocos sólidos extras além do chão: [x0, x1, linha do topo] (vão até o fundo do mapa).
	"hills": [[30, 41, 25]],
	## Plataformas one-way: [x0, x1, linha].
	"platforms": [
		[8, 12, 25], [14, 18, 23], [20, 24, 21],  # escadinha (2 tiles por degrau)
		[46, 56, 17], [58, 63, 15],               # alta (corda) + um degrau acima
		[70, 80, 19],                             # alta (escada)
	],
	## Corda/escada: [x, linha do topo, linha da base, "rope"|"ladder"]. O topo fica logo abaixo
	## da plataforma e a base logo acima do chão.
	"climbables": [[48, 18, 26, "rope"], [72, 20, 26, "ladder"]],
	## Tufos/cogumelos (tiles sem colisão) sobre o chão: [x, linha, tile].
	"decor_tiles": [
		[3, 26, B.TUFT_YELLOW], [11, 26, B.TUFT], [26, 26, B.MUSHROOM], [33, 24, B.TUFT_RED], [38, 24, B.TUFT],
		[44, 26, B.TUFT_RED], [60, 26, B.TUFT], [66, 26, B.MUSHROOM], [85, 26, B.TUFT_YELLOW], [92, 26, B.TUFT],
	],
	## Decoração (sprites, pé no chão): [arquivo, x, y do chão].
	"decor_sprites": [
		["arvore", 92, 432], ["placa", 96, 432], ["arbusto", 250, 432], ["arbusto", 560, 400],
		["pedra", 640, 432], ["arvore", 990, 432], ["cerca", 1100, 432], ["cerca", 1132, 432],
		["cerca", 1164, 432], ["pedra", 1350, 432], ["arbusto", 1480, 432],
	],
	## Spawners: [cena, x, y] ou [cena, x, y, respawn_time].
	"spawners": [
		["res://scenes/monsters/slime.tscn", 300, 432],
		["res://scenes/monsters/slime.tscn", 576, 400],
		["res://scenes/monsters/slime.tscn", 820, 272],
		["res://scenes/monsters/musgo.tscn", 1200, 304],
		["res://scenes/monsters/golem.tscn", 1480, 432, 180.0],  # chefe
		["res://scenes/monsters/ourico.tscn", 1040, 432],
		["res://scenes/monsters/ourico.tscn", 1250, 432],
	],
	## NPCs: [cena, nome do nó, x, y do chão]. (Os NPCs ficam na vila.)
	"npcs": [],
	## Portais: [nome do nó, x, y do chão, cena destino, portal destino, rótulo].
	"portals": [
		["PortalVila", 24, 432, "res://scenes/levels/town.tscn", "PortalCampo", "VILA AURORA"],
	],
	"player_spawn": Vector2(64, 432),
}


func _initialize() -> void:
	B.new().build(LAYOUT)
	quit()
