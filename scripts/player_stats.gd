extends Node
## Autoload "PlayerStats": progresso do personagem que vale para o jogo todo
## (nível, EXP, moedas, atributos, classe, SP e níveis de habilidade, barra de habilidades).
## O HP e as fórmulas de dano ficam no Player (que soma os bônus dos equipamentos).

signal exp_changed(current_exp: int, exp_to_next: int)
signal leveled_up(new_level: int)
signal coins_changed(coins: int)
## Algum atributo ou os pontos livres (AP) mudaram.
signal stats_changed
## SP, nível de alguma habilidade ou a barra de habilidades mudou.
signal skills_changed
## Avançou de classe.
signal job_changed(job: JobData)
## Nome do personagem mudou (criação ou save carregado).
signal name_changed(new_name: String)

## Atributos. STR escala o ataque básico, INT a magia; DEX e LUK ficam para classes futuras.
enum Stat { STR, DEX, INT, LUK }

## Siglas mostradas na interface, na ordem do enum.
const STAT_NAMES := ["STR", "DEX", "INT", "LUK"]
## Valor de cada atributo no nível 1.
const BASE_STAT := 4
## Pontos de atributo (AP) ganhos a cada nível.
const AP_PER_LEVEL := 5
## Pontos de habilidade (SP) ganhos a cada nível.
const SP_PER_LEVEL := 3
## Classe e habilidades de um jogo novo.
const STARTING_JOB := &"aprendiz"
const STARTING_SKILLS := {&"arcana": 1}

const MAX_LEVEL := 200
## Nome de um personagem sem nome (save antigo ou fase aberta direto pelo editor).
const DEFAULT_NAME := "AVENTUREIRO"
## Limites do nome escolhido na criação (só A-Z, 0-9 e espaço: é o que a PixelFont desenha).
const NAME_MIN := 2
const NAME_MAX := 12

## Curva de EXP: exp_to_next(L) = round(EXP_BASE * L^EXP_POWER + EXP_LINEAR * L)
## Nível:  1   2   3    4    5    6    7    8    9   10    20    50    100
## EXP:   20  52  94  142  198  259  326  398  476  558  1608  6674  19819
const EXP_BASE := 12.0
const EXP_POWER := 1.6
const EXP_LINEAR := 8.0

## Nome escolhido ao criar o personagem.
var character_name: String = DEFAULT_NAME
## Personagem criado com o toggle "MODO DEV" (ver DevTools; temporário).
var dev_mode: bool = false

var level: int = 1
## EXP acumulada dentro do nível atual (zera ao subir).
var current_exp: int = 0
var coins: int = 0

var strength: int = BASE_STAT
var dexterity: int = BASE_STAT
var intelligence: int = BASE_STAT
var luck: int = BASE_STAT
## Pontos de atributo ainda não distribuídos.
var ability_points: int = 0
## Pontos de habilidade ainda não distribuídos.
var skill_points: int = 0
## Nível de cada habilidade aprendida: id (StringName) -> nível (>= 1).
var skill_levels: Dictionary = STARTING_SKILLS.duplicate()
## id da classe atual (ver JobData).
var job: StringName = STARTING_JOB
## Barra de habilidades (teclas skill_1..6): id por slot, &"" = vazio. Vazio = o SkillSet usa
## os slots padrão da cena do Player.
var skill_bar: Array[StringName] = []


## EXP necessária para ir de `for_level` para `for_level + 1`.
static func exp_to_next(for_level: int) -> int:
	if for_level >= MAX_LEVEL:
		return 0
	return int(round(EXP_BASE * pow(for_level, EXP_POWER) + EXP_LINEAR * for_level))


