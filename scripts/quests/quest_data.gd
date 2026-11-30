class_name QuestData
extends Resource
## Uma missão (um .tres por missão em data/quests/). Quem dá e recebe a missão é o NPC que a
## tem na lista `quests` (Npc). Objetivos: matar monstros (`kill_monsters` = id do monstro, o
## nome do arquivo da cena, ex. "slime"; `kill_counts`) e/ou ter itens no inventário
## (`collect_items`/`collect_counts`, entregues ao concluir). Recompensas: EXP, moedas, itens.
## O progresso fica no autoload Quests.
## Textos: só o que a PixelFont desenha (sem acentos).

const DIR := "res://data/quests"

@export var id: StringName
@export var title: String = ""
## O que o NPC diz ao oferecer a missão.
@export_multiline var description: String = ""
## O que o NPC diz enquanto a missão não está pronta.
@export_multiline var progress_text: String = ""
## O que o NPC diz ao receber a missão pronta.
@export_multiline var complete_text: String = ""

@export_group("Requisitos")
@export var min_level: int = 1
## Classe exigida (ou uma que descende dela). Vazio = qualquer.
@export var required_job: StringName = &""
## Exige exatamente `required_job` (não vale classe que descende dela). Usado nas provas do
## 2º avanço: depois de escolher um caminho, as provas dos outros somem (e as em andamento são
## abandonadas, ver Quests).
@export var required_job_exact: bool = false
## Missão que precisa estar concluída antes.
@export var required_quest: QuestData

@export_group("Objetivos")
@export var kill_monsters: Array[String] = []
@export var kill_counts: Array[int] = []
@export var collect_items: Array[ItemData] = []
@export var collect_counts: Array[int] = []

@export_group("Mapa da missão")
## Com a missão em andamento, o NPC oferece levar o jogador para este mapa (ex.: sala de prova).
@export_file("*.tscn") var trial_scene: String = ""
## Portal/ponto de chegada nesse mapa ("" = ponto inicial).
@export var trial_portal: String = ""
## Texto da opção no diálogo (ex.: "ENTRAR NA SALA DA PROVA").
@export var trial_label: String = ""

@export_group("Recompensas")
@export var reward_exp: int = 0
@export var reward_coins: int = 0
@export var reward_items: Array[ItemData] = []
@export var reward_counts: Array[int] = []

static var _all: Array[QuestData] = []


static func all() -> Array[QuestData]:
	if _all.is_empty():
		for res in ResourceDir.load_all(DIR):
			if res is QuestData:
				_all.append(res)
	return _all


static func find(quest_id: StringName) -> QuestData:
	for quest in all():
		if quest.id == quest_id:
			return quest
	return null


func kill_target(index: int) -> int:
	return kill_counts[index] if index < kill_counts.size() else 1


func collect_target(index: int) -> int:
	return collect_counts[index] if index < collect_counts.size() else 1


func reward_count(index: int) -> int:
	return reward_counts[index] if index < reward_counts.size() else 1


## Nome do monstro para mostrar (id em maiúsculas).
static func monster_label(monster_id: String) -> String:
	return monster_id.replace("_", " ").to_upper()


## Linhas de recompensa, ex.: ["80 EXP", "150 MOEDAS", "POCAO VERMELHA X5"].
func reward_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	if reward_exp > 0:
		lines.append("%d EXP" % reward_exp)
	if reward_coins > 0:
		lines.append("%d MOEDAS" % reward_coins)
	for i in reward_items.size():
		if reward_items[i] != null:
			var n := reward_count(i)
			lines.append(reward_items[i].display_name.to_upper() + (" X%d" % n if n > 1 else ""))
	return lines
