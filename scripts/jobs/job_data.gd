class_name JobData
extends Resource
## Uma classe (profissão) do personagem; um .tres por classe em res://data/jobs/.
## As classes formam uma árvore pelo `parent`: Aprendiz (inicial) -> Mago -> ...
## O avanço é feito com um NPC (Npc.job_advancer), que oferece as classes filhas da atual
## (next_jobs) quando o jogador cumpre os requisitos (nível, atributo e, se houver, a missão
## `required_quest` concluída).
## Habilidades ficam na aba da sua classe (SkillData.job) e só podem ser aprendidas e usadas
## pela própria classe ou por uma classe que descende dela.

const DIR := "res://data/jobs"

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
## Classe anterior (null = classe inicial).
@export var parent: JobData
## Requisitos para avançar PARA esta classe.
@export_range(1, 200) var required_level: int = 1
@export_enum("STR", "DEX", "INT", "LUK") var required_stat: int = 2
## 0 = sem requisito de atributo.
@export var required_stat_value: int = 0
## Missão que precisa estar concluída para avançar (null = nenhuma).
@export var required_quest: QuestData
## Bônus fixos de HP/MP máximos desta classe (somam com os das classes anteriores).
@export var bonus_max_hp: int = 0
@export var bonus_max_mp: int = 0
## SP ganhos ao avançar para esta classe.
@export var bonus_sp: int = 0

static var _all: Array[JobData] = []


static func all() -> Array[JobData]:
	if _all.is_empty():
		for res in ResourceDir.load_all(DIR):
			if res is JobData:
				_all.append(res)
	return _all


## Classe pelo id, ou null.
static func find(job_id: StringName) -> JobData:
	for job in all():
		if job.id == job_id:
			return job
	return null


## Esta classe é `other_id` ou descende dela?
func is_or_descends_from(other_id: StringName) -> bool:
	var job: JobData = self
	while job != null:
		if job.id == other_id:
			return true
		job = job.parent
	return false


## Linhagem da classe inicial até esta (inclusive).
func lineage() -> Array[JobData]:
	var chain: Array[JobData] = []
	var job: JobData = self
	while job != null:
		chain.push_front(job)
		job = job.parent
	return chain


## Classes que avançam a partir desta.
func next_jobs() -> Array[JobData]:
	var result: Array[JobData] = []
	for job in all():
		if job.parent != null and job.parent.id == id:
			result.append(job)
	return result


## Soma dos bônus de HP (true) ou MP (false) desta classe e das anteriores.
func total_bonus(hp: bool) -> int:
	var total := 0
	for job in lineage():
		total += job.bonus_max_hp if hp else job.bonus_max_mp
	return total