func add_exp(amount: int) -> void:
	if amount <= 0 or level >= MAX_LEVEL:
		return
	current_exp += amount
	# Um ganho grande pode subir vários níveis de uma vez.
	while level < MAX_LEVEL and current_exp >= exp_to_next(level):
		current_exp -= exp_to_next(level)
		level += 1
		ability_points += AP_PER_LEVEL
		skill_points += SP_PER_LEVEL
		leveled_up.emit(level)
		stats_changed.emit()
		skills_changed.emit()
	if level >= MAX_LEVEL:
		current_exp = 0
	exp_changed.emit(current_exp, exp_to_next(level))


## `stat` é um valor de Stat (ou o índice equivalente).
func get_stat(stat: int) -> int:
	match stat:
		Stat.STR:
			return strength
		Stat.DEX:
			return dexterity
		Stat.INT:
			return intelligence
		Stat.LUK:
			return luck
	return 0


## Gasta até `points` AP em `stat`. Retorna quantos foram gastos de fato.
func spend_points(stat: int, points: int = 1) -> int:
	var spent := mini(points, ability_points)
	if spent <= 0:
		return 0
	match stat:
		Stat.STR:
			strength += spent
		Stat.DEX:
			dexterity += spent
		Stat.INT:
			intelligence += spent
		Stat.LUK:
			luck += spent
	ability_points -= spent
	stats_changed.emit()
	return spent


# --- Classe -------------------------------------------------------------------

func job_data() -> JobData:
	return JobData.find(job)


## A classe atual é `job_id` ou descende dela? Vazio = qualquer classe serve.
func has_job(job_id: StringName) -> bool:
	if job_id == &"":
		return true
	var current := job_data()
	return current != null and current.is_or_descends_from(job_id)


## Por que não pode avançar para `target` ("" = pode). Ex.: "LV 10", "INT 20".
func job_requirement_problem(target: JobData) -> String:
	var current := job_data()
	if target == null or target.parent == null or current == null or target.parent.id != current.id:
		return "CLASSE ERRADA"
	if level < target.required_level:
		return "LV %d" % target.required_level
	if target.required_stat_value > 0 and get_stat(target.required_stat) < target.required_stat_value:
		return "%s %d" % [STAT_NAMES[target.required_stat], target.required_stat_value]
	if target.required_quest != null and Quests.status(target.required_quest) != Quests.Status.DONE:
		return "MISSAO"
	return ""


## Avança para `target` se cumprir os requisitos. Retorna "" ou o motivo.
func advance_job(target: JobData) -> String:
	var problem := job_requirement_problem(target)
	if problem != "":
		return problem
	job = target.id
	skill_points += target.bonus_sp
	job_changed.emit(target)
	skills_changed.emit()
	stats_changed.emit()
	return ""


# --- Habilidades ---------------------------------------------------------------

func skill_level(skill_id: StringName) -> int:
	return int(skill_levels.get(skill_id, 0))


## Por que não pode pôr 1 SP em `skill` ("" = pode).
func learn_problem(skill: SkillData) -> String:
	if not has_job(skill.job):
		var owner_job := JobData.find(skill.job)
		return "SO " + (owner_job.display_name.to_upper() if owner_job != null else String(skill.job).to_upper())
	if level < skill.min_level:
		return "LV %d" % skill.min_level
	if skill_level(skill.id) >= skill.max_level:
		return "NIVEL MAXIMO"
	if skill_points <= 0:
		return "SEM SP"
	return ""


## Gasta até `points` SP em `skill` (sem passar do nível máximo). Retorna quantos gastou.
func learn_skill(skill: SkillData, points: int = 1) -> int:
	if learn_problem(skill) != "":
		return 0
	var spent := mini(mini(points, skill_points), skill.max_level - skill_level(skill.id))
	if spent <= 0:
		return 0
	skill_levels[skill.id] = skill_level(skill.id) + spent
	skill_points -= spent
	skills_changed.emit()
	return spent


func set_skill_bar(ids: Array[StringName]) -> void:
	skill_bar = ids.duplicate()
	skills_changed.emit()


# --- Nome ---------------------------------------------------------------------

