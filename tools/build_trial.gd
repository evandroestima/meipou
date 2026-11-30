extends SceneTree
## Gera as salas das provas do 2º avanço do Mago com o LevelBuilder:
##   res://scenes/levels/trial.tscn       "SALA DA PROVA"   (Arcanista: Ecos Arcanos)
##   res://scenes/levels/trial_fire.tscn  "SALA DAS CHAMAS" (Piromante: Espiritos de Brasa)
##   res://scenes/levels/trial_ice.tscn   "SALA DA GEADA"   (Criomante: Espiritos de Geada)
##   godot --headless --path . --script res://tools/build_trial.gd            (todas)
##   godot --headless --path . --script res://tools/build_trial.gd -- fire    (só uma: arcane/fire/ice)
## ATENÇÃO: rodar de novo SOBRESCREVE a cena (edições feitas no editor se perdem).
## Cada sala é o mapa de uma missão de prova: só se entra pela Mestra Iria (QuestData.trial_scene);
## os monstros deixam o item da prova enquanto a missão está em andamento. O portal leva de volta
## à vila, ao lado da Mestra (ChegadaProva); morrer aqui também volta para lá.

const B := preload("res://tools/level_builder.gd")


## Layout comum das salas (800×480, morro no meio, 6 spawners); muda o nome, o tom e o monstro.
static func trial_layout(root_name: String, path: String, map_name: String, tint: Color, monster: String,
		decor: Array) -> Dictionary:
	return {
		"root_name": root_name,
		"path": path,
		"map": Vector2i(50, 30),  # em tiles (800×480 px)
		"ground_row": 27,         # linha do topo do chão (y = 432)
		"map_name": map_name,
		"return_scene": "res://scenes/levels/town.tscn",
		"return_portal": "ChegadaProva",
		## Tom do mapa todo (o HUD não é afetado).
		"tint": tint,
		"hills": [[21, 30, 25]],
		"decor_tiles": decor,
		"decor_sprites": [["pedra", 150, 432], ["pedra", 560, 432], ["arbusto", 700, 432]],
		"spawners": [
			[monster, 210, 432, 5.0],
			[monster, 290, 432, 5.0],
			[monster, 400, 400, 5.0],
			[monster, 450, 400, 5.0],
			[monster, 580, 432, 5.0],
			[monster, 690, 432, 5.0],
		],
		"portals": [
			["PortalSaida", 32, 432, "res://scenes/levels/town.tscn", "ChegadaProva", "VILA AURORA"],
		],
		"player_spawn": Vector2(72, 432),
	}


static func layouts() -> Dictionary:
	return {
		"arcane": trial_layout("Trial", "res://scenes/levels/trial.tscn", "SALA DA PROVA",
				Color(0.68, 0.6, 0.9), "res://scenes/monsters/eco_arcano.tscn",
				[[8, 26, B.MUSHROOM], [16, 26, B.TUFT], [25, 24, B.TUFT_RED], [38, 26, B.TUFT], [45, 26, B.MUSHROOM]]),
		"fire": trial_layout("TrialFire", "res://scenes/levels/trial_fire.tscn", "SALA DAS CHAMAS",
				Color(1.0, 0.62, 0.48), "res://scenes/monsters/espirito_de_brasa.tscn",
				[[8, 26, B.TUFT_RED], [16, 26, B.TUFT_RED], [25, 24, B.TUFT_YELLOW], [38, 26, B.TUFT_RED], [45, 26, B.TUFT_YELLOW]]),
		"ice": trial_layout("TrialIce", "res://scenes/levels/trial_ice.tscn", "SALA DA GEADA",
				Color(0.62, 0.8, 1.0), "res://scenes/monsters/espirito_de_geada.tscn",
				[[8, 26, B.TUFT], [16, 26, B.MUSHROOM], [25, 24, B.TUFT], [38, 26, B.MUSHROOM], [45, 26, B.TUFT]]),
	}


func _initialize() -> void:
	var wanted := OS.get_cmdline_user_args()
	var all := layouts()
	for key: String in all:
		if wanted.is_empty() or wanted.has(key):
			B.new().build(all[key])
	quit()