## Deixa só o que a fonte desenha: maiúsculas sem acento, dígitos e espaços simples.
func clean_name(raw: String) -> String:
	const ACCENTS := {"Á": "A", "À": "A", "Â": "A", "Ã": "A", "Ä": "A", "É": "E", "È": "E",
		"Ê": "E", "Ë": "E", "Í": "I", "Ì": "I", "Î": "I", "Ï": "I", "Ó": "O", "Ò": "O",
		"Ô": "O", "Õ": "O", "Ö": "O", "Ú": "U", "Ù": "U", "Û": "U", "Ü": "U", "Ç": "C", "Ñ": "N"}
	var out := ""
	for ch in raw.to_upper():
		ch = ACCENTS.get(ch, ch)
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif ch == " " and out != "" and not out.ends_with(" "):
			out += ch
	return out.substr(0, NAME_MAX)


## Por que `raw` não serve de nome ("" = serve). Não checa nomes repetidos (isso é do SaveGame).
func name_problem(raw: String) -> String:
	var cleaned := clean_name(raw).strip_edges()
	if cleaned.length() < NAME_MIN:
		return "NOME MUITO CURTO"
	return ""


func set_character_name(new_name: String) -> void:
	var cleaned := clean_name(new_name).strip_edges()
	character_name = cleaned if cleaned != "" else DEFAULT_NAME
	name_changed.emit(character_name)


# --- Dev (só a janela de dev usa; ver DevTools) ---------------------------------

## Vai direto para `target`. Subindo, ganha AP/SP como se tivesse upado (e emite leveled_up,
## que enche HP/MP); descendo, só baixa o nível (os pontos ficam).
func dev_set_level(target: int) -> void:
	target = clampi(target, 1, MAX_LEVEL)
	if target == level:
		return
	if target > level:
		ability_points += AP_PER_LEVEL * (target - level)
		skill_points += SP_PER_LEVEL * (target - level)
		level = target
		current_exp = 0
		leveled_up.emit(level)
	else:
		level = target
		current_exp = 0
	exp_changed.emit(current_exp, exp_to_next(level))
	stats_changed.emit()
	skills_changed.emit()


## Troca de classe sem requisitos e sem o bônus de SP (o de HP/MP vale, pois vem da linhagem).
func dev_set_job(target: JobData) -> void:
	if target == null or target.id == job:
		return
	job = target.id
	job_changed.emit(target)
	skills_changed.emit()
	stats_changed.emit()


func dev_add_points(ap: int, sp: int) -> void:
	ability_points = maxi(ability_points + ap, 0)
	skill_points = maxi(skill_points + sp, 0)
	stats_changed.emit()
	skills_changed.emit()


## Todas as habilidades da classe atual (e anteriores) no nível máximo, sem gastar SP
## (ignora o nível mínimo da habilidade).
func dev_max_skills() -> void:
	for skill in SkillData.all():
		if has_job(skill.job):
			skill_levels[skill.id] = skill.max_level
	skills_changed.emit()


## Devolve os SP de todas as habilidades (as iniciais voltam ao nível inicial, sem custo).
func dev_reset_skills() -> void:
	var refund := 0
	for skill_id: StringName in skill_levels:
		refund += int(skill_levels[skill_id]) - int(STARTING_SKILLS.get(skill_id, 0))
	skill_levels = STARTING_SKILLS.duplicate()
	skill_points += maxi(refund, 0)
	skills_changed.emit()


## Atributos de volta ao início, devolvendo os AP gastos.
func dev_reset_stats() -> void:
	ability_points += strength + dexterity + intelligence + luck - 4 * BASE_STAT
	strength = BASE_STAT
	dexterity = BASE_STAT
	intelligence = BASE_STAT
	luck = BASE_STAT
	stats_changed.emit()


## Perde até `amount` de EXP do nível atual, sem nunca cair de nível. Retorna quanto perdeu.
func lose_exp(amount: int) -> int:
	var lost := clampi(amount, 0, current_exp)
	if lost > 0:
		current_exp -= lost
		exp_changed.emit(current_exp, exp_to_next(level))
	return lost


## Gasta moedas se houver o suficiente.
func spend_coins(amount: int) -> bool:
	if amount < 0 or amount > coins:
		return false
	coins -= amount
	coins_changed.emit(coins)
	return true


func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	coins += amount
	coins_changed.emit(coins)


## Estado para o save (SaveGame).
func to_dict() -> Dictionary:
	return {
		"name": character_name,
		"dev": dev_mode,
		"level": level, "exp": current_exp, "coins": coins,
		"str": strength, "dex": dexterity, "int": intelligence, "luk": luck,
		"ap": ability_points,
		"sp": skill_points,
		"job": String(job),
		"skills": _skills_to_dict(),
		"skill_bar": skill_bar.map(func(skill_id: StringName) -> String: return String(skill_id)),
	}


func _skills_to_dict() -> Dictionary:
	var out := {}
	for skill_id: StringName in skill_levels:
		out[String(skill_id)] = skill_levels[skill_id]
	return out


## Restaura do save. Valores ausentes ou inválidos ficam no padrão.
func from_dict(data: Dictionary) -> void:
	character_name = clean_name(str(data.get("name", ""))).strip_edges()
	if character_name == "":
		character_name = DEFAULT_NAME
	dev_mode = bool(data.get("dev", false))
	level = clampi(int(data.get("level", 1)), 1, MAX_LEVEL)
	current_exp = clampi(int(data.get("exp", 0)), 0, maxi(exp_to_next(level) - 1, 0))
	coins = maxi(int(data.get("coins", 0)), 0)
	strength = maxi(int(data.get("str", BASE_STAT)), BASE_STAT)
	dexterity = maxi(int(data.get("dex", BASE_STAT)), BASE_STAT)
	intelligence = maxi(int(data.get("int", BASE_STAT)), BASE_STAT)
	luck = maxi(int(data.get("luk", BASE_STAT)), BASE_STAT)
	ability_points = maxi(int(data.get("ap", 0)), 0)
	if data.has("skills"):
		skill_points = maxi(int(data.get("sp", 0)), 0)
		skill_levels = {}
		var saved_skills: Variant = data.get("skills")
		if saved_skills is Dictionary:
			for skill_id: String in saved_skills:
				var lv := int(saved_skills[skill_id])
				if lv > 0:
					skill_levels[StringName(skill_id)] = lv
		job = StringName(str(data.get("job", STARTING_JOB)))
		if JobData.find(job) == null:
			job = STARTING_JOB
	else:
		# Save antigo (sem SP/classe): SP de todos os níveis já ganhos, classe inicial.
		skill_points = SP_PER_LEVEL * (level - 1)
		skill_levels = STARTING_SKILLS.duplicate()
		job = STARTING_JOB
	skill_bar = []
	var saved_bar: Variant = data.get("skill_bar", [])
	if saved_bar is Array:
		for skill_id: Variant in saved_bar:
			skill_bar.append(StringName(str(skill_id)) if skill_id != null else &"")
	name_changed.emit(character_name)
	exp_changed.emit(current_exp, exp_to_next(level))
	coins_changed.emit(coins)
	stats_changed.emit()
	skills_changed.emit()


## Volta ao estado inicial (personagem novo, ou nenhum personagem carregado).
func reset() -> void:
	character_name = DEFAULT_NAME
	dev_mode = false
	level = 1
	current_exp = 0
	coins = 0
	strength = BASE_STAT
	dexterity = BASE_STAT
	intelligence = BASE_STAT
	luck = BASE_STAT
	ability_points = 0
	skill_points = 0
	skill_levels = STARTING_SKILLS.duplicate()
	job = STARTING_JOB
	skill_bar = []
	name_changed.emit(character_name)
	exp_changed.emit(current_exp, exp_to_next(level))
	coins_changed.emit(coins)
	stats_changed.emit()
	skills_changed.emit()
